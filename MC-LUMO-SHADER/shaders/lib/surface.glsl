// eclairage direct + relief (normal maps, height maps) + aides visuelles
void shade(vec3 pl, vec3 n, vec3 gn, vec2 lm, float ao, float sss, out vec3 direct, out vec3 amb) {
    direct = vec3(0.0);
#ifdef HAS_SUN
    vec3 l = lightDirW();
    float ndl = dot(n, l), gnl = dot(gn, l);
    float w = max(ndl, 0.0) * smoothstep(-0.02, 0.08, gnl);
    w = mix(w, 0.45 + 0.35 * max(-gnl, 0.0), sss);
    #if defined PARTICLE || defined WATER
    w = 0.6;
    #endif
    if (w > 0.001) direct = sunC * w * sunShadow(pl, gn, sat(gnl), dither(gl_FragCoord.xy), lm.y);
#endif
    float aoS = mix(1.0, ao, 0.85);
#if SHADOW_DARK > 0 && defined HAS_SUN
    aoS *= 1.0 - 0.085 * float(SHADOW_DARK) * smoothstep(0.55, 0.95, lm.y) * (1.0 - sat(luma(direct) / (luma(sunC) * 0.5 + 1e-4)));
#endif
    direct *= mix(1.0, ao, 0.25);
    amb = ambientLight(pl, n, lm, ambC) * aoS;
    direct += handLight(pl, n) * aoS + flashlight(pl, n);
}
vec2 wrapTile(vec2 lc) { return midT + (fract(lc) - 0.5) * 2.0 * halfT; }
// relief en pixels, regle selon le bloc : x = profondeur, y = contraste
vec2 reliefBloc() {
    if ((mat >= 10010 && mat <= 10015) || mat == 10018 || mat == 10020 || mat == 10021 || mat == 10031) return vec2(0.0); // metal, pierres polies, glace : miroirs plats
    if (mat == 10003) return vec2(0.34, 1.7); // feuilles : leger
    if (mat == 10016) return vec2(0.22, 1.6); // beton
    if (mat == 10017) return vec2(0.50, 2.4); // planches
    if (mat == 10022) return vec2(0.62, 2.6); // briques et paves
    if (mat == 10023 || mat == 10027) return vec2(0.32, 2.0); // sable, neige, laine
    if (mat == 10024) return vec2(0.70, 2.4); // troncs
    if (mat == 10019) return vec2(0.45, 2.0);
    return vec2(0.55, 2.0);
}
float moyT = 0.5; vec2 relK = vec2(0.0);
float mouille = 0.0; // 1 = face sous la pluie
#define FORCE min(NORMAL_STRENGTH * (1.0 + 0.7 * mouille), 1.0) // force du relief : ombres des creux et bords ; les creux mouilles ressortent plus
// raccord avec les blocs voisins (+u, -u, +v, -v) : 1 = meme bloc, le relief continue dedans ; 0 = autre bloc, air ou texture tournee au hasard, le bord reste a plat
vec4 joint = vec4(1.0);
bool fixe = false, calque = false, herbe = false; // fixe : face avec morceaux 3D, chaque pixel se creuse sur place ; calque : texture a trous posee sur une autre ; herbe : cote d'un bloc d'herbe
bool vert(vec3 c) { return c.g > c.r * 1.12 && c.g > c.b * 1.12; }
#ifdef TERRAIN
void voisins(vec3 pl, vec3 n, vec3 tu, vec3 tv, vec2 q, vec2 tp, float ppb) {
    vec4 b = vec4(tp.x - q.x, q.x, tp.y - q.y, q.y); float pu = dot(relB, tu), pv = dot(relB, tv), pn = dot(relB, n);
    // un bord a l'interieur du bloc (dalle, escalier, muret, chemin) reste a plat ; au bord du bloc le relief peut continuer chez le voisin
    if (mat == 10003) { joint = vec4(1.0); calque = true; fixe = herbe = false; return; }
    joint = step(vec4(0.494), vec4(pu, -pu, pv, -pv) + b / ppb);
    // calque pose sur une autre face (herbe teintee, minerai lumineux, bordures) : il a des trous
    calque = textureLod(gtexture, midT, 4.0).a < 0.97 || min(lireNet(gtexture, midT + halfT * vec2(-0.92, 0.92)).a, lireNet(gtexture, midT + halfT * vec2(0.92, 0.92)).a) < 0.5;
    // bloc d'herbe du jeu ou d'un mod : haut vert, bas non vert ; sa bande verte est recouverte par un calque teinte
    herbe = !calque && (mat == 10025 || mat < 10000) && abs(n.y) < 0.5 && vert(lireNet(gtexture, midT - halfT * vec2(0.06, 0.94)).rgb) && !vert(lireNet(gtexture, midT + halfT * vec2(0.06, 0.94)).rgb);
    fixe = false;
#ifdef VOXEL
    vec3 c = floor(toVoxel(pl) - relB); bool dans = inVoxel(c - 1.0) && inVoxel(c + 2.0);
    if (dans && !calque && !herbe) { // l'herbe garde son relief : sa bande verte ne glisse deja pas
        uint f = texelFetch(voxBS, ivec3(c) + ivec3(0, VY, 0), 0).r;
        if (pn < 0.49) f >>= 6u;
        if (f != 0u) fixe = (f & (n.x > 0.5 ? 1u : (n.x < -0.5 ? 2u : (n.y > 0.5 ? 4u : (n.y < -0.5 ? 8u : (n.z > 0.5 ? 16u : 32u)))))) != 0u;
    }
#endif
    if (mat == 10026 || (mat == 10025 || mat == 10027 || mat == 10103) && abs(n.y) > 0.5) { joint = vec4(0.0); return; }
#ifdef VOXEL
    if (!dans) return;
    uint a = texelFetch(voxAS, ivec3(c), 0).r & 0x403FFFFFu; if ((a & 0xFFFFFu) == 0u) return;
    vec3 N = floor(n + 0.5), U = floor(tu + 0.5), V = floor(tv + 0.5);
    for (int i = 0; i < 4; i++) if (b[i] < 2.2 && joint[i] > 0.5) { // seulement pres du bord
        vec3 d = c + (i == 0 ? U : (i == 1 ? -U : (i == 2 ? V : -V)));
        float ok = (texelFetch(voxAS, ivec3(d), 0).r & 0x403FFFFFu) == a && (pn < 0.49 || !solidAt(d + N)) ? 1.0 : 0.0;
        if (i == 0) joint.x = ok; else if (i == 1) joint.y = ok; else if (i == 2) joint.z = ok; else joint.w = ok;
    }
#endif
}
#endif
float heightAt(vec2 c, vec2 tp) {
    if (c.x > tp.x - 1.5 && joint.x < 0.5 || c.x < 0.5 && joint.y < 0.5 || c.y > tp.y - 1.5 && joint.z < 0.5 || c.y < 0.5 && joint.w < 0.5) return 1.0;
    vec2 u = wrapTile((c + 0.5) / tp);
    if (calque && lireNet(gtexture, u).a < 0.1) return 1.0 - 0.75 * relK.x;
    if (herbe && vert(lireNet(gtexture, u).rgb)) return 1.0;
    float h = lireNet(normals, u).a;
#ifdef POM_AUTO
    // un pixel clair reste en haut, un pixel sombre se creuse, par paliers nets
    if (h > 0.997 && relK.x > 0.0) {
        vec3 x = lireNet(gtexture, u).rgb; float s = sat((1.04 - luma(x) / moyT) * relK.y);
        if (mat >= 10080 && mat <= 10089) s = mix(0.35 + 0.65 * s, 0.0, smoothstep(0.10, 0.24, max(x.r, max(x.g, x.b)) - min(x.r, min(x.g, x.b)))); // le minerai ressort de la pierre
        h = 1.0 - 0.75 * relK.x * floor(s * 5.0 + 0.5) / 5.0;
    }
#endif
    return h;
}
// rn : pente du bord touche ; so : ombre du soleil entre les pixels en relief ; lt : soleil vu depuis la face
vec2 parallax(vec2 u0, vec3 pl, mat3 tbn, vec3 lt, float dist, float fp, out float occ, out vec3 rn, out float so) {
    occ = 1.0; rn = vec3(0.0); so = 1.0;
#if defined POM && defined TERRAIN
    vec3 vt = normalize(transpose(tbn) * (pl - gbufferModelViewInverse[3].xyz)); vec2 lc = (u0 - midT) / max(halfT * 2.0, vec2(1e-6)) + 0.5;
    float fade = (1.0 - smoothstep(6.5, POM_FIN, dist)) * (1.0 - smoothstep(0.55, 0.95, fp)); // de pres seulement : plus loin il ne se voit pas
    vec2 tp = floor(halfT * 2.0 * vec2(textureSize(gtexture, 0)) + 0.5); // taille de la face en pixels
    if (vt.z > -0.04 || fade <= 0.0 || min(tp.x, tp.y) < 3.5) return u0;
    float ppb = max(exp2(ceil(log2(max(tp.x, tp.y)) - 0.01)), 16.0); // pixels par bloc : une dalle ou un muret n'a qu'un bout du dessin
#ifdef POM_AUTO
    relK = reliefBloc(); moyT = max(luma(textureLod(gtexture, midT, 4.0).rgb), 0.02);
    if (mat == 10103 && abs(tbn[2].y) < 0.5) moyT *= 1.10; // cote du chemin : la terre se creuse autant que celle d'a cote
#endif
    // le dessin glisse peu (peu de profondeur vue), mais la lumiere traite chaque creux comme un vrai trou
    // avance pixel par pixel (grille exacte) : bords droits, jamais d'escalier ni de pixel etire
    // un pixel ne glisse jamais de plus de 0.6 pixel, meme vu de biais : ni etirement ni decalage
    vec2 q = lc * tp, dr = vt.xy / -vt.z * POM_DEPTH * fade * ppb; dr /= sqrt(1.0 + dot(dr, dr) * sq(max(0.75 * relK.x, 0.30) / 0.60));
    voisins(pl, tbn[2], tbn[0], tbn[1], q, tp, ppb);
    if (calque && relB.y < -0.45 && tbn[2].y > 0.5) return u0; // rail, redstone, tapis de feuilles : simple dessin pose au sol
    if (calque) dr = vec2(0.0); // le dessin reste exactement a sa place, seule la lumiere des pixels change
    vec2 st = vec2(dr.x < 0.0 ? -1.0 : 1.0, dr.y < 0.0 ? -1.0 : 1.0), iv = 1.0 / max(abs(dr), vec2(1e-5));
    vec2 c = floor(q), side = (st * (c - q) + st * 0.5 + 0.5) * iv; float t = 0.0, h = 1.0; bool ax = false, mur = false;
    for (int i = 0; i < POM_STEPS; i++) {
        h = heightAt(c, tp); float tn = min(min(side.x, side.y), 1.0);
        if (1.0 - h <= tn) break;
        if (fixe) { // sous des morceaux 3D : le pixel garde sa place et sa couleur, on ne voit que la paroi de son creux
            ax = side.x < side.y; mur = 1.0 - heightAt(c + (ax ? vec2(st.x, 0.0) : vec2(0.0, st.y)), tp) < tn - 0.01; if (mur) t = tn;
            break;
        }
        t = tn; if (side.x < side.y) { side.x += iv.x; c.x += st.x; ax = true; } else { side.y += iv.y; c.y += st.y; ax = false; }
    }
    float z = mur ? t : max(t, 1.0 - h);
    bool flanc = mur || t > 1.0 - h + 1e-4; vec2 p = q + dr * z, f = clamp(p - c, 0.0, 1.0);
    if (fixe) { p = c + f; f = q - c; }
    float net = fade * (1.0 - smoothstep(0.30, 0.80, fp)); // trop loin pour voir un bord de pixel : on l'efface, sinon il scintille
    occ = 1.0 - 0.95 * z;
    if (flanc) { rn = ax ? vec3(-st.x, 0.0, 1.0) : vec3(0.0, -st.y, 1.0); occ *= 0.50; so = 1.0 - 0.30 * FORCE; } // cote d'un pixel : plus sombre que le dessus, sinon il parait etire
    else {
        // bord adouci vers un voisin plus bas, creux assombri contre un voisin plus haut
        vec2 s = vec2(f.x < 0.5 ? -1.0 : 1.0, f.y < 0.5 ? -1.0 : 1.0), e = min(f, 1.0 - f);
        float hx = heightAt(c + vec2(s.x, 0.0), tp) - h, hy = heightAt(c + vec2(0.0, s.y), tp) - h;
        if (hx < -0.02) rn.x = s.x * 0.50 * (1.0 - smoothstep(0.07, 0.20, e.x)); else if (hx > 0.02) occ *= 1.0 - min(hx * 2.2, 0.45) * net * (1.0 - smoothstep(0.0, 0.50, e.x));
        if (hy < -0.02) rn.y = s.y * 0.50 * (1.0 - smoothstep(0.07, 0.20, e.y)); else if (hy > 0.02) occ *= 1.0 - min(hy * 2.2, 0.45) * net * (1.0 - smoothstep(0.0, 0.50, e.y));
    }
    rn.xy *= net; occ = mix(1.0, occ, fade * FORCE);
    if (lt.z > 0.06 && !calque && fade > 0.08 && fp < 0.75) { // un pixel haut fait de l'ombre sur ses voisins
        vec2 ld = lt.xy / lt.z * POM_DEPTH * 2.0 * ppb, ls = vec2(ld.x < 0.0 ? -1.0 : 1.0, ld.y < 0.0 ? -1.0 : 1.0), li = 1.0 / max(abs(ld), vec2(1e-5)), lc2 = c;
        if (flanc && !fixe) { if (ax) lc2.x -= st.x; else lc2.y -= st.y; }
        vec2 l2 = (ls * (lc2 - p) + ls * 0.5 + 0.5) * li; float h0 = 1.0 - z;
        for (int i = 0; i < 4; i++) {
            float tn = min(l2.x, l2.y); if (h0 + tn > 0.999) break;
            if (l2.x < l2.y) { l2.x += li.x; lc2.x += ls.x; } else { l2.y += li.y; lc2.y += ls.y; }
            if (heightAt(lc2, tp) > h0 + tn + 0.02) { so *= 1.0 - 0.85 * fade * FORCE; break; }
        }
    }
    if (herbe && flanc && vert(lireNet(gtexture, wrapTile((c + 0.5) / tp)).rgb)) { if (ax) c.x -= st.x; else c.y -= st.y; } // sous la bande d'herbe : terre a l'ombre, pas le vert cache
    return wrapTile((c + 0.5) / tp);
#else
    return u0;
#endif
}
#ifdef TERRAIN
// lueur recue par ce pixel de la part des pixels brillants voisins : grille du dessin, donc pixels nets
float halo(vec2 u) {
    vec2 T = vec2(textureSize(gtexture, 0)), lo = floor((midT - halfT) * T + 0.5), hi = floor((midT + halfT) * T - 0.5), c = floor(u * T); float k = max(floor(max(hi.x - lo.x, hi.y - lo.y) / 15.0), 1.0), s = 0.0;
    if (brille(mat, texelFetch(gtexture, ivec2(c), 0).rgb) > 0.5) return 0.0;
    for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
        int d = x * x + y * y; if (d == 0 || d > 5) continue;
        vec2 q = c + vec2(float(x), float(y)) * k; if (any(lessThan(q, lo)) || any(greaterThan(q, hi))) continue;
        s += brille(mat, texelFetch(gtexture, ivec2(q), 0).rgb) / float(d);
    }
    return 1.0 - exp(-0.55 * s);
}
#endif
vec3 surfaceNormal(vec2 u, mat3 tbn, vec3 n, float dist, float emit, float doux) {
    vec3 t = vec3(0.0, 0.0, 1.0); bool has = false;
#ifdef PACK_NORMALS
    vec3 nm = lireNetAuto(normals, u).rgb;
    if (abs(nm.x - 0.5) + abs(nm.y - 0.5) > 0.012 && nm.x + nm.y > 0.01) {
        t.xy = (nm.xy * 2.0 - 1.0) * NORMAL_STRENGTH; t.z = sqrt(max(1.0 - dot(t.xy, t.xy), 0.01)); has = true;
    }
#endif
#if defined GEN_NORMALS && PBR_MODE == 1
    if (!has && emit < 0.3 && mat != 10001 && mat != 10002 && mat != 10004 && mat != 10005) {
        vec2 px = 1.0 / vec2(textureSize(gtexture, 0));
        vec2 lo = midT - halfT + px * 0.5, hi = midT + halfT - px * 0.5, ur = u + vec2(px.x, 0.0), ul = u - vec2(px.x, 0.0), ud = u + vec2(0.0, px.y), ub = u - vec2(0.0, px.y);
    #ifdef TERRAIN
        if (min(halfT.x / px.x, halfT.y / px.y) > 7.7) { // au bord du bloc : le dessin continue dans le bloc voisin
            if (joint.x > 0.5 && ur.x > hi.x + px.x * 0.25) ur.x -= 2.0 * halfT.x; if (joint.y > 0.5 && ul.x < lo.x - px.x * 0.25) ul.x += 2.0 * halfT.x;
            if (joint.z > 0.5 && ud.y > hi.y + px.y * 0.25) ud.y -= 2.0 * halfT.y; if (joint.w > 0.5 && ub.y < lo.y - px.y * 0.25) ub.y += 2.0 * halfT.y;
        }
    #endif
        vec4 cr = lireNet(gtexture, clamp(ur, lo, hi)), cl = lireNet(gtexture, clamp(ul, lo, hi)), cd = lireNet(gtexture, clamp(ud, lo, hi)), cb = lireNet(gtexture, clamp(ub, lo, hi));
        if (min(min(cr.a, cl.a), min(cd.a, cb.a)) < 0.1) { vec4 c0 = lireNet(gtexture, clamp(u, lo, hi)); if (cr.a < 0.1) cr = c0; if (cl.a < 0.1) cl = c0; if (cd.a < 0.1) cd = c0; if (cb.a < 0.1) cb = c0; } // un trou n'a pas de couleur
        float r = luma(cr.rgb), l = luma(cl.rgb), d = luma(cd.rgb), b = luma(cb.rgb);
        float ks = 0.9 * NORMAL_STRENGTH * ((mat >= 10010 && mat <= 10015) || mat == 10021 || mat == 10031 ? 0.10 : 1.0) * doux; // metal et pierres polies : reflet net
        t = normalize(vec3((l - r) * ks, (b - d) * ks, 1.0));
    }
#endif
    vec3 r0 = normalize(tbn * t);
    return normalize(mix(r0, n, smoothstep(14.0, 26.0, dist)));
}
vec3 helpers(vec3 c, vec3 wp, vec3 gn, vec2 lm, float dist) {
#ifdef LIGHT_LEVELS
    if (gn.y > 0.9 && dist < 40.0 && (mat < 10001 || mat > 10005)) {
        vec2 f = fract(wp.xz); float lv = floor(lm.x * 15.0 + 0.5);
        float x = min(abs(f.x - f.y), abs(f.x + f.y - 1.0));
        float in0 = step(max(abs(f.x - 0.5), abs(f.y - 0.5)), 0.32);
        vec3 k = lv < 0.5 ? vec3(1.6, 0.08, 0.05) : vec3(1.5, 1.1, 0.10);
        if (lv < 7.5) c = mix(c, k, in0 * step(x, 0.055) * (lv < 0.5 ? 0.85 : 0.35));
    }
#endif
    return c;
}
