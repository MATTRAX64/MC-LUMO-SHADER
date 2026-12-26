#include "/lib/settings.glsl"
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
#if VOXEL_SIZE == 64
const ivec3 workGroups = ivec3(8, 4, 8);
#elif VOXEL_SIZE == 96
const ivec3 workGroups = ivec3(12, 6, 12);
#elif VOXEL_SIZE == 128
const ivec3 workGroups = ivec3(16, 8, 16);
#elif VOXEL_SIZE == 192
const ivec3 workGroups = ivec3(24, 12, 24);
#else
const ivec3 workGroups = ivec3(32, 16, 32);
#endif
uniform usampler3D voxAS;
uniform usampler3D voxBS;
uniform sampler3D lightS0;
uniform sampler3D lightS1;
uniform sampler3D vueS0;
uniform sampler3D vueS1;
layout(rgba16f) uniform writeonly image3D light0;
layout(rgba16f) uniform writeonly image3D light1;
layout(rgba16f) uniform writeonly image3D vue0;
layout(rgba16f) uniform writeonly image3D vue1;
uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;
uniform int frameCounter;
uniform float frameTimeCounter;
uniform float frameTime;
const ivec3 VD = ivec3(VOXEL_SIZE, VY, VOXEL_SIZE);
// alpha = distance aux lampes (20 = lampe, moins 1 par bloc) + 32 * vague (1-15 active, 16-24 repos) + 1024 si la lampe vient d'etre posee
vec3 som = vec3(0.0); float niv = 0.0, vag = 0.0, pose = 0.0;
bool dedans(ivec3 p) { return all(greaterThanEqual(p, ivec3(0))) && all(lessThan(p, VD)); }
vec4 getL(ivec3 p) {
    if (any(lessThan(p, ivec3(0))) || any(greaterThanEqual(p, VD))) return vec4(0.0);
    return (frameCounter & 1) == 0 ? texelFetch(lightS1, p, 0) : texelFetch(lightS0, p, 0);
}
void voisin(ivec3 p) {
    vec4 v = getL(p); float t = step(1023.5, v.a), w = v.a - t * 1024.0, x = floor(w / 32.0 + 0.01);
    som += v.rgb; niv = max(niv, w - x * 32.0); if (x < 15.5 && x > vag) { vag = x; pose = t; }
}
void main() {
    ivec3 p = ivec3(gl_GlobalInvocationID);
    ivec3 q = p + ivec3(floor(cameraPosition)) - ivec3(floor(previousCameraPosition));
    uint a = texelFetch(voxAS, p, 0).r;
    uint em = (a >> 26u) & 15u, bas = 0u;
    if (em == 1u) { bas = texelFetch(voxBS, p + ivec3(0, VY, 0), 0).r; em = (bas >> 12u) & 15u; if (em == 0u) bas = 0u; } // pixels lumineux d'un pack
    vec3 l = vec3(0.0); float moi = getL(q).a, mt = step(1023.5, moi); moi -= mt * 1024.0; float mv = floor(moi / 32.0 + 0.01), mn = moi - mv * 32.0, nv = 0.0;
    // repos : 8 pas de 0,08 s, le temps du fondu
    bool pas = floor(frameTimeCounter * 12.5) != floor((frameTimeCounter - frameTime) * 12.5);
    float nw = mv > 15.5 ? (pas ? (mv > 16.5 ? mv - 1.0 : 0.0) : mv) : (mv > 0.5 ? 24.0 : 0.0), nt = nw > 0.5 ? mt : 0.0;
    if (em > 0u) {
        nv = 20.0; if (mn < 19.5 && dedans(q)) { nw = 15.0; nt = 1.0; } // lampe posee a l'instant
        uint b = texelFetch(voxBS, p, 0).r;
        vec3 c = vec3(float(b & 255u), float((b >> 8u) & 255u), float((b >> 16u) & 255u)) / 255.0;
        if (bas != 0u) c = vec3(float((bas >> 16u) & 31u), float((bas >> 21u) & 63u) * 0.5, float(bas >> 27u)) / 31.0;
        float s = float(em) / 15.0;
        l = c * c * s * s * 2.2;
#if defined HORROR && defined HORROR_FLICKER
        float n = sin(frameTimeCounter * 11.0 + float(p.x * 7 + p.z * 13)) * sin(frameTimeCounter * 7.3 + float(p.y));
        l *= 0.72 + 0.28 * n;
#endif
    } else if (mn > 19.5) { nw = 15.0; nt = 0.0; } // il y avait une lampe ici a l'image d'avant : on eteint autour
    else if ((a & 0x40000000u) == 0u) {
        voisin(q + ivec3(1, 0, 0)); voisin(q - ivec3(1, 0, 0)); voisin(q + ivec3(0, 1, 0)); voisin(q - ivec3(0, 1, 0)); voisin(q + ivec3(0, 0, 1)); voisin(q - ivec3(0, 0, 1));
        l = max(som * (0.985 / 6.0) - 0.00002, vec3(0.0)); nv = max(niv - 1.0, 0.0);
        if (mv < 0.5 && vag > 1.5) { nw = vag - 1.0; nt = pose; if (pose < 0.5) l *= mix(0.85, 0.05, clamp(nw / 13.0, 0.0, 1.0)); } // pres de la lampe retiree sa lumiere part tout de suite
        if (nv < 0.5) l *= 0.6; // plus aucune lampe autour
    }
    float al = nv + 32.0 * nw + 1024.0 * nt;
    vec3 vu = !dedans(q) ? l : ((frameCounter & 1) == 0 ? texelFetch(vueS1, q, 0).rgb : texelFetch(vueS0, q, 0).rgb);
#ifndef LAMP_FADE
    vu = l;
#endif
    vu = mix(l, vu, exp(-min(frameTime, 0.2) * mix(vec3(14.0), vec3(9.0), step(l, vu)))); if (max(l.r, max(l.g, l.b)) < 0.0001) vu = max(vu - 0.00002, vec3(0.0));
    if ((frameCounter & 1) == 0) { imageStore(light0, p, vec4(l, al)); imageStore(vue0, p, vec4(vu, al)); }
    else { imageStore(light1, p, vec4(l, al)); imageStore(vue1, p, vec4(vu, al)); }
}
