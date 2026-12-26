#include "/lib/settings.glsl"
// PASS_PLAYER : faces du joueur pour les reflets
#ifdef PASS_PLAYER
layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
uniform sampler2D playVS;
layout(rgba32f) uniform writeonly image2D playQ;
void main() {
    int n = 0; vec3 lo = vec3(1e3), hi = vec3(-1e3);
    for (int i = 0; i < 512 && n < 160; i++) {
        vec4 p[4]; bool ok = true;
        for (int k = 0; k < 4; k++) { int id = i * 4 + k; p[k] = texelFetch(playVS, ivec2(id & 63, id >> 6), 0); if (p[k].w < 0.5) ok = false; }
        if (!ok) continue;
        vec3 a = p[1].xyz - p[0].xyz, b = p[3].xyz - p[0].xyz; if (length(cross(a, b)) < 1e-6) continue;
        imageStore(playQ, ivec2(0, n + 1), p[0]); imageStore(playQ, ivec2(1, n + 1), vec4(a, p[1].w)); imageStore(playQ, ivec2(2, n + 1), vec4(b, p[3].w)); n++;
        for (int k = 0; k < 4; k++) { lo = min(lo, p[k].xyz); hi = max(hi, p[k].xyz); }
    }
    imageStore(playQ, ivec2(0, 0), vec4(lo - 0.01, float(n))); imageStore(playQ, ivec2(1, 0), vec4(hi + 0.01, 0.0));
}
#else
// PASS_BIN1 : liste les lampes de chaque case 8x8x8 ; PASS_BIN2 : regroupe les 27 cases voisines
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
layout(local_size_x = 1, local_size_y = 1, local_size_z = 1) in;
#ifdef PASS_BIN1
uniform usampler3D voxAS;
uniform usampler3D voxBS;
layout(r32ui) uniform writeonly uimage3D binA;
bool plein(ivec3 p) { return any(lessThan(p, ivec3(0))) || any(greaterThanEqual(p, ivec3(VOXEL_SIZE, VY, VOXEL_SIZE))) || (texelFetch(voxAS, p, 0).r & 0x40000000u) != 0u; }
bool enterre(ivec3 p) { return plein(p + ivec3(1, 0, 0)) && plein(p - ivec3(1, 0, 0)) && plein(p + ivec3(0, 1, 0)) && plein(p - ivec3(0, 1, 0)) && plein(p + ivec3(0, 0, 1)) && plein(p - ivec3(0, 0, 1)); }
void main() {
    ivec3 c = ivec3(gl_WorkGroupID); int n = 0, m = 0;
    for (int z = 0; z < 8; z++) for (int y = 0; y < 8; y++) {
      // huit blocs lus d'un coup : presque toutes les rangees n'ont aucune lampe
      ivec3 r = c * 8 + ivec3(0, y, z);
      uvec4 A = uvec4(texelFetch(voxAS, r, 0).r, texelFetch(voxAS, r + ivec3(1, 0, 0), 0).r, texelFetch(voxAS, r + ivec3(2, 0, 0), 0).r, texelFetch(voxAS, r + ivec3(3, 0, 0), 0).r);
      uvec4 B = uvec4(texelFetch(voxAS, r + ivec3(4, 0, 0), 0).r, texelFetch(voxAS, r + ivec3(5, 0, 0), 0).r, texelFetch(voxAS, r + ivec3(6, 0, 0), 0).r, texelFetch(voxAS, r + ivec3(7, 0, 0), 0).r);
      if (((A.x | A.y | A.z | A.w | B.x | B.y | B.z | B.w) & 0x3C000000u) == 0u) continue;
      for (int x = 0; x < 8; x++) {
        ivec3 p = r + ivec3(x, 0, 0); uint a = x < 4 ? A[x] : B[x - 4]; uint em = (a >> 26u) & 15u, bas = 0u;
        if (em == 1u) { em = (texelFetch(voxBS, p + ivec3(0, VY, 0), 0).r >> 12u) & 15u; bas = 0x10000000u; }
        if (em < 3u || n >= 8) continue;
        if (bas == 0u && (texelFetch(voxBS, p, 0).r & 0x10000000u) != 0u) continue;
        uint l = uint(p.x) | (uint(p.y) << 8u) | (uint(p.z) << 16u) | (em << 24u) | bas;
        if (em < 8u) { // minerai : il passe apres les vraies lampes, et seulement s'il n'est pas enterre
            if (n + m > 7 || enterre(p)) continue;
            imageStore(binA, ivec3(c.xy, c.z * 9 + 8 - m), uvec4(l)); m++; continue; // rangee a partir de la fin
        }
        n++; imageStore(binA, ivec3(c.xy, c.z * 9 + n), uvec4(l));
      }
    }
    imageStore(binA, ivec3(c.xy, c.z * 9), uvec4(uint(n) | (uint(min(m, 8 - n)) << 8u)));
}
#else
uniform usampler3D binAS;
layout(r32ui) uniform writeonly uimage3D binN;
void main() {
    ivec3 c = ivec3(gl_WorkGroupID), dm = ivec3(BINS, BINS / 2, BINS); int n = 0;
    for (int ring = 0; ring < 4; ring++)
    for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        if (abs(x) + abs(y) + abs(z) != ring) continue;
        ivec3 q = c + ivec3(x, y, z); if (any(lessThan(q, ivec3(0))) || any(greaterThanEqual(q, dm))) continue;
        uint u = texelFetch(binAS, ivec3(q.xy, q.z * 9), 0).r; int k = int(u & 255u), f = int(u >> 8u);
        for (int i = 1; i <= k && n < 32; i++) { n++; imageStore(binN, ivec3(c.xy, c.z * 33 + n), texelFetch(binAS, ivec3(q.xy, q.z * 9 + i), 0)); }
        for (int i = 0; i < f && n < 32; i++) { n++; imageStore(binN, ivec3(c.xy, c.z * 33 + n), texelFetch(binAS, ivec3(q.xy, q.z * 9 + 8 - i), 0)); }
    }
    imageStore(binN, ivec3(c.xy, c.z * 33), uvec4(uint(n)));
}
#endif
#endif
