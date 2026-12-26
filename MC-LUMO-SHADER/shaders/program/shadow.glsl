#include "/lib/common.glsl"
#include "/lib/net.glsl"
// passes separees d'Iris recent : chaque passe ne fait que son travail (les anciennes versions utilisent la passe generale)
#if defined TERRPASS
    #undef PLAYER
#elif defined ENTPASS
    #undef VOXEL
#endif
#ifdef VSH
out vec2 uv; out vec4 tint; flat out int matS;
in vec4 mc_Entity;
in vec2 mc_midTexCoord;
#if defined VOXEL || defined PLAYER
uniform sampler2D gtexture;
#endif
#ifdef PLAYER
layout(rgba32f) uniform writeonly image2D playV;
uniform int entityId;
flat out int isPl;
#endif
#ifdef VOXEL
in vec4 at_midBlock;
layout(r32ui) uniform uimage3D voxA;
layout(r32ui) uniform uimage3D voxB;
#ifdef FORMES
layout(r32ui) uniform uimage3D faces;
in vec4 at_tangent;
#if !defined TERRPASS && !defined ENTPASS
uniform int blockEntityId;
#endif
// note deux coins opposes d'une face (en 1/32 de bloc) : shadowcomp4 la dessine en mini-cubes pour les miroirs
void noteFace(vec3 vg, vec3 n, uint cle, uint info) {
    vec3 r = (vg - vec3(VOXEL_SIZE / 2 - 32, VY / 2 - 16, VOXEL_SIZE / 2 - 32)) * 32.0 + 0.5;
    if (any(lessThan(r, vec3(0.0))) || r.x >= 2048.0 || r.y >= 1024.0 || r.z >= 2048.0) return;
    uvec3 q = uvec3(r); vec3 a = abs(n); uint ax = a.x > 0.99 ? 0u : (a.y > 0.99 ? 1u : (a.z > 0.99 ? 2u : 3u));
    uint h = cle * 16u + ax * 2u + (n.x + n.y + n.z > 0.0 ? 1u : 0u); h ^= uint(gl_VertexID >> 2) * 0x9E3779B1u; h ^= h >> 15u; h *= 0x85EBCA77u; h ^= h >> 13u; h *= 0xC2B2AE3Du; h ^= h >> 16u;
    ivec3 k = ivec3(int(h & 255u), int((h >> 8u) & 255u), int((h >> 16u) & 1u) * 3);
    bool fin = (gl_VertexID & 2) != 0;
    imageAtomicMax(faces, k + ivec3(0, 0, fin ? 1 : 0), max(q.x | (q.y << 11u) | (q.z << 21u), 1u));
    if (!fin) imageAtomicMax(faces, k + ivec3(0, 0, 2), 0x80000000u | info | (ax << 27u) | (n.x + n.y + n.z > 0.0 ? 0x04000000u : 0u));
}
// 1 si la texture de cette face a des trous
bool troue(vec2 mid, vec2 hf) {
    vec2 as = vec2(textureSize(gtexture, 0)); // points disperses : une grille reguliere tombait toujours sur les traverses des rails
    for (int i = 0; i < 16; i++) if (texelFetch(gtexture, ivec2((mid + (fract(float(i) * vec2(0.7549, 0.5698) + 0.31) * 1.96 - 0.98) * hf) * as), 0).a < 0.1) return true;
    return false;
}
#endif
#include "/lib/lampes.glsl"
// surcouche lumineuse d'un pack de textures (dessin a trous, eclairage force au maximum) : couleur de ses pixels, a = part remplie
vec4 surcouche(vec2 mid, vec2 hf) {
    vec3 s = vec3(0.0); float n = 0.0;
    for (int i = 0; i < 64; i++) {
        vec4 x = lireNet(gtexture, mid + ((vec2(float(i & 7), float(i >> 3)) + 0.5) * 0.25 - 1.0) * hf);
        if (x.a > 0.1) { n += 1.0; s += x.rgb * x.rgb * (0.10 + max(x.r, max(x.g, x.b)) - min(x.r, min(x.g, x.b))); }
    }
    return vec4(s / max(max(s.r, max(s.g, s.b)), 1e-4), n / 64.0);
}
#endif
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    tint = gl_Color;
    matS = int(mc_Entity.x + 0.5);
    vec4 v = gl_ModelViewMatrix * gl_Vertex;
#ifdef VOXEL
    vec3 pl = (shadowModelViewInverse * v).xyz;
    // deux sommets opposes par face suffisent (haut et bas) : moitie moins d'ecritures
    if ((gl_VertexID & 1) == 0 && dot(at_midBlock.xyz, at_midBlock.xyz) > 0.5) {
        vec3 vp = pl + at_midBlock.xyz / 64.0 + fract(cameraPosition) + vec3(VOXEL_SIZE, VY, VOXEL_SIZE) * 0.5;
        ivec3 c = ivec3(floor(vp));
        if (all(greaterThanEqual(c, ivec3(0))) && all(lessThan(c, ivec3(VOXEL_SIZE, VY, VOXEL_SIZE)))) {
            vec3 n = gl_Normal;
            vec2 as = vec2(textureSize(gtexture, 0));
            vec2 hs = abs(uv - mc_midTexCoord) * as;
            float ts = max(hs.x, hs.y) * 2.0;
            uint sz = ts < 24.0 ? 0u : (ts < 48.0 ? 1u : (ts < 96.0 ? 2u : 3u));
            uvec2 tl = uvec2(clamp(floor((mc_midTexCoord * as) / (16.0 * exp2(float(sz)))) * exp2(float(sz)), vec2(0.0), vec2(1023.0)));
            // un bloc est plein si le sommet touche un coin du cube
            // (coin du haut pour les cotes, coin du bas pour le dessous : une dalle ou un meuble de mod ne compte pas comme plein)
            bool corner = all(greaterThan(abs(at_midBlock.xyz), vec3(27.0))) && (n.y < -0.5 ? at_midBlock.y > 27.0 : at_midBlock.y < -27.0);
            bool solid = corner && matS < 10100 && matS != 10001 && matS != 10002 && matS != 10004 && matS != 10005 && matS != 10021 && matS != 10030 && matS != 10051 && matS != 10053 && matS != 10062 && matS != 10063;
  #if defined FORMES && !defined SOLIDPASS
            // bord de chemin, herbe ou neige pose par un pack sur un autre bloc : son image a des trous, le vrai bloc est celui du dessous
            if (solid && matS != 10003 && (matS < 10031 || matS > 10033) && troue(mc_midTexCoord, abs(uv - mc_midTexCoord))) solid = false;
  #endif
  #ifdef FORMES
            if (!solid && matS != 10001 && matS != 10002 && matS != 10005 && matS != 10030 && matS != 10034 && !((matS == 10051 || matS == 10053 || matS == 10054) && max(hs.x, hs.y) > 6.5)) { // plantes, torches plates, eau et portail ont deja leur forme
                vec2 hf = abs(uv - mc_midTexCoord); bool trous = matS == 10032 || min(hs.x, hs.y) > 3.0 && troue(mc_midTexCoord, hf); uint feu = 0u;
                if (trous && matS != 10032 && min(hs.x, hs.y) > 6.5 && abs(n.y) > 0.6) { // feuille mince : rail a plat, en virage ou en pente, nenuphar, redstone au sol
                    vec3 lp = 0.5 - at_midBlock.xyz / 64.0; bool plat = n.y > 0.99;
                    if (n.y < 0.0) feu = 99u; // l'envers ne sert a rien
                    else if (plat && lp.y < 0.15) {
                        vec2 su = sign(uv - mc_midTexCoord), sp = sign(lp.xz - 0.5);
                        feu = su == sp ? 1u : (su == -sp ? 3u : (su == vec2(sp.y, -sp.x) ? 2u : 4u));
                    } else if (!plat) feu = abs(n.x) > abs(n.z) ? (n.x < 0.0 ? 5u : 6u) : (n.z < 0.0 ? 7u : 8u);
                }
                vec3 na = abs(n), ta = abs(at_tangent.xyz); uint pente = 0u;
                if (feu == 0u && na.y > 0.2 && na.y < 0.98) pente = na.x > na.z ? 1u : 2u; // piece inclinee
                if (max(na.x, max(na.y, na.z)) > 0.99 && max(ta.x, max(ta.y, ta.z)) < 0.97 && dot(ta, ta) > 0.5) feu = 99u; // tranche d'une piece inclinee : ses coins couvriraient tout le bloc
                if (feu < 99u) noteFace(pl + fract(cameraPosition) + vec3(VOXEL_SIZE, VY, VOXEL_SIZE) * 0.5, n, uint(c.x) * 73856093u ^ uint(c.y) * 19349663u ^ uint(c.z) * 83492791u, (trous ? 0x40000000u : 0u) | tl.x | (tl.y << 10u) | (sz << 20u) | (feu > 0u ? 0x20000000u | (feu << 22u) : uint(clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).y * 1.0666667 - 0.0333333, 0.0, 1.0) * 3.0 + 0.5) << 22u) | (pente << 24u));
            }
  #endif
            uint shp = matS == 10101 ? 1u : (matS == 10102 ? 2u : 0u);
            bool tor = matS == 10051 || matS == 10053 || matS == 10054;
            // torche au sol : 3, torche murale : 4 a 7 selon le mur ; plante : 8
            if (tor) { vec3 mb = at_midBlock.xyz; shp = abs(mb.x) > 22.0 && abs(mb.z) < 14.0 ? (mb.x > 0.0 ? 4u : 5u) : (abs(mb.z) > 22.0 && abs(mb.x) < 14.0 ? (mb.z > 0.0 ? 6u : 7u) : 3u); }
            else if (matS == 10001 || matS == 10002 || matS == 10005) shp = 8u;
            else if (matS == 10034) shp = abs(n.x) > 0.5 ? 11u : 10u;
            else if (matS == 10030) shp = 9u; // surface de l'eau, pour la voir dans les reflets
            vec4 L = lightTable(matS);
  #ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
            if (L.a < 0.5 && at_midBlock.w > 0.5) L = vec4(0.0, 0.0, 0.0, at_midBlock.w);
            else if (L.a > 0.5 && at_midBlock.w < 0.5 && matS != 10062 && matS != 10064 && matS != 10065 && matS < 10080) L.a = 0.0;
  #endif
            vec3 col = tint.rgb;
            if (L.a > 0.5) {
                col = L.rgb;
                if (luma(col) < 0.01) { col = textureLod(gtexture, mc_midTexCoord, 3.0).rgb; col /= max(max(col.r, col.g), max(col.b, 0.05)); }
                col = sqrt(col);
            }
            bool metal = matS >= 10010 && matS <= 10013;
            vec2 lm = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy * 1.0666667 - 0.0333333, 0.0, 1.0);
            bool maxi = min(lm.x, lm.y) > 0.97; float av = -dot(at_midBlock.xyz, n) / 64.0;
            if (maxi && (matS < 10001 || matS > 10005 && matS < 10030 || matS >= 10080 && matS <= 10089 || matS == 10054 && av > 0.49) && min(tint.r, min(tint.g, tint.b)) > 0.98) {
                // bloc dont un pack fait briller des pixels : seule la lumiere est notee, le dessin du bloc dessous reste celui de la grille
                vec4 sc = surcouche(mc_midTexCoord, abs(uv - mc_midTexCoord));
                if (sc.a > 0.01 && sc.a < 0.80) {
                    if (matS != 10084 && matS != 10054) { uvec3 k = uvec3(sqrt(sc.rgb) * vec3(31.0, 63.0, 31.0) + 0.5); imageAtomicOr(voxB, c + ivec3(0, VY, 0), (5u << 12u) | (k.r << 16u) | (k.g << 21u) | (k.b << 27u)); if (matS < 10080) imageAtomicOr(voxA, c, 1u << 26u); }
                    c = ivec3(-1);
                }
            }
            if (matS >= 10080 && matS <= 10089 && maxi) lm.y = 0.0;
            if (c.x >= 0) {
            uint a = tl.x | (tl.y << 10u) | (sz << 20u) | (uint(lm.y * 15.0 + 0.5) << 22u) | (uint(clamp(L.a, 0.0, 15.0) + 0.5) << 26u);
            if (matS >= 10081 && matS <= 10088 && L.a < 0.5) a |= 1u << 26u; // minerai : voir plus bas dans voxB si un pack le fait briller
            if (solid) a |= 0x40000000u;
            uvec3 cb = uvec3(clamp(col, 0.0, 1.0) * 255.0 + 0.5);
            bool area = L.a > 0.5 && (matS == 10050 || matS == 10052 || matS == 10064 || matS == 10065);
            uint b = cb.r | (cb.g << 8u) | (cb.b << 16u) | (shp << 24u) | (((L.a > 0.5) ? area : metal) ? 0x10000000u : 0u);
            if (n.y > 0.5) imageAtomicMax(voxA, c + ivec3(0, VY, 0), a);
  #ifdef FORMES
            bool cote0 = abs(n.y) < 0.5 && (solid || min(hs.x, hs.y) > 3.0); // la tranche d'une vitre ne remplace pas son image
  #else
            bool cote0 = abs(n.y) < 0.5;
  #endif
            imageAtomicMax(voxA, c, cote0 ? (a | 0x80000000u) : a);
            if (tor) imageAtomicMax(voxB, c, b);
            else if (min(tint.r, min(tint.g, tint.b)) > 0.98 && L.a < 0.5) imageAtomicCompSwap(voxB, c, 0u, b);
            else imageStore(voxB, c, uvec4(b));
            // morceau qui depasse du cube (pack 3D, mod) : la face en dessous est notee, son relief ne doit pas glisser
            bool sort = av > 0.503;
            if (sort || av < 0.49 && min(hs.x, hs.y) < 3.75) { // petite piece posee sur une face en retrait (dalle, escalier 3D) : bits 6 a 11
                uint cote = n.x > 0.99 ? 1u : (n.x < -0.99 ? 2u : (n.y > 0.99 ? 4u : (n.y < -0.99 ? 8u : (n.z > 0.99 ? 16u : (n.z < -0.99 ? 32u : 0u)))));
                if (cote != 0u) imageAtomicOr(voxB, c + ivec3(0, VY, 0), sort ? cote : cote << 6u);
            }
            // lumiere du ciel dans la case vide devant la face (pour les faces en creux des packs 3D)
            ivec3 c2 = c + ivec3(floor(n + 0.5));
            if (dot(at_midBlock.xyz, n) < -27.0 && all(greaterThanEqual(c2, ivec3(0))) && all(lessThan(c2, ivec3(VOXEL_SIZE, VY, VOXEL_SIZE)))) imageAtomicMax(voxA, c2, uint(lm.y * 15.0 + 0.5) << 22u);
            }
        }
    }
  #if defined FORMES && !defined TERRPASS && !defined ENTPASS
    // coffres, lits, panneaux... : dessines a part par le jeu, leur couleur moyenne suffit dans un miroir
    if ((gl_VertexID & 1) == 0 && blockEntityId >= 10000 && blockEntityId < 11000 && blockEntityId != 10070 && dot(at_midBlock.xyz, at_midBlock.xyz) < 0.5) {
        vec3 n = normalize(mat3(shadowModelViewInverse) * (gl_NormalMatrix * gl_Normal)), s = vec3(0.0); float k = 0.0; vec2 hf = abs(uv - mc_midTexCoord);
        for (int i = 0; i < 4; i++) { vec4 x = lireNet(gtexture, mc_midTexCoord + (vec2(float(i & 1), float(i >> 1)) - 0.5) * hf); if (x.a > 0.1) { s += x.rgb; k += 1.0; } }
        if (k > 0.5) {
            vec3 vg = pl + fract(cameraPosition) + vec3(VOXEL_SIZE, VY, VOXEL_SIZE) * 0.5; uvec3 q = uvec3(clamp(s / k * tint.rgb, 0.0, 1.0) * 255.0 + 0.5);
            noteFace(vg, n, uint(int(floor(dot(vg, n) * 32.0 + 0.75))), 0x20000000u | q.r | (q.g << 8u) | (q.b << 16u));
        }
    }
  #endif
#endif
#ifdef PLAYER
    // le joueur : position et texture de chaque sommet, pour le voir dans les reflets
    isPl = 0;
    if (entityId == 10200 && all(equal(textureSize(gtexture, 0), ivec2(64)))) {
        int id = gl_VertexID & 2047; isPl = 1; vec2 q = floor(uv * 64.0 + 0.5);
        imageStore(playV, ivec2(id & 63, id >> 6), vec4((shadowModelViewInverse * v).xyz, q.x + q.y * 128.0 + 1.0));
    }
#endif
#if SHADOW_QUALITY == 0 || defined NETHER
    gl_Position = vec4(-10.0, -10.0, -10.0, 1.0);
#else
    gl_Position = gl_ProjectionMatrix * v;
    float d = length(gl_Position.xy) * 0.9 + 0.1;
    gl_Position.xy /= d; gl_Position.z *= 0.2;
#endif
}
#endif
#ifdef FSH
in vec2 uv; in vec4 tint; flat in int matS;
uniform sampler2D gtexture;
#ifdef PLAYER
flat in int isPl;
layout(rgba8) uniform writeonly image2D skin0;
#endif
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
void main() {
#ifdef SOLIDPASS
    o0 = vec4(1.0); // blocs opaques : rien a lire, la carte peut trier la profondeur en avance
#else
  #ifdef SANS_IRIS
    vec4 c = texture(gtexture, uv) * tint; if (c.a < 0.3) discard; // une seule lecture : cette carte ne se voit jamais de pres
  #else
    vec4 c = lireNetAuto(gtexture, uv) * tint;
  #endif
#ifdef PLAYER
    if (isPl == 1) imageStore(skin0, ivec2(uv * 64.0), lireNet(gtexture, uv));
#endif
    if (c.a < 0.1) discard;
    if (matS == 10030) c = vec4(0.62, 0.86, 0.96, 0.35);
    o0 = c;
#endif
}
#endif
