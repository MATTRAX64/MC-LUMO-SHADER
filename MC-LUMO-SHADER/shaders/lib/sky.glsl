// couleurs de lumiere et ciel ; dir est toujours en espace monde
#ifdef OVERWORLD
uniform float thunderStrength;
#endif
#ifdef END
// eclair rose de l'End (Minecraft 1.21.9 et plus) : force et position ; 0 ailleurs
uniform float endFlashIntensity;
uniform vec3 endFlashPosition;
vec3 eclairDir() { return normalize(mat3(gbufferModelViewInverse) * endFlashPosition + vec3(0.0, 1e-4, 0.0)); }
#endif
vec3 sunDirW() { return normalize(mat3(gbufferModelViewInverse) * sunPosition); }
vec3 lightDirW() { return normalize(mat3(gbufferModelViewInverse) * shadowLightPosition); }
#ifdef OVERWORLD
// soleil et lune carres, comme dans Minecraft : distance au centre mesuree en carre (1 = bord du soleil du jeu)
float carre(vec3 d, vec3 s) {
    float r = sunPathRotation * 0.01745329, k = dot(d, s); if (k < 0.05) return 99.0;
    vec3 a = vec3(0.0, sin(r), cos(r)); vec2 u = abs(vec2(dot(d, a), dot(d, cross(a, s)))) / k; return max(u.x, u.y) * 13.333;
}
#endif
float horrorDim() {
#ifdef HORROR
    return 1.0 / (1.0 + float(HORROR_DARK) * 0.9);
#else
    return 1.0;
#endif
}
void lightColors(out vec3 sunC, out vec3 ambC) {
#ifdef OVERWORLD
    float e = sunDirW().y;
    float noon = smoothstep(0.02, 0.45, e);
    vec3 s = mix(vec3(2.6, 1.05, 0.38), vec3(2.95, 2.68, 2.28), noon) * smoothstep(-0.02, 0.07, e);
    vec3 m = vec3(0.17, 0.25, 0.44) * smoothstep(0.02, -0.07, e) * NIGHT_LIGHT;
    sunC = (s * SUN_POWER + m) * (1.0 - 0.85 * rainStrength) * (1.0 - 0.5 * thunderStrength) * horrorDim();
    vec3 ad = mix(vec3(0.34, 0.32, 0.42), vec3(0.50, 0.66, 0.95), noon) * smoothstep(-0.16, 0.12, e);
    vec3 an = vec3(0.032, 0.045, 0.080) * NIGHT_LIGHT;
    ambC = mix(ad, vec3(luma(ad)) * 0.75, rainStrength * 0.8) * (1.0 - 0.30 * thunderStrength) + an;
    ambC *= horrorDim() * (1.0 + 2.0 * nightVision);
#elif defined END
    sunC = vec3(0.60, 0.46, 0.92) * horrorDim();
    ambC = (vec3(0.150, 0.120, 0.245) + vec3(0.200, 0.075, 0.230) * endFlashIntensity) * horrorDim(); // l'eclair colore toute l'ile
#else
    sunC = vec3(0.0);
    ambC = (toLinear(fogColor) * 0.70 + vec3(0.165, 0.092, 0.066)) * horrorDim();
#endif
}
vec3 minAmbient() {
    float m = float(MIN_LIGHT) * 0.01;
#ifdef HORROR
    m *= 0.12;
#endif
    return vec3(0.92, 0.96, 1.08) * (m + 0.55 * nightVision) * (1.0 - 0.8 * darknessFactor);
}
#ifdef OVERWORLD
// coeur du soleil : un carre net, meme si l'image du jeu n'est pas dessinee ; flou = largeur du bord
vec3 soleil(vec3 d, float flou) {
    vec3 s = sunDirW(); return vec3(1.70, 1.50, 1.12) * smoothstep(1.0 + flou, 1.0 - flou, carre(d, s)) * smoothstep(-0.10, 0.02, s.y) * (1.0 - rainStrength) * horrorDim();
}
#endif
vec3 skyBase(vec3 d) {
#ifdef OVERWORLD
    vec3 s = sunDirW();
    float day = smoothstep(-0.14, 0.16, s.y), low = sat(1.0 - abs(s.y - 0.02) * 4.0);
    float h = sat(d.y), g = pow(1.0 - h, 4.0);
    vec3 zen = mix(vec3(0.0035, 0.0065, 0.018) * (0.5 + NIGHT_LIGHT * 0.5), vec3(0.013, 0.092, 0.74), day);
    vec3 hor = mix(vec3(0.012, 0.019, 0.042) * (0.5 + NIGHT_LIGHT * 0.5), vec3(0.082, 0.300, 1.02), day);
    vec3 c = mix(zen, hor, g);
    float sd = max(dot(d, s), 0.0);
    c = mix(c, vec3(1.5, 0.52, 0.16), low * pow(1.0 - h, 6.0) * (0.25 + 0.75 * sq(sd)));
    float kq = dot(d, s), qa = carre(d, kq < 0.0 ? -s : s) - 0.7; // un seul calcul : soleil d'un cote du ciel, lune de l'autre
    c += vec3(1.0, 0.72, 0.42) * day * (0.035 * pow(sd, 10.0) + (kq > 0.0 ? 0.34 * exp(-0.62 * max(qa, 0.0)) : 0.0)); if (kq < 0.0) c += vec3(0.048, 0.067, 0.120) * (1.0 - day) * exp(-0.80 * max(qa, 0.0)); // halo carre
    c = mix(c, vec3(0.94, 0.98, 1.06) * luma(c) * mix(0.80, 0.70, h), rainStrength * 0.95) * (1.0 - 0.45 * thunderStrength); // pluie : gris ; orage : gris sombre
    return c * mix(0.42, 1.0, sat(d.y * 6.0 + 1.0)) * horrorDim();
#elif defined END
    float h = sq(1.0 - abs(d.y));
    return (vec3(0.022, 0.014, 0.045) + vec3(0.09, 0.045, 0.14) * h) * horrorDim();
#else
    return toLinear(fogColor) * 0.9 * horrorDim() + 0.004;
#endif
}
uniform sampler2D noisetex; // carte des nuages : R = temps normal, G = pluie, B = ordre d'arrivee
// entre beau temps et pluie, tout pousse en continu : une masse s'elargit par ses bords, un nuage isole part d'un point et grossit
uniform float nuageR; // 1 + avancee de la pluie, ralentie ; 0 si le mod ne sait pas la calculer
float avance() { return nuageR > 0.5 ? nuageR - 1.0 : rainStrength; }
float pousse(float o) { return sat((avance() * 1.05 - o) * 12.0 + 0.5); }
float ordre(vec2 q) { return textureLod(noisetex, q / 256.0, 0.0).b; } // en pente douce entre les cases : chaque nuage isole part d'un point
float cloudMask(vec2 cell) {
    vec3 m = texelFetch(noisetex, ivec2(mod(cell, 256.0)), 0).rgb;
    return max(m.x, min(m.y, pousse(m.z))); // 0 = ciel, 1 = nuage, entre les deux = en train d'arriver
}
float cloudPlat(vec2 q) { // nuages plats : pousse en petits carres d'un bloc
    vec2 m = texelFetch(noisetex, ivec2(mod(floor(q), 256.0)), 0).rg;
    return max(m.x, min(m.y, step(0.5, pousse(ordre((floor(q * 12.0) + 0.5) / 12.0)))));
}
#if CLOUD_MODE == 3 && defined OVERWORLD
// nuages en volume : blocs aux bords arrondis, dessus clair, dessous gris-bleu
const float CL_HALF = 2.9, CL_CELL = 12.0;
float cloudPlan(vec2 q) {
    vec2 u = q - 0.5, i = floor(u), f = smoothstep(vec2(0.26), vec2(0.74), u - i);
    vec2 m = textureLod(noisetex, (i + 0.5 + f) / 256.0, 0.0).rg; float r = avance();
    return r < 0.001 ? m.x : (r > 0.999 ? m.y : max(m.x, min(m.y, pousse(ordre(q)))));
}
float cloudBody(vec3 p, float mid) { float v = abs(p.y - mid) / CL_HALF; return cloudPlan(p.xz / CL_CELL) - 0.5 - 0.42 * sq(sq(v)); }
vec4 softClouds(vec3 ro, vec3 d, float dist, float dit, vec3 sunC, vec3 ambC, int steps) {
    float mid = float(CLOUD_HEIGHT) + CL_HALF; if (abs(d.y) < 1e-4) d.y = 1e-4;
    ro.x += frameTimeCounter * 0.9;
    float ta = (mid - CL_HALF - ro.y) / d.y, tb = (mid + CL_HALF - ro.y) / d.y;
    float t0 = max(min(ta, tb), 0.0), t1 = min(min(max(ta, tb), dist), t0 + 300.0);
    if (t1 <= t0 || t0 > 2400.0) return vec4(0.0);
    float ds = (t1 - t0) / float(steps), t = t0; bool hit = false;
    for (int i = 0; i < steps; i++) { t = t0 + (float(i) + dit) * ds; if (cloudBody(ro + d * t, mid) > 0.0) { hit = true; break; } }
    if (!hit) return vec4(0.0);
    float a = max(t - ds, t0), b = t;
    for (int i = 0; i < 4; i++) { float m = 0.5 * (a + b); if (cloudBody(ro + d * m, mid) > 0.0) b = m; else a = m; }
    vec3 p = ro + d * b; float v = (p.y - mid) / CL_HALF, m0 = cloudPlan(p.xz / CL_CELL); const float e = 0.8;
    vec3 n = vec3(m0 - cloudPlan((p.xz + vec2(e, 0.0)) / CL_CELL), 1.68 * v * v * v * e / CL_HALF, m0 - cloudPlan((p.xz + vec2(0.0, e)) / CL_CELL));
    n = normalize(n + vec3(0.0, 1e-4, 0.0));
    vec3 sl = lightDirW(); float up = smoothstep(-0.95, 0.15, n.y) * mix(0.72, 1.0, sat(v * 0.5 + 0.5)), mu = max(dot(d, sl), 0.0);
    vec3 c = ambC * mix(0.66, 1.02, up) + sunC * mix(0.055, 0.30, up) * (0.62 + 0.38 * sat(dot(n, sl) * 0.6 + 0.4)) + sunC * 0.12 * sq(sq(mu)) * (0.4 + 0.6 * up);
    if (d.y < 0.0) { // vus d'en haut : bosses douces, bords plus fonces, moins eblouissants
        vec2 w = p.xz * 0.055; float r0 = vnoise(w) * 0.6 + vnoise(w * 2.7 + 9.0) * 0.4, rl = vnoise(w + sl.xz * 0.35) * 0.6 + vnoise(w * 2.7 + 9.0 + sl.xz * 0.9) * 0.4;
        c *= (0.62 + 0.16 * smoothstep(0.02, 0.42, m0 - 0.5)) * (1.0 + 0.55 * clamp(r0 - rl, -0.35, 0.35)) * (0.90 + 0.16 * r0);
    }
    return vec4(c, exp(-sq(b * 0.00095)) * 0.97 * smoothstep(0.0, 6.0, b));
}
#endif
// nuages en blocs : traverses comme une grille (style Minecraft)
vec4 blockClouds(vec3 ro, vec3 d, float dist, float dit, vec3 sunC, vec3 ambC) {
#if CLOUD_MODE == 3 && defined OVERWORLD
  #if AA_MODE == 2
    return softClouds(ro, d, dist, dit, sunC, ambC, 16);
  #else
    return softClouds(ro, d, dist, 0.5, sunC, ambC, 18);
  #endif
#elif CLOUD_MODE > 0 && defined OVERWORLD
    const float thick = 7.0; const float cell = 12.0;
    float y0 = float(CLOUD_HEIGHT);
    if (abs(d.y) < 0.004) return vec4(0.0);
    float ta = (y0 - ro.y) / d.y, tb = (y0 + thick - ro.y) / d.y;
    float t0 = max(min(ta, tb), 0.0), t1 = min(max(ta, tb), dist);
    if (t1 <= t0 || t0 > 2200.0) return vec4(0.0);
    vec2 drift = vec2(frameTimeCounter * 0.9, 0.0);
    float fade = exp(-sq(t0 * 0.00105));
    vec3 sl = lightDirW();
  #if CLOUD_MODE == 1
    vec3 p = ro + d * (t0 + 0.02);
    float m = cloudPlat((p.xz + drift) / cell);
    float lit = d.y > 0.0 ? 0.36 : 1.0;
    return vec4(sunC * 0.30 * lit + ambC * 0.95, m * fade * 0.86);
  #else
    vec2 q = (ro.xz + d.xz * t0 + drift) / cell, dir = d.xz / cell;
    vec2 c = floor(q), st = sign(dir), inv = 1.0 / max(abs(dir), vec2(1e-5));
    vec2 side = (st * (c - q) + st * 0.5 + 0.5) * inv;
    float t = 0.0; vec3 nrm = vec3(0.0, d.y > 0.0 ? -1.0 : 1.0, 0.0); vec4 som = vec4(0.0);
    for (int i = 0; i < 24; i++) {
        float m = cloudMask(c);
        if (m > 0.02) {
            float y = (ro.y + d.y * (t0 + t) - y0) / thick;
            float lit = 0.22 + 0.78 * sat(dot(nrm, sl) * 0.7 + 0.35) * mix(0.55, 1.0, sat(y));
            float a = fade * 0.90 * m * (1.0 - som.a); som += vec4((sunC * 0.25 * lit + ambC * mix(0.62, 0.95, sat(y))) * a, a);
            if (m > 0.98) break;
        }
        if (side.x < side.y) { t = side.x; side.x += inv.x; c.x += st.x; nrm = vec3(-st.x, 0.0, 0.0); }
        else { t = side.y; side.y += inv.y; c.y += st.y; nrm = vec3(0.0, 0.0, -st.y); }
        if (t0 + t > t1) break;
    }
    return vec4(som.rgb / max(som.a, 1e-4), som.a);
  #endif
#else
    return vec4(0.0);
#endif
}
float stars(vec3 d) {
#if defined STARS && !defined NETHER
    vec3 a = abs(d); vec2 uv = a.y > max(a.x, a.z) ? d.xz / a.y : (a.x > a.z ? d.zy / a.x + 3.0 : d.xy / a.z + 7.0);
    vec2 p = uv * 90.0; vec2 c = floor(p);
    float h = hash12(c + 11.0); vec2 f = abs(fract(p) - 0.5);
    return step(0.984, h) * step(max(f.x, f.y), 0.10 + 0.20 * fract(h * 311.0)) * (0.4 + 0.6 * fract(h * 777.0));
#else
    return 0.0;
#endif
}
#if defined END || defined NETHER
float bruit3(vec3 p) {
    vec3 i = floor(p), f = p - i; f = f * f * (3.0 - 2.0 * f); vec2 a = i.xz + i.y * vec2(37.0, 17.0), b = a + vec2(37.0, 17.0);
    vec4 l = vec4(hash12(a), hash12(a + vec2(1, 0)), hash12(a + vec2(0, 1)), hash12(a + vec2(1, 1))), h = vec4(hash12(b), hash12(b + vec2(1, 0)), hash12(b + vec2(0, 1)), hash12(b + vec2(1, 1)));
    l = mix(l, h, f.y); return mix(mix(l.x, l.y, f.x), mix(l.z, l.w, f.x), f.z);
}
// le ciel est dessine en pixels sur un cube, comme une skybox de Minecraft ; g = case du pixel
vec3 pixelCiel(vec3 d, float n, out vec3 g) {
    vec3 a = abs(d); float m = max(a.x, max(a.y, a.z)); vec3 u = d / m;
    g = floor(u * n * 0.5) + 0.5; vec3 q = g / (n * 0.5); if (a.x == m) { q.x = u.x; g.x = u.x > 0.0 ? n : -n; } else if (a.y == m) { q.y = u.y; g.y = u.y > 0.0 ? n : -n; } else { q.z = u.z; g.z = u.z > 0.0 ? n : -n; }
    return normalize(q);
}
#endif
#ifdef END
// ciel de l'End : grande bande d'etoiles, nebuleuses violettes et bleues par paliers, tres lentes
vec3 endSky(vec3 d0) {
    vec3 g, d = pixelCiel(d0, 176.0, g), d1 = d; float a = frameTimeCounter * 0.003, s = sin(a), k = cos(a); d = vec3(k * d.x - s * d.z, d.y, s * d.x + k * d.z);
    vec3 c = skyBase(d) * 0.55, p = d * vec3(2.3, 3.1, 2.3) + 11.0;
    float n1 = bruit3(p), n2 = bruit3(p * 2.1 + n1 * 1.5), n3 = bruit3(p * 4.9), n = n1 * 0.40 + n2 * 0.34 + n3 * 0.26;
    float bande = exp(-sq(dot(d, normalize(vec3(0.55, 0.62, -0.56))) + 0.16 * (n1 - 0.5)) * 11.0);
    float z = sat(smoothstep(0.42, 0.80, n) * 0.70 + bande * smoothstep(0.30, 0.72, n) * 0.75), w = smoothstep(0.38, 0.66, bruit3(p * 0.8 + 21.0));
    z = floor(z * 9.0 + 0.5) / 9.0; // paliers nets
    c += mix(vec3(0.098, 0.016, 0.150), vec3(0.014, 0.040, 0.160), w) * z * (0.35 + 0.85 * z) + vec3(0.13, 0.07, 0.15) * sq(sq(z)) * bande;
    c *= 1.0 - 0.55 * bande * smoothstep(0.52, 0.70, n2) * (1.0 - z); // poussiere sombre dans la bande
    // etoiles d'un pixel, plus nombreuses dans la bande
    float h = hash12(g.xy + g.z * vec2(71.0, 113.0)), e = step(0.9965 - 0.010 * bande, h), f = fract(h * 7919.0);
    c += e * mix(vec3(0.80, 0.62, 1.0), vec3(0.55, 0.88, 1.0), step(0.6, f)) * (0.18 + 0.95 * f * f * f) * (0.75 + 0.25 * sin(frameTimeCounter * (0.8 + 2.0 * f) + h * 900.0));
    if (endFlashIntensity > 0.001) { // eclair : coeur clair, halo rose par paliers, nebuleuses eclairees autour
        float m = max(dot(d1, eclairDir()), 0.0), r = acos(min(m, 1.0)), halo = exp(-r * 4.2) + 0.60 * exp(-r * 13.0), k = floor((halo * (0.70 + 0.60 * n)) * 36.0 + 0.5) / 36.0;
        c += (vec3(0.62, 0.17, 0.62) * k + vec3(0.75, 0.50, 0.85) * exp(-r * r * 190.0) + vec3(0.050, 0.014, 0.060) * (0.4 + z)) * endFlashIntensity;
    }
    return c * horrorDim();
}
#endif
#ifdef NETHER
// brume du Nether : fumee en pixels, plafond sombre et lueur de lave a l'horizon ; suit la couleur du biome
vec3 netherBrume(vec3 d, float n) {
    vec3 fc = toLinear(fogColor); float chaud = sat((fc.r - max(fc.g, fc.b)) * 60.0), bas = exp(-sq(max(d.y + 0.06, 0.0) * 2.8)), haut = smoothstep(0.0, 0.9, d.y);
    fc = mix(mix(fc, vec3(luma(fc)), 0.20) * vec3(1.02, 0.94, 0.98), fc, chaud) * mix(0.34, 1.0, max(chaud, 1.0 - smoothstep(0.02, 0.12, luma(fc)))); // brume claire (deltas de basalte) : moins laiteuse
    vec3 c = (fc * 1.9 + 0.003) * mix(1.0, 0.42, haut) + mix(fc * 0.5 + vec3(0.070, 0.017, 0.004), vec3(0.170, 0.026, 0.005), chaud) * bas; // couleur du biome, rougeoyante a l'horizon
    return c * (0.84 + 0.32 * n) * horrorDim();
}
vec3 netherBrume(vec3 d) { float t = frameTimeCounter; return netherBrume(d, smoothstep(0.15, 0.85, bruit3(d * vec3(2.2, 3.4, 2.2) + vec3(t * 0.018, -t * 0.040, 5.0)))); }
// quantite de brume : claire autour de toi, puis reguliere, plus epaisse au ras de la mer de lave
float netherVoile(vec3 pl) {
    float d = length(pl), y = pl.y * 0.6 + cameraPosition.y - 31.0, k = 1.0 + 0.7 * exp(-max(y, 0.0) / 12.0);
    float fa = portee(); // le terrain lointain se voit dans la brume au lieu d'etre coupe
    return max(1.0 - exp(-pow(max(d - 8.0, 0.0) * 0.0085 * k * FOG_POWER, 1.3)), pow(sat(length(pl.xz) / fa), 5.0));
}
// la lave et les lampes percent mieux la brume que la pierre
vec3 brumeNether(vec3 col, vec3 pl, vec3 br) { return mix(col, br, netherVoile(pl) * (1.0 - 0.42 * smoothstep(0.25, 0.90, luma(col)) * (1.0 - smoothstep(0.55, 1.0, length(pl.xz) / max(far * 1.6, 1.0))))); }
// fond du ciel : deux rangees de reliefs et de stalactites, chutes de lave et braises
vec3 netherSky(vec3 d0) {
    vec3 g, d = pixelCiel(d0, 150.0, g), c = netherBrume(d); vec2 e = normalize(d.xz + 1e-5); float t = frameTimeCounter, y = d.y / max(length(d.xz), 1e-3);
    float chaud = sat((fogColor.r - max(fogColor.g, fogColor.b)) * 12.0);
#ifdef FULL_SKY
    const int RANGS = 2;
#else
    const int RANGS = 1; // presets legers : une seule rangee
#endif
    for (int i = 0; i < RANGS; i++) {
        float f = float(i), R = 3.2 + 2.6 * f, a = vnoise(e * R + 17.0 * f + 40.0) * 0.55 + vnoise(e * R * 2.9 + 71.0 + f) * 0.30 + vnoise(e * R * 8.0 + 13.0) * 0.15;
        float b = vnoise(e * R * 1.7 + 90.0 + f * 9.0) * 0.45 + sq(vnoise(e * R * 6.5 + 25.0 + f)) * 0.55, sol = -0.16 - 0.10 * f + 0.62 * sq(a) * (1.0 - 0.25 * f), pla = 0.92 + 0.30 * f - 0.85 * b;
        // quelques chutes de lave lointaines, noyees dans la brume vers le haut
        float az = (atan(e.y, e.x) * 0.1591549 + 0.5) * (38.0 + 12.0 * f), k = floor(az), h = hash12(vec2(k, 5.0 + f)), l = abs(fract(az) - 0.5) * 2.0;
        if (h > 0.89 && l < 0.08 + 0.16 * fract(h * 71.0) && y > sol && y < pla) {
            float q = floor(vnoise(vec2(k * 7.0 + floor(l * 5.0), y * 16.0 + t * 1.6)) * 4.0 + 0.5) / 4.0;
            c = mix(c, vec3(0.95, 0.25, 0.028) * (0.40 + 0.75 * q), (0.30 + 0.20 * f) * smoothstep(0.66, 0.12, y));
        }
        float r = max(step(y, sol), step(pla, y)); c *= mix(1.0, 0.70 - 0.08 * f, r);
        if (y < sol && y > sol - 0.030) c *= 1.18; // arete eclairee
    }
    // braises qui montent, de la couleur du biome
    float az = floor(atan(e.y, e.x) * 72.0), h2 = hash12(vec2(az, floor(y * 72.0 - t * (1.0 + hash12(vec2(az, 3.0))))));
    c += step(0.9965, h2) * mix(toLinear(fogColor) * 6.0 + 0.05, vec3(0.80, 0.21, 0.03), chaud) * (0.5 + 0.5 * sin(t * 5.0 + h2 * 5000.0)) * smoothstep(0.65, 0.05, abs(y - 0.1));
    return c;
}
#endif

