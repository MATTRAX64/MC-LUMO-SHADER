#include "/lib/settings.glsl"
// blocs non pleins vus dans les miroirs : les vraies faces (dalles, barrieres, portes, coffres, packs 3D, mods) remplissent des mini-cubes 8x8x8 par bloc
layout(local_size_x = 64, local_size_y = 1, local_size_z = 1) in;
const ivec3 workGroups = ivec3(2048, 1, 1);
uniform usampler3D facesS;
layout(r32ui) uniform uimage3D voxA;
layout(r32ui) uniform uimage3D petits;
layout(r32ui) uniform uimage3D formes;
const ivec3 M0 = ivec3(VOXEL_SIZE / 2 - 32, VY / 2 - 16, VOXEL_SIZE / 2 - 32);
void point(ivec3 s, uint info) { // s : mini-cube (8 par bloc) dans la zone de 64 x 32 x 64 blocs
    if (any(lessThan(s, ivec3(0))) || any(greaterThanEqual(s, ivec3(512, 256, 512)))) return;
    ivec3 c = s >> 3, q = s & 7; uint v = imageLoad(voxA, c + M0).r; if ((v & 0x40000000u) != 0u) return; // bloc plein : deja dans la grille
    if ((v & 0x3FFFFFu) == 0u) imageAtomicOr(voxA, c + M0, 1u << 20u); // case vide ou un morceau deborde : le rayon doit s'y arreter
    imageAtomicOr(petits, ivec3(c.x * 4 + (q.y >> 1), c.y * 4 + (q.z >> 1), c.z), 1u << uint(q.x + 8 * (q.y & 1) + 16 * (q.z & 1)));
    imageAtomicMax(formes, c, info);
}
void main() {
    int i = int(gl_GlobalInvocationID.x); ivec3 k = ivec3(i & 255, (i >> 8) & 255, (i >> 16) * 3);
    uint u = texelFetch(facesS, k + ivec3(0, 0, 2), 0).r; if (u == 0u) return;
    uint a = texelFetch(facesS, k, 0).r, b = texelFetch(facesS, k + ivec3(0, 0, 1), 0).r; if (a == 0u || b == 0u) return;
    // coins opposes de la face, en 1/32 de bloc
    ivec3 p = ivec3(int(a & 2047u), int((a >> 11u) & 1023u), int(a >> 21u)), q = ivec3(int(b & 2047u), int((b >> 11u) & 1023u), int(b >> 21u));
    ivec3 lo = min(p, q), hi = max(p, q), d = hi - lo; if (max(d.x, max(d.y, d.z)) > 40) return;
    if ((u & 0x60000000u) == 0x60000000u) { // feuille mince : le rayon la croise exactement, sans mini-cubes
        ivec3 m = ivec3((lo.x + hi.x) >> 1, lo.y + 1, (lo.z + hi.z) >> 1) >> 5; if (all(lessThan(m, ivec3(64, 32, 64)))) imageAtomicMax(formes, m, u & 0xE3FFFFFFu); return;
    }
    int ax = int((u >> 27u) & 3u); bool pos = (u & 0x04000000u) != 0u; uint info = u & 0xE0FFFFFFu;
    if (ax < 3) {
        if ((ax == 0 ? d.x : (ax == 1 ? d.y : d.z)) > 1) return; // deux faces melangees
        int h = (ax == 0 ? p.x : (ax == 1 ? p.y : p.z));
        if ((h & 31) == 0) { // face sur la limite du bloc et tournee vers son propre bloc (barreaux, vitres) : elle ne deborde pas sur la case vide d'a cote
            ivec3 m = (lo + hi) >> 1; if (ax == 0) m.x = pos ? h - 1 : h; else if (ax == 1) m.y = pos ? h - 1 : h; else m.z = pos ? h - 1 : h;
            if ((imageLoad(voxA, (m >> 5) + M0).r & 0xFFFFFu) == 0u) pos = !pos;
        }
        h = (h * 2 + (pos ? -1 : 1)) >> 3; // couche juste derriere la face
        ivec3 s0 = lo >> 2, s1 = max((hi + 3) >> 2, s0 + 1) - 1;
        if (ax == 0) { s0.x = h; s1.x = h; } else if (ax == 1) { s0.y = h; s1.y = h; } else { s0.z = h; s1.z = h; }
        s1 = min(s1, s0 + 10);
        for (int z = s0.z; z <= s1.z; z++) for (int y = s0.y; y <= s1.y; y++) for (int x = s0.x; x <= s1.x; x++) point(ivec3(x, y, z), info);
    } else if (((u >> 24u) & 3u) != 0u) { // piece inclinee (rail en pente d'un pack 3D) : la hauteur suit la pente
        bool sx = ((u >> 24u) & 3u) == 1u; int n = clamp((sx ? d.x : d.z) >> 1, 1, 20);
        ivec2 w = (sx ? ivec2(lo.z, max(hi.z - 1, lo.z)) : ivec2(lo.x, max(hi.x - 1, lo.x))) >> 2;
        for (int j = 0; j < n; j++) { ivec3 s = (p * (2 * n - 2 * j - 1) + q * (2 * j + 1)) / (2 * n); s.y -= pos ? 1 : 0; s >>= 2; for (int k = w.x; k <= min(w.y, w.x + 10); k++) point(sx ? ivec3(s.x, s.y, k) : ivec3(k, s.y, s.z), info); }
    } else { // face en biais : on la suit d'un coin a l'autre
        int n = clamp(max(d.x, d.z) >> 1, 1, 16), m = max((hi.y + 3) >> 2, (lo.y >> 2) + 1);
        for (int j = 0; j < n; j++) { ivec3 s = (p * (2 * n - 2 * j - 1) + q * (2 * j + 1)) / (2 * n); for (int y = lo.y >> 2; y < min(m, (lo.y >> 2) + 11); y++) point(ivec3(s.x >> 2, y, s.z >> 2), info); }
    }
}
