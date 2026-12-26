// grille 3D de blocs autour du joueur : lumiere coloree + raytracing
// voxA : 0-9 u, 10-19 v (tuiles de 16 px), 20-21 taille, 22-25 ciel, 26-29 emission, 30 plein, 31 face laterale
// voxB : rgb teinte ou couleur de lumiere, 24-27 forme (1 dalle basse, 2 dalle haute), 28 metal, 29-31 lumiere de bloc
uniform usampler3D voxAS;
uniform usampler3D voxBS;
uniform sampler3D vueS0;
uniform sampler3D vueS1;
uniform sampler2D atlasTex;
#ifdef NEE
uniform usampler3D binNS;
#endif
const vec3 VDIM = vec3(VOXEL_SIZE, VY, VOXEL_SIZE);
vec3 toVoxel(vec3 pl) { return pl + fract(cameraPosition) + VDIM * 0.5; }
bool inVoxel(vec3 v) { return all(greaterThan(v, vec3(1.0))) && all(lessThan(v, VDIM - 1.0)); }
vec3 floodRaw(vec3 v) {
    vec3 u = v / VDIM;
    return (frameCounter & 1) == 0 ? texture(vueS0, u).rgb : texture(vueS1, u).rgb;
}
// pixels lumineux d'un pack de textures sur ce bloc : couleur (racine) et force
vec4 lueurPack(ivec3 c) { uint b = texelFetch(voxBS, c + ivec3(0, VY, 0), 0).r; return vec4(float((b >> 16u) & 31u) / 31.0, float((b >> 21u) & 63u) / 63.0, float(b >> 27u) / 31.0, float((b >> 12u) & 15u)); }
// vague qui part d'une lampe retiree (voir shadowcomp)
float floodWave(vec3 v) { return floor(mod(((frameCounter & 1) == 0 ? texelFetch(vueS0, ivec3(v), 0).a : texelFetch(vueS1, ivec3(v), 0).a), 1024.0) / 32.0 + 0.01); }
vec3 floodCurve(vec3 l) { float m = max(max(l.r, l.g), max(l.b, 1e-5)); return l / m * (pow(m, 0.72) * 1.9); }
float voxelFade(vec3 v) { vec3 e = abs(v / VDIM - 0.5) * 2.0; return sat((1.0 - max(e.x, max(e.y, e.z))) * 8.0); }
bool solidAt(vec3 c) { return (texelFetch(voxAS, ivec3(c), 0).r & 0x40000000u) != 0u; }
// point dans un bloc plein (relief d'un pack 3D) : ramene dans la case libre la plus proche ; dn = direction de cette case
bool openCell(inout vec3 vp, inout vec3 dn) {
    vec3 c = floor(vp); if (!solidAt(c)) return false;
    vec3 f = vp - c - 0.5, s = vec3(f.x < 0.0 ? -1.0 : 1.0, f.y < 0.0 ? -1.0 : 1.0, f.z < 0.0 ? -1.0 : 1.0), k = abs(f) + 0.6 * max(dn * s, vec3(0.0));
    for (int i = 0; i < 3; i++) {
        vec3 m = k.x >= k.y && k.x >= k.z ? vec3(1, 0, 0) : (k.y >= k.z ? vec3(0, 1, 0) : vec3(0, 0, 1));
        if (!solidAt(c + s * m)) { vp = mix(vp, c + 0.5 + s * 0.53, m); dn = s * m; return true; }
        k -= m * 10.0;
    }
    return false;
}
void insetLight(vec3 pl, vec3 gn, inout vec2 lm) {
    vec3 vp = toVoxel(pl) + gn * 0.02, dn = gn; if (!inVoxel(vp)) return;
    if (openCell(vp, dn)) { lm.y = max(lm.y, float((texelFetch(voxAS, ivec3(vp), 0).r >> 22u) & 15u) / 15.0); lm.x = max(lm.x, 0.07); }
}
// petits rebords des packs 3D : eclaires comme la face ou ils sont poses (sinon contours d'une autre couleur qui sautent)
vec3 reliefNormal(vec3 pl, vec3 n, vec3 rel) {
    if (dot(rel, rel) < 1e-5) return n;
    vec3 a = abs(n), r = abs(rel); vec3 ma = a.x > a.y && a.x > a.z ? vec3(1.0, 0.0, 0.0) : (a.y > a.z ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0)); if (dot(a, ma) < 0.9) return n;
    float own = 0.5 - dot(rel * sign(n), ma); r = mix(r, vec3(-1.0), ma);
    vec3 mb = r.x > r.y && r.x > r.z ? vec3(1.0, 0.0, 0.0) : (r.y > r.z ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0)); float oth = 0.5 - dot(r, mb);
    if (own < 0.10 || own < oth + 0.03 || oth > 0.20) return n;
    vec3 c = toVoxel(pl) - rel; if (!inVoxel(c) || !solidAt(floor(c))) return n;
    vec3 o = mb * sign(rel); if (solidAt(floor(c) + o)) return n;
    return normalize(o + n * 0.30);
}
// demi-bloc : dalle ou escalier
bool halfBlock(uint a, vec3 c, vec3 ro, vec3 rd, vec3 side, inout float t, inout vec3 mask) {
    if ((a & 0xFFFFFu) == 0u) return false;
    uint shp = (texelFetch(voxBS, ivec3(c), 0).r >> 24u) & 15u; if (shp == 0u || shp > 2u) return false;
    float fy = ro.y + rd.y * t - c.y; if (shp == 1u ? fy < 0.5 : fy > 0.5) return true;
    float t2 = (c.y + 0.5 - ro.y) / (abs(rd.y) < 1e-6 ? 1e-6 : rd.y); if (t2 <= t || t2 >= min(side.x, min(side.y, side.z))) return false;
    t = t2; mask = vec3(0.0, 1.0, 0.0); return true;
}
// we : entree dans l'eau (< 0 : pas d'eau), wi : face (0 dessus, 1 x, 2 z) ; ve, vt, vi : premiere glace ou vitre coloree traversee (0 y, 1 x, 2 z)
struct Hit { vec3 glow; bool ok; vec3 pos; vec3 n; uint a; uint b; float t; vec3 alb; vec3 tint; float we; int wi; vec4 ve; float vt; int vi; };
vec3 axe(int i, vec3 rd) { return i == 0 ? vec3(0.0, rd.y < 0.0 ? 1.0 : -1.0, 0.0) : (i == 1 ? vec3(rd.x < 0.0 ? 1.0 : -1.0, 0.0, 0.0) : vec3(0.0, 0.0, rd.z < 0.0 ? 1.0 : -1.0)); }
#ifdef SHAPE_REFLECT
vec4 tileAt(uint a, vec2 luv) {
    float ts = 16.0 * exp2(float((a >> 20u) & 3u)); vec2 px = vec2(float(a & 1023u), float((a >> 10u) & 1023u)) * 16.0;
    return textureLod(atlasTex, (px + clamp(luv * ts, vec2(0.5), vec2(ts - 0.5))) / vec2(textureSize(atlasTex, 0)), 0.0);
}
#ifdef FORMES
uniform usampler3D petitsS;
uniform usampler3D formesS;
const ivec3 M0 = ivec3(VOXEL_SIZE / 2 - 32, VY / 2 - 16, VOXEL_SIZE / 2 - 32);
// bloc non plein : le rayon avance dans ses mini-cubes 8x8x8 ; te = sortie du bloc ; dep = le rayon part de ce bloc
bool connue; // la case contient une forme notee
bool formeHit(uint a, vec3 c, vec3 ro, vec3 rd, float t0, float te, vec3 mask, bool dep, inout Hit h) {
    ivec3 z = ivec3(c) - M0; if (any(lessThan(z, ivec3(0))) || z.x > 63 || z.y > 31 || z.z > 63) return false;
    uint f = texelFetch(formesS, z, 0).r; if (f == 0u) return false;
    connue = true;
    if ((f & 0x60000000u) == 0x60000000u) { // rail, nenuphar : feuille a plat (1 a 4 selon son sens) ou en pente (5 a 8)
        uint k = (f >> 22u) & 15u; vec3 o = ro - c; vec2 g = k == 5u ? vec2(1, 0) : (k == 6u ? vec2(-1, 0) : (k == 7u ? vec2(0, 1) : (k == 8u ? vec2(0, -1) : vec2(0.0)))); float b0 = k == 6u || k == 8u ? 1.0 : 0.0;
        float de = rd.y - dot(g, rd.xz), tp = (0.0625 + b0 + dot(g, o.xz) - o.y) / (abs(de) < 1e-6 ? 1e-6 : de); vec2 p2 = o.xz + rd.xz * tp;
        if (tp > max(t0 - 1e-3, 1e-3) && all(greaterThan(p2, vec2(-0.001))) && all(lessThan(p2, vec2(1.001)))) {
            p2 = clamp(p2, 0.001, 0.999); vec2 tu = k == 2u || k == 5u || k == 6u ? vec2(p2.y, 1.0 - p2.x) : (k == 3u ? 1.0 - p2 : (k == 4u ? vec2(1.0 - p2.y, p2.x) : p2));
            uint b = texelFetch(voxBS, ivec3(c), 0).r, ta = (f & 0x3FFFFFu) | (a & 0x03C00000u); vec4 tx = tileAt(ta, tu);
            if (tx.a > 0.1) { h.ok = true; h.t = tp; h.pos = ro + rd * tp; h.n = normalize(vec3(-g.x, 1.0, -g.y)) * (de > 0.0 ? -1.0 : 1.0); h.a = ta; h.b = b & 0xFFFFFFu; h.alb = toLinear(tx.rgb * vec3(float(b & 255u), float((b >> 8u) & 255u), float((b >> 16u) & 255u)) / 255.0); return true; }
        }
        f &= 0xDFFFFFFFu;
    }
    vec3 inv = 1.0 / max(abs(rd), vec3(1e-6)), st = vec3(rd.x < 0.0 ? -1.0 : 1.0, rd.y < 0.0 ? -1.0 : 1.0, rd.z < 0.0 ? -1.0 : 1.0);
    vec3 p = (ro - c + rd * (t0 + 1e-4)) * 8.0, s = clamp(floor(p), vec3(0.0), vec3(7.0)), sd = (st * (s - p) + st * 0.5 + 0.5) * inv, m = mask; float t = t0; bool libre = !dep; ivec3 qa = ivec3(-1); uint w = 0u;
    for (int i = 0; i < 24; i++) {
        bool plein = false;
        for (; i < 24; i++) { // avance dans le vide
            ivec3 q = ivec3(s), qb = ivec3(0, q.yz >> 1); if (qb != qa) { w = texelFetch(petitsS, ivec3(z.x * 4 + qb.y, z.y * 4 + qb.z, z.z), 0).r; qa = qb; }
            if ((w & (1u << uint(q.x + 8 * (q.y & 1) + 16 * (q.z & 1)))) == 0u) libre = true; else if (libre) { plein = true; break; }
            m = step(sd, sd.yzx) * step(sd, sd.zxy); if (m.x + m.y + m.z > 1.5) m = m.x > 0.5 ? vec3(1, 0, 0) : vec3(0, 1, 0);
            t = t0 + dot(sd, m) * 0.125; s += st * m; sd += inv * m;
            if (any(lessThan(s, vec3(0.0))) || any(greaterThan(s, vec3(7.0)))) return false;
        }
        if (!plein) return false;
        vec3 n = -st * m, g = clamp(ro + rd * t - c, 0.001, 0.999), al; uint b = texelFetch(voxBS, ivec3(c), 0).r, ta = a; bool trou = false;
        if ((f & 0x20000000u) != 0u) { al = toLinear(vec3(float(f & 255u), float((f >> 8u) & 255u), float((f >> 16u) & 255u)) / 255.0); ta = a & 0x03C00000u; b = 0u; }
        else {
            if ((a & 0xFFFFFu) == 0u) { ta = (f & 0x3FFFFFu) | (max((a >> 22u) & 15u, ((f >> 22u) & 3u) * 5u) << 22u); b = 0xFFFFFFu; } // morceau qui depasse dans la case vide d'a cote : son image est notee avec la forme
            else if (n.y > 0.5) { uint k = texelFetch(voxAS, ivec3(c) + ivec3(0, VY, 0), 0).r; if (k != 0u) ta = k; }
            vec4 tx = tileAt(ta, m.y > 0.5 ? g.xz : (m.x > 0.5 ? vec2(g.z, 1.0 - g.y) : vec2(g.x, 1.0 - g.y))); trou = tx.a < 0.1;
            if (trou && (f & 0x40000000u) == 0u) { // l'image est vide ici mais la forme est pleine : couleur moyenne du bloc
                float ts = 16.0 * exp2(float((ta >> 20u) & 3u)); tx = textureLod(atlasTex, (vec2(float(ta & 1023u), float((ta >> 10u) & 1023u)) * 16.0 + ts * 0.5) / vec2(textureSize(atlasTex, 0)), 3.0); trou = false;
            }
            al = toLinear(tx.rgb * (((a >> 26u) & 15u) > 1u ? vec3(1.0) : vec3(float(b & 255u), float((b >> 8u) & 255u), float((b >> 16u) & 255u)) / 255.0));
        }
        if (!trou) { h.ok = true; h.pos = ro + rd * t; h.n = n; h.a = ta & 0xBFFFFFFFu; h.b = b; h.t = t; h.alb = al; return true; }
        m = step(sd, sd.yzx) * step(sd, sd.zxy); if (m.x + m.y + m.z > 1.5) m = m.x > 0.5 ? vec3(1, 0, 0) : vec3(0, 1, 0);
        t = t0 + dot(sd, m) * 0.125; s += st * m; sd += inv * m;
        if (any(lessThan(s, vec3(0.0))) || any(greaterThan(s, vec3(7.0)))) return false;
    }
    return false;
}
#endif
// torches et plantes vues dans un reflet
bool shapeHit(uint a, vec3 c, vec3 ro, vec3 rd, vec3 side, float t0, inout Hit h) {
    if ((a & 0xFFFFFu) == 0u) return false;
    uint b = texelFetch(voxBS, ivec3(c), 0).r, shp = (b >> 24u) & 15u; if (shp < 3u || shp == 9u) return false;
    vec3 o = ro - c; float te = min(side.x, min(side.y, side.z)); vec4 tx; float t; vec3 n; vec2 q;
    if (shp >= 10u) { // portail du Nether : une nappe au milieu du bloc
        bool px = shp == 11u; float dn = px ? rd.x : rd.z; if (abs(dn) < 1e-5) return false;
        t = (0.5 - (px ? o.x : o.z)) / dn; if (t < t0 || t > te) return false;
        n = px ? vec3(-sign(rd.x), 0.0, 0.0) : vec3(0.0, 0.0, -sign(rd.z));
        vec3 w = o + rd * t; if (w.y < 0.0 || w.y > 1.0) return false;
        h.glow = toLinear(tileAt(a, vec2(px ? w.z : w.x, 1.0 - w.y)).rgb) * 2.0 * max(EMISSIVE_POWER, 0.4); tx = vec4(0.0);
    } else if (shp == 8u) {
        float best = 1e5; vec4 bx = vec4(0.0);
        for (int i = 0; i < 2; i++) {
            float s = i == 0 ? -1.0 : 1.0, dn = rd.x + s * rd.z; if (abs(dn) < 1e-5) continue;
            t = ((i == 0 ? 0.0 : 1.0) - o.x - s * o.z) / dn; if (t < t0 || t > te || t > best) continue;
            vec3 p = o + rd * t; if (p.y < 0.0 || p.y > 1.0) continue;
            tx = tileAt(a, vec2(p.x, 1.0 - p.y)); if (tx.a < 0.1) continue; best = t; bx = tx;
        }
        if (best > 1e4) return false;
        t = best; tx = bx; n = vec3(0.0, 1.0, 0.0); tx.rgb *= vec3(float(b & 255u), float((b >> 8u) & 255u), float((b >> 16u) & 255u)) / 255.0;
    } else {
        vec3 m = vec3(0.5, 0.3125, 0.5); if (shp == 4u) m = vec3(0.16, 0.53, 0.5); else if (shp == 5u) m = vec3(0.84, 0.53, 0.5); else if (shp == 6u) m = vec3(0.5, 0.53, 0.16); else if (shp == 7u) m = vec3(0.5, 0.53, 0.84);
        vec3 r = vec3(0.0625, 0.3125, 0.0625), iv = 1.0 / vec3(abs(rd.x) < 1e-6 ? 1e-6 : rd.x, abs(rd.y) < 1e-6 ? 1e-6 : rd.y, abs(rd.z) < 1e-6 ? 1e-6 : rd.z);
        vec3 a0 = (m - r - o) * iv, a1 = (m + r - o) * iv, lo = min(a0, a1), hi = max(a0, a1); t = max(lo.x, max(lo.y, lo.z)); if (t < 0.0 || t > min(hi.x, min(hi.y, hi.z))) return false;
        n = lo.x >= t ? vec3(-sign(rd.x), 0, 0) : (lo.y >= t ? vec3(0, -sign(rd.y), 0) : vec3(0, 0, -sign(rd.z)));
        vec3 p = (o + rd * t - m) / r * 0.5 + 0.5; q = abs(n.y) > 0.5 ? vec2(0.4375 + p.x * 0.125, 0.375 + p.z * 0.125) : vec2(0.4375 + (abs(n.x) > 0.5 ? p.z : p.x) * 0.125, 1.0 - p.y * 0.625);
        tx = tileAt(a, q); if (tx.a < 0.1) return false;
        h.glow = toLinear(tx.rgb) * smoothstep(0.62, 0.95, max(tx.r, max(tx.g, tx.b))) * 3.8 * EMISSIVE_POWER;
    }
    h.ok = true; h.pos = ro + rd * t; h.n = n; h.a = a & 0xC3FFFFFFu; h.b = b; h.t = t; h.alb = toLinear(tx.rgb); return true;
}
#endif
#ifdef PLAYER
uniform sampler2D playQS;
uniform sampler2D skinS;
bool playerHit(vec3 ro, vec3 rd, inout float tm, out vec3 alb, out vec3 nr) {
    vec4 b0 = texelFetch(playQS, ivec2(0, 0), 0); int cnt = int(b0.w + 0.5); alb = vec3(0.0); nr = vec3(0.0); if (cnt == 0) return false;
    vec3 iv = 1.0 / vec3(abs(rd.x) < 1e-6 ? 1e-6 : rd.x, abs(rd.y) < 1e-6 ? 1e-6 : rd.y, abs(rd.z) < 1e-6 ? 1e-6 : rd.z), a0 = (b0.xyz - ro) * iv, a1 = (texelFetch(playQS, ivec2(1, 0), 0).xyz - ro) * iv, lo = min(a0, a1), hi = max(a0, a1);
    float tn = max(lo.x, max(lo.y, lo.z)), tf = min(hi.x, min(hi.y, hi.z)); if (tf < max(tn, 0.0) || tn > tm) return false;
    bool ok = false;
    for (int i = 1; i <= cnt; i++) {
        vec4 p = texelFetch(playQS, ivec2(0, i), 0), e1 = texelFetch(playQS, ivec2(1, i), 0), e2 = texelFetch(playQS, ivec2(2, i), 0);
        vec3 n = cross(e1.xyz, e2.xyz); float dn = dot(n, rd); if (abs(dn) < 1e-9) continue;
        float t = dot(n, p.xyz - ro) / dn; if (t < 0.02 || t > tm) continue;
        vec3 q = ro + rd * t - p.xyz; float u = dot(q, e1.xyz) / dot(e1.xyz, e1.xyz), v = dot(q, e2.xyz) / dot(e2.xyz, e2.xyz); if (u < 0.0 || v < 0.0 || u > 1.0 || v > 1.0) continue;
        vec3 w = vec3(p.w, e1.w, e2.w) - 1.0, uy = floor(w / 128.0), ux = w - uy * 128.0;
        vec2 st = vec2(ux.x + (ux.y - ux.x) * u + (ux.z - ux.x) * v, uy.x + (uy.y - uy.x) * u + (uy.z - uy.x) * v);
        vec4 s = texelFetch(skinS, clamp(ivec2(st), ivec2(0), ivec2(63)), 0); if (s.a < 0.3) continue;
        tm = t; alb = toLinear(s.rgb); nr = normalize(n) * -sign(dn); ok = true;
    }
    return ok;
}
#endif
Hit traceVoxel(vec3 ro, vec3 rd, float maxT, int steps, bool detailed) {
    Hit h; h.we = -1.0; h.wi = 0; h.ve = vec4(0.0); h.vt = 0.0; h.vi = 0; bool vit = false;
    h.ok = false; h.glow = vec3(0.0); h.tint = vec3(1.0); h.a = 0u; h.b = 0u; h.alb = vec3(0.0); h.n = vec3(0.0);
    vec3 inv = 1.0 / max(abs(rd), vec3(1e-6)), st = vec3(rd.x < 0.0 ? -1.0 : 1.0, rd.y < 0.0 ? -1.0 : 1.0, rd.z < 0.0 ? -1.0 : 1.0);
    vec3 c = floor(ro), side = (st * (c - ro) + st * 0.5 + 0.5) * inv; float t = 0.0; vec3 mask = vec3(0.0);
#ifdef FORMES
    bool dep = detailed; // le bloc colle au miroir : le rayon part de l'interieur
#else
    const bool dep = false;
#endif
    for (int i = 0; i < steps; i++) {
        uint a = 0u;
        if (dep) { a = texelFetch(voxAS, ivec3(c), 0).r; mask = step(side, side.yzx) * step(side, side.zxy); if ((a & 0x40000000u) != 0u) a = 0u; }
        else for (; i < steps; i++) { // avance dans l'air
            mask = step(side, side.yzx) * step(side, side.zxy);
            if (mask.x + mask.y + mask.z > 1.5) mask = mask.x > 0.5 ? vec3(1, 0, 0) : vec3(0, 1, 0);
            t = dot(side, mask);
            c += st * mask; side += inv * mask;
            if (t > maxT || any(lessThan(c, vec3(0.0))) || any(greaterThanEqual(c, VDIM))) { h.t = t; h.pos = ro + rd * t; return h; }
            a = texelFetch(voxAS, ivec3(c), 0).r; if ((a & 0x403FFFFFu) != 0u) break;
            vit = false;
        }
        if ((a & 0x403FFFFFu) == 0u) {
#ifdef FORMES
            dep = false;
#endif
            continue;
        }
        if ((a & 0x40000000u) == 0u) {
#ifdef FORMES
            connue = false; if (detailed && formeHit(a, c, ro, rd, t, 0.0, mask, dep, h)) return h;
#else
            const bool connue = false;
#endif
#ifdef SHAPE_REFLECT
            if (detailed && !connue && shapeHit(a, c, ro, rd, side, t, h)) return h;
#endif
#ifdef FORMES
            if (dep) { dep = false; continue; }
#endif
            if (detailed) {
                vit = false;
                if (h.we < 0.0 && isEyeInWater != 1 && (a & 0xFFFFFu) != 0u) {
                    uint wb = texelFetch(voxBS, ivec3(c), 0).r;
                    if (((wb >> 24u) & 15u) == 9u) {
                        float ye = ro.y + rd.y * t - c.y, tw = t; bool cote = mask.y < 0.5 && ye < 0.89;
                        if (!cote) tw = rd.y < -1e-5 ? (c.y + 0.89 - ro.y) / rd.y : 1e9;
                        if (tw < min(side.x, min(side.y, side.z)) && tw >= t - 1e-3) { h.we = tw; if (cote) h.wi = mask.x > 0.5 ? 1 : 2; }
                    }
                }
            }
#ifdef FORMES
            if (detailed) { ivec3 z = ivec3(c) - M0; if (all(greaterThanEqual(z, ivec3(0))) && z.x < 64 && z.y < 32 && z.z < 64) continue; } // forme exacte deja testee
#endif
            if (!halfBlock(a, c, ro, rd, side, t, mask)) continue;
        }
        vec3 n = -st * mask;
        if (n.y > 0.5) { uint ta = texelFetch(voxAS, ivec3(c) + ivec3(0, VY, 0), 0).r; if (ta != 0u) a = ta; }
        uint b = texelFetch(voxBS, ivec3(c), 0).r;
        vec3 p = ro + rd * t, f = clamp(p - c, 0.001, 0.999);
        vec2 luv = mask.y > 0.5 ? f.xz : (mask.x > 0.5 ? vec2(f.z, 1.0 - f.y) : vec2(f.x, 1.0 - f.y));
        float ts = 16.0 * exp2(float((a >> 20u) & 3u));
        vec2 px = vec2(float(a & 1023u), float((a >> 10u) & 1023u)) * 16.0;
        vec2 as = vec2(textureSize(atlasTex, 0));
        vec4 tx = detailed ? textureLod(atlasTex, (px + clamp(luv * ts, vec2(0.5), vec2(ts - 0.5))) / as, 0.0) : textureLod(atlasTex, (px + ts * 0.5) / as, 3.0);
        vec3 tn = vec3(float(b & 255u), float((b >> 8u) & 255u), float((b >> 16u) & 255u)) / 255.0;
        if (detailed && tx.a < 0.1) continue;
        uint em = (a >> 26u) & 15u;
        vec3 al = toLinear(tx.rgb * (em > 1u ? vec3(1.0) : tn));
        if (detailed && tx.a < 0.9) { // glace ou vitre coloree : une seule couche par paroi (les blocs colles n'ont pas de face entre eux)
            if (!vit) {
                if (h.ve.a == 0.0 && tx.a > 0.3) { h.ve = vec4(al, tx.a); h.vt = t; h.vi = mask.y > 0.5 ? 0 : (mask.x > 0.5 ? 1 : 2); }
                else h.tint *= mix(vec3(1.0), min(al * 1.6, vec3(1.0)), 0.8);
            }
            vit = true; continue;
        }
        h.ok = true; h.pos = p; h.n = n; h.a = a; h.b = b; h.t = t; h.alb = al;
        return h;
    }
    h.t = t; h.pos = ro + rd * t;
    return h;
}
// eclairage du point touche par un rayon
vec3 shadeHit(Hit h, vec3 sunC, vec3 ambC, bool gi) {
    uint em = (h.a >> 26u) & 15u;
    vec3 pl = h.pos - fract(cameraPosition) - VDIM * 0.5;
    // ciel lu dans la case devant la face : la lumiere du jour ne traverse pas un mur d'un bloc
    float sky = float((texelFetch(voxAS, clamp(ivec3(h.pos + h.n * 0.3), ivec3(0), ivec3(VDIM) - 1), 0).r >> 22u) & 15u) / 15.0;
#ifdef FORMES
    if ((h.a & 0x40000000u) == 0u) sky = max(sky, float((h.a >> 22u) & 15u) / 15.0); // bloc non plein : sa propre lumiere
#endif
    vec3 col = vec3(0.0);
#ifdef NEE
    bool area = (h.b & 0x10000000u) != 0u || !gi;
#else
    bool area = true;
#endif
    if (em > 1u && area) {
        vec3 lc = vec3(float(h.b & 255u), float((h.b >> 8u) & 255u), float((h.b >> 16u) & 255u)) / 255.0;
        float px = em < 9u && (h.a & 0x40000000u) != 0u && (h.b & 0x10000000u) == 0u ? smoothstep(0.01, 0.10, max(h.alb.r, max(h.alb.g, h.alb.b)) - min(h.alb.r, min(h.alb.g, h.alb.b))) * 2.0 : 1.0; // minerai : ses pixels colores seulement
        col += lc * lc * (0.35 + 1.4 * luma(h.alb)) * sq(float(em) / 15.0) * 5.0 * px * BLOCKLIGHT_POWER;
    } else if (!gi && em == 1u) {
        vec4 lp = lueurPack(clamp(ivec3(h.pos - h.n * 0.02), ivec3(0), ivec3(VDIM) - 1)); if (lp.a > 0.5) col += h.alb * smoothstep(0.01, 0.10, max(h.alb.r, max(h.alb.g, h.alb.b)) - min(h.alb.r, min(h.alb.g, h.alb.b))) * 1.6;
    }
    vec3 irr = floodCurve(floodRaw(h.pos + h.n * 0.55)) * 0.85 * BLOCKLIGHT_POWER;
    irr += ambC * sq(sky) * (0.65 + 0.35 * h.n.y) + minAmbient() * 0.6;
#ifdef HAS_SUN
    float ndl = max(dot(h.n, lightDirW()), 0.0);
    if (ndl > 0.0 && sky > 0.0) irr += sunC * (gi ? 1.0 : 0.62) * ndl * shadowHard(pl + h.n * 0.09);
#endif
    return col + h.glow + h.alb * irr;
}

#ifdef NEE
// rayon d'ombre vers une lampe : 0 = cache, sinon teinte des vitres traversees
vec3 visibility(vec3 a, vec3 b) {
    vec3 d = b - a; float l = length(d); d /= max(l, 1e-4);
    vec3 inv = 1.0 / max(abs(d), vec3(1e-6)), st = vec3(d.x < 0.0 ? -1.0 : 1.0, d.y < 0.0 ? -1.0 : 1.0, d.z < 0.0 ? -1.0 : 1.0);
    vec3 c = floor(a), e = floor(b), side = (st * (c - a) + st * 0.5 + 0.5) * inv, tr = vec3(1.0); vec3 m = vec3(0.0);
    for (int i = 0; i < 40; i++) {
        m = step(side, side.yzx) * step(side, side.zxy); if (m.x + m.y + m.z > 1.5) m = m.x > 0.5 ? vec3(1, 0, 0) : vec3(0, 1, 0);
        float t = dot(side, m); c += st * m; side += inv * m;
        if (t >= l || all(lessThan(abs(c - e), vec3(0.5)))) break;
        uint v = texelFetch(voxAS, ivec3(c), 0).r; if ((v & 0x40000000u) == 0u) { if (halfBlock(v, c, a, d, side, t, m) && t < l) return vec3(0.0); continue; }
        vec3 f = clamp(a + d * t - c, 0.001, 0.999); vec2 luv = m.y > 0.5 ? f.xz : (m.x > 0.5 ? vec2(f.z, 1.0 - f.y) : vec2(f.x, 1.0 - f.y));
        float ts = 16.0 * exp2(float((v >> 20u) & 3u)); vec2 px = vec2(float(v & 1023u), float((v >> 10u) & 1023u)) * 16.0;
        vec4 tx = textureLod(atlasTex, (px + clamp(luv * ts, vec2(0.5), vec2(ts - 0.5))) / vec2(textureSize(atlasTex, 0)), 0.0);
        if (tx.a > 0.9) return vec3(0.0);
        if (tx.a > 0.1) tr *= min(toLinear(tx.rgb) * 1.5, vec3(1.0));
    }
    return tr;
}
// une lampe tiree au sort parmi les plus proches (reservoir), avec ombre raytracee
vec3 torchLight(vec3 vp, vec3 n, vec4 r) {
    ivec3 cell = clamp(ivec3(vp) / 8, ivec3(0), ivec3(BINS, BINS / 2, BINS) - 1);
    int cnt = int(texelFetch(binNS, ivec3(cell.xy, cell.z * 33), 0).r); if (cnt == 0) return vec3(0.0);
    cnt = min(cnt, 32); int tries = min(cnt, 6 + 2 * TORCH_SHADOWS); float ws = 0.0, wp = 0.0; vec3 bp = vec3(0.0), bc = vec3(0.0); float rr = r.x;
    for (int i = 0; i < tries; i++) {
        int k = cnt <= tries ? i : int(fract(r.y + float(i) * 0.618034) * float(cnt));
        uint q = texelFetch(binNS, ivec3(cell.xy, cell.z * 33 + 1 + min(k, 31)), 0).r;
        ivec3 lp = ivec3(int(q & 255u), int((q >> 8u) & 255u), int((q >> 16u) & 255u)); float em = float((q >> 24u) & 15u) / 15.0;
        vec3 c = vec3(lp) + 0.5, d = c - vp; float d2 = max(dot(d, d), 0.35); float nl = max(dot(n, d) / sqrt(d2) + 0.08, 0.0); float rg = 16.0 * em + 1.0;
        float w = em * em * nl / d2 * sq(sat(1.0 - sq(d2 / (rg * rg)))); if (w <= 0.0) continue;
        ws += w; rr = fract(rr + 0.754877); if (rr * ws < w) {
            vec3 lc; if ((q & 0x10000000u) != 0u) lc = lueurPack(lp).rgb; else { uint b = texelFetch(voxBS, lp, 0).r; lc = vec3(float(b & 255u), float((b >> 8u) & 255u), float((b >> 16u) & 255u)) / 255.0; }
            bp = c; bc = lc * lc; wp = w; }
    }
    if (wp <= 0.0) return vec3(0.0);
    float full = ((texelFetch(voxAS, ivec3(bp), 0).r & 0x40000000u) != 0u) ? 0.48 : 0.12;
    vec3 tgt = bp + (vec3(r.z, r.w, fract(r.z * 7.3 + r.w)) - 0.5) * 2.0 * full * 0.95;
    return bc * ws * (float(cnt) / float(tries)) * visibility(vp, tgt) * 9.5 * BLOCKLIGHT_POWER;
}
#endif
