// reflets : ecran (SSR) -> raytracing voxel -> ciel
// depthtex0 : la surface de l'eau compte, sinon un rayon rasant croit toucher le fond marin
float sceneZ(vec2 uv) { return texture(depthtex0, uv).x; }
vec3 ssV = vec3(0.0); vec2 ssU = vec2(0.0); // point touche a l'ecran
vec4 traceScreen(vec3 v, vec3 r, float dit) {
    float len = 0.10 + 0.035 * -v.z; vec3 p = v + r * len * (0.3 + dit); vec3 last = v;
    for (int i = 0; i < REFLECT_STEPS; i++) {
        if (p.z > -near) break;
        vec3 s = projDiv(gbufferProjection, p) * 0.5 + 0.5;
        if (any(greaterThan(abs(s.xy - 0.5), vec2(0.5)))) break;
        float z = linDepth(sceneZ(s.xy)); float dz = -p.z - z;
        if (dz > 0.0 && dz < len * 2.2 + 0.12 && z < far * 1.5) {
            vec3 a = last, b = p;
            for (int k = 0; k < 5; k++) { vec3 m = (a + b) * 0.5; vec3 q = projDiv(gbufferProjection, m) * 0.5 + 0.5; if (-m.z > linDepth(sceneZ(q.xy))) b = m; else a = m; }
            vec3 q = projDiv(gbufferProjection, b) * 0.5 + 0.5;
            float zz = sceneZ(q.xy);
            if (zz < 0.56 || abs(-b.z - linDepth(zz)) > 0.35 + len * 0.6) return vec4(0.0);
            ssV = b; ssU = q.xy;
            vec2 e = sat2((0.5 - abs(q.xy - 0.5)) * 14.0);
            return vec4(texture(colortex0, q.xy).rgb, e.x * e.y);
        }
        last = p; len *= 1.22; p += r * len;
    }
    return vec4(0.0);
}
// surface de l'eau vue dans un reflet : l = longueur d'eau traversee ; T attenue ce qui est derriere, A s'ajoute
void eauReflet(vec3 dr, vec3 n, vec3 wp, float l, vec3 tw, float sk, vec3 sunC, vec3 ambC, inout vec3 T, inout vec3 A) {
    vec2 g = vec2(vnoise(wp.xz * 1.1 + frameTimeCounter * 0.7), vnoise(wp.xz * 1.1 + 17.0 - frameTimeCounter * 0.6)) - 0.5;
    vec3 m = normalize(n + vec3(g.x, 0.0, g.y) * 0.14 * WATER_WAVES), rr = reflect(dr, m); rr.y = abs(rr.y);
    float k = exp(-l * 0.13 / WATER_CLARITY), F = 0.05 + 0.95 * pow(1.0 - sat(abs(dot(dr, m))), 4.2);
    vec3 sc = mix(tw, vec3(0.02, 0.10, 0.20), 0.55) * (ambC * sk + sunC * 0.12 * sk + minAmbient() * 0.5) * 0.75;
    T *= exp(-vec3(0.34, 0.085, 0.055) * l / WATER_CLARITY) * k * (1.0 - F); A = A * (1.0 - F) + sc * (1.0 - k) * (1.0 - F) + skyBase(rr) * smoothstep(0.35, 0.95, sk) * F;
}
#ifdef VOXEL
vec3 teinteEau(uint b) { return toLinear(vec3(float(b & 255u), float((b >> 8u) & 255u), float((b >> 16u) & 255u)) / 255.0 * 0.8); }
// eau et glace que le rayon traverse avant le point touche (o + dr * tf)
void devant(Hit h, vec3 o, vec3 dr, float tf, vec3 sunC, vec3 ambC, out vec3 T, out vec3 A) {
    T = h.tint; A = vec3(0.0); vec3 base = fract(cameraPosition) + VDIM * 0.5;
    if (h.we >= 0.0 && h.we < tf) {
        float l = tf - h.we; if (h.wi > 0) l = min(l, 1.5); // cascade : une seule epaisseur de bloc
        vec3 wp = o + dr * h.we, wn = h.wi == 0 ? vec3(0.0, 1.0, 0.0) : axe(h.wi, dr); ivec3 wc = clamp(ivec3(floor(wp - wn * 0.05)), ivec3(0), ivec3(VDIM) - 1);
        eauReflet(dr, wn, wp - base + cameraPosition, l, teinteEau(texelFetch(voxBS, wc, 0).r), float((texelFetch(voxAS, wc, 0).r >> 22u) & 15u) / 15.0, sunC, ambC, T, A);
    }
    if (h.ve.a > 0.0 && h.vt < tf) {
        vec3 vn = axe(h.vi, dr), gp = o + dr * h.vt + vn * 0.3; float sk = float((texelFetch(voxAS, clamp(ivec3(gp), ivec3(0), ivec3(VDIM) - 1), 0).r >> 22u) & 15u) / 15.0;
        vec3 c = h.ve.rgb * (ambC * sk + sunC * 0.45 * sk * max(dot(vn, lightDirW()), 0.0) + floodCurve(floodRaw(gp)) + minAmbient()) * 0.8; // eclairage simple : pas de deuxieme rayon pour une vitre
        float F = 0.10 + 0.60 * pow(1.0 - sat(abs(dot(dr, vn))), 5.0); vec3 rr = reflect(dr, vn); rr.y = abs(rr.y);
        T *= (1.0 - h.ve.a) * (1.0 - F); A = mix(A * (1.0 - h.ve.a) + c * h.ve.a, skyBase(rr) * smoothstep(0.35, 0.95, sk), F);
    }
}
#endif
bool sansMoi = false; float vuJoueur = 0.0; // 1 si le rayon a touche le joueur
float nuageK = 1.0; // force des nuages dans ce reflet : entiers sur l'eau et le metal, a peine visibles sur l'obsidienne, la pierre polie et la glace
vec3 reflectColor(vec3 v, vec3 pl, vec3 n, float sm, float skyLm, float dit, vec2 rnd, vec3 sunC, vec3 ambC) {
    vec3 vd = normalize(pl - gbufferModelViewInverse[3].xyz), m = n;
#ifdef REFLECT_ROUGH
    float ro = sq(1.0 - sm);
    m = normalize(mix(n, cosineDir(n, vec2(rnd.x, rnd.y * 0.8)), min(ro * (sm > 0.80 ? 0.35 : 0.9), 0.5)));
#endif
    vec3 rw = reflect(vd, m); if (dot(rw, n) < 0.02) rw = normalize(rw + n * (0.04 - dot(rw, n)));
#ifdef END
    vec3 col = endSky(rw);
#elif defined NETHER
    vec3 col = netherBrume(rw);
#else
    vec3 col = skyBase(rw);
  #ifdef OVERWORLD
    if (sm > 0.75) col = max(col, soleil(rw, 0.10 + 1.5 * (1.0 - sm)));
  #endif
#endif
    float mur = 0.0;
#if defined OVERWORLD && REFLECT < 3 && !defined PASS_WATER
    mur = 1.0 - smoothstep(0.35, 0.75, n.y); // 1 : face verticale ou plafond, 0 : dessus du bloc
#endif
#if CLOUD_MODE > 0 && defined OVERWORLD
    if (rw.y > 0.02 + 0.30 * mur && !sansMoi) { // objet en main : le ciel seul, sinon on n'y voit que des nuages
  #if CLOUD_MODE == 3
        vec4 cl = softClouds(pl + cameraPosition, rw, 1e5, dit, sunC, ambC, 8);
  #else
        vec4 cl = blockClouds(pl + cameraPosition, rw, 1e5, dit, sunC, ambC);
  #endif
        col = mix(col, cl.rgb, cl.a * (1.0 - 0.85 * rainStrength) * (1.0 - 0.75 * mur) * nuageK); } // sous la pluie : ciel gris uni, pas de taches
#endif
#ifdef OVERWORLD
    if (mur > 0.0) col = mix(col, (ambC * 0.30 + sunC * 0.055) * vec3(0.44, 0.50, 0.36), mur * (1.0 - smoothstep(0.02, 0.50, rw.y)) * 0.88); // le paysage autour, sans detail
    col *= smoothstep(0.35, 0.95, skyLm);
#endif
    if (sansMoi) {
        vec3 am = ambC * skyLm * skyLm * 0.55 + minAmbient();
  #ifdef VOXEL
        vec3 vh = toVoxel(pl); if (inVoxel(vh)) am += floodCurve(floodRaw(vh)) * BLOCKLIGHT_POWER * 0.5;
  #endif
        col = mix(mix(col, vec3(luma(col)), 0.35), am, smoothstep(0.75, -0.15, rw.y)) + am * 0.15; // du ciel en haut vers le sol en bas
    }
    bool chain = false; float tGrille = -1.0;
#ifdef RTREF
    vec3 vp = toVoxel(pl) + n * 0.03, base = fract(cameraPosition) + VDIM * 0.5;
    if (inVoxel(vp)) {
        vec3 dn = n; openCell(vp, dn);
        // un metal qui voit un autre metal renvoie le rayon : chaque rebond est plus sombre, on arrete quand il ne se voit plus
        vec3 th = vec3(1.0), acc = vec3(0.0), o = vp, dr = rw; float way = 0.0, eyeS = sq(float(eyeBrightnessSmooth.y) / 240.0);
        for (int b = 0; b < REFLECT_BOUNCES; b++) {
            Hit h = traceVoxel(o, dr, float(REFLECT_DIST), REFLECT_DIST * 2, true);
            if (b == 0) tGrille = h.ok ? h.t : 1e4;
  #ifdef PLAYER
            float tp = h.ok ? h.t : float(REFLECT_DIST); vec3 pa, pn, pT, pA;
            // yeux au ras de l'eau : ta propre tete est collee a la camera, on ne la montre pas
            bool ras = b == 0 && abs(n.y) > 0.5 && abs(pl.y - gbufferModelViewInverse[3].y) < 0.75 + 0.35 * dit;
            if (!ras && !sansMoi && playerHit(o - base + (b == 0 ? n * 0.02 : vec3(0.0)), dr, tp, pa, pn)) {
                if (b == 0) vuJoueur = 1.0;
                vec3 pp = o - base + dr * tp, irr = floodCurve(floodRaw(toVoxel(pp) + pn * 0.3)) * BLOCKLIGHT_POWER + ambC * eyeS * (0.75 + 0.25 * pn.y) + minAmbient();
    #ifdef HAS_SUN
                float nl = max(dot(pn, lightDirW()), 0.0); if (nl > 0.0) irr += sunC * 0.62 * nl * shadowHard(pp + pn * 0.12) * step(0.05, eyeS);
    #endif
                devant(h, o, dr, tp, sunC, ambC, pT, pA); return min(acc + th * (pT * pa * irr + pA), vec3(12.0));
            }
  #endif
            vec3 fT, fA; devant(h, o, dr, h.ok ? h.t : 1e3, sunC, ambC, fT, fA); if (b == 0 && (h.we >= 0.0 || h.ve.a > 0.0)) chain = true; // l'ecran n'a pas encore l'eau ni la glace
            if (!h.ok) {
                vec3 sk = col;
                if (b > 0) { sk = skyBase(dr); sk *= smoothstep(0.35, 0.95, skyLm); }
                // sous l'horizon il y a du terrain hors de la grille, pas du ciel
                sk = mix(sk, ambC * 0.16 * skyLm, smoothstep(0.02, -0.05, dr.y));
                if (skyLm < 0.3) sk *= skyLm;
                acc += th * (fT * sk + fA); break;
            }
            way += h.t; vec3 c = applyFog(shadeHit(h, sunC, ambC, false), dr * way, 1.0);
            bool mt = (h.b & 0x10000000u) != 0u && ((h.a >> 26u) & 15u) == 0u;
            if (!mt || b == REFLECT_BOUNCES - 1) { acc += th * (fT * c + fA); break; }
            chain = true; acc += th * (fT * c * 0.20 + fA);
            vec3 f0 = mix(h.alb, vec3(luma(h.alb)), 0.1); th *= fT * min((f0 + (1.0 - f0) * pow(sat(1.0 - max(dot(h.n, -dr), 0.0)), 5.0)) * REFLECT_POWER, vec3(0.92));
            if (max(th.r, max(th.g, th.b)) < 0.03) break;
            o = h.pos + h.n * 0.02; dr = reflect(dr, h.n);
        }
        col = acc;
    }
#endif
#if REFLECT >= 2
    if (!chain) {
        vec4 s = traceScreen(v, mat3(gbufferModelView) * rw, dit);
  #if defined RTREF && !defined PASS_WATER
        // pres de toi, la grille connait la forme de tous les blocs : l'ecran ne la corrige que s'il voit la meme surface (sinon grain blanc au bord des reflets) ou une creature
        if (s.a > 0.0 && tGrille >= 0.0) {
            vec3 sq0 = viewToPlayer(ssV); float ts = length(sq0 - pl); ivec3 z = ivec3(floor(toVoxel(sq0))) - M0;
            if (int(texelFetch(colortex2, ivec2(ssU * vec2(viewWidth, viewHeight)), 0).a * 255.0 + 0.5) == 60) { if (ts > tGrille + 0.5) s.a = 0.0; }
            else if (z.x >= 0 && z.y >= 0 && z.z >= 0 && z.x < 64 && z.y < 32 && z.z < 64 && abs(ts - tGrille) > 0.30 + 0.02 * ts) s.a = 0.0;
        }
  #endif
        if (s.a > 0.0) { // l'image lue n'a pas encore sa surface d'eau : on l'ajoute
            vec3 sp = viewToPlayer(ssV), T = vec3(1.0), A = vec3(0.0);
  #ifdef PASS_WATER
            vec4 e2 = texture(colortex2, ssU);
            if (flagOf(e2.a) == 2 && isEyeInWater != 1) { float z1 = linDepth(texture(depthtex1, ssU).x); eauReflet(rw, vec3(0.0, 1.0, 0.0), sp + cameraPosition, clamp(z1 - linDepth(sceneZ(ssU)), 0.0, 40.0), e2.rgb * e2.rgb, skyLm, sunC, ambC, T, A); }
  #elif defined VOXEL
            vec3 q = toVoxel(sp);
            if (inVoxel(q) && isEyeInWater != 1) for (int i = 0; i < 12; i++) {
                ivec3 c = ivec3(floor(q)) + ivec3(0, i, 0); if (c.y >= VY) break;
                uint a = texelFetch(voxAS, c, 0).r; if ((a & 0x40000000u) != 0u && i > 0) break;
                uint b = (a & 0xFFFFFu) != 0u ? texelFetch(voxBS, c, 0).r : 0u;
                if (((b >> 24u) & 15u) == 9u) { float dh = float(c.y) + 0.89 - q.y; if (dh > 0.03) eauReflet(rw, vec3(0.0, 1.0, 0.0), sp + cameraPosition, dh / max(-rw.y, 0.15), teinteEau(b), float((a >> 22u) & 15u) / 15.0, sunC, ambC, T, A); break; }
            }
  #endif
            col = mix(col, s.rgb * T + A, s.a);
        }
    }
#endif
    return min(col, vec3(12.0));
}
vec3 fresnel(vec3 f0, float c) { return f0 + (1.0 - f0) * pow(sat(1.0 - c), 5.0); }
float ggx(vec3 n, vec3 v, vec3 l, float sm);
// tache du soleil : ronde sur les matieres mates, carree comme le soleil sur les surfaces polies
float eclat(vec3 n, vec3 v, vec3 l, float sm, float flou) {
    float g = ggx(n, v, l, sm);
  #ifdef OVERWORLD
    g = mix(g, 9.0 * smoothstep(1.0 + flou, max(1.0 - flou, 0.0), carre(reflect(v, n), l)), smoothstep(0.78, 0.88, sm));
  #endif
    return g;
}
float ggx(vec3 n, vec3 v, vec3 l, float sm) {
    float a = max(sq(1.0 - sm), 0.012); vec3 h = normalize(l - v); float nh = sat(dot(n, h)); float a2 = a * a;
    return a2 / (PI * sq(nh * nh * (a2 - 1.0) + 1.0)) * sat(dot(n, l)) * 0.25;
}
