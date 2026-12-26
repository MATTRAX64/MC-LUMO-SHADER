#ifndef PORTAIL_LIB
#define PORTAIL_LIB
// portails de l'End et du Nether : plusieurs couches en profondeur derriere la surface, dessinees en pixels de bloc
// p = point dans le plan (blocs), q = deplacement dans le plan pour un bloc de profondeur, fp = taille d'un pixel d'ecran (blocs)
void plan(vec3 w, vec3 rd, vec3 n, out vec2 p, out vec2 q) {
    vec3 a = abs(n); float k = 1.0 / max(abs(dot(rd, n)), 0.12);
    if (a.y > 0.5) { p = w.xz; q = rd.xz * k; } else if (a.x > 0.5) { p = w.zy; q = rd.zy * k; } else { p = w.xy; q = rd.xy * k; }
}
#ifdef PORTAIL_END
// portail de l'End : la vraie texture d'etoiles du jeu (ou du pack), en couches de plus en plus profondes
// chaque couche est tournee d'un quart de tour : les pixels restent droits et de la taille d'un pixel de bloc
vec3 portailEnd(vec2 p, vec2 q, float fp) {
    vec2 T = vec2(textureSize(gtexture, 0)); float px = 16.0 / max(T.x, 16.0), t = frameTimeCounter, vu = 1.0;
    float voile = vnoise(floor((p + q * 3.0) * 16.0) / 16.0 * 0.55 + vec2(t * 0.03, 7.0)); voile = floor(voile * 6.0 + 0.5) / 6.0;
    vec3 c = mix(vec3(0.0012, 0.0050, 0.0140), vec3(0.0020, 0.0170, 0.0230), voile); // fond bleu nuit et bleu-vert
    for (int i = 0; i < 14; i++) {
        float f = float(i), s = 0.08 + 0.20 * f + 0.060 * f * f; int k = i % 4; vec2 u = p + q * s;
        u = k == 0 ? u : (k == 1 ? vec2(-u.y, u.x) : (k == 2 ? -u : vec2(u.y, -u.x)));
        u += vec2(f * 5.37, f * 3.91 + t * (0.045 + 0.014 * f));
        vec3 pal = k == 0 ? vec3(0.16, 1.00, 0.80) : (k == 1 ? vec3(0.16, 0.50, 1.00) : (k == 2 ? vec3(0.30, 0.95, 0.62) : vec3(0.55, 0.50, 1.00)));
        // de loin, une etoile plus petite qu'un pixel d'ecran double de taille autant de fois qu'il faut : elle reste visible, sans scintiller
        float r = fp * (1.0 + s * 0.4) / px, l = clamp(log2(max(r, 1e-4) / 0.40), 0.0, 5.0), g = floor(l), m = smoothstep(0.0, 1.0, l - g), net = 1.0 - smoothstep(13.0, 30.0, r);
        vec3 e = toLinear(texelFetch(gtexture, ivec2(mod(floor(u / (px * exp2(g))), T)), 0).rgb);
        if (m > 0.0) e = mix(e, toLinear(texelFetch(gtexture, ivec2(mod(floor(u / (px * exp2(g + 1.0))), T)), 0).rgb), m);
        if (l > 0.0) e = max(e, toLinear(texelFetch(gtexture, ivec2(mod(floor(u / (px * exp2(g))) + vec2(61.0, 113.0), T)), 0).rgb) * min(l, 1.0) * (1.0 - m)); // un peu plus d'etoiles de loin
        c += (mix(pal, vec3(1.0), 0.45 * e) * e * 3.8 * net + pal * mix(0.008 * min(l, 1.0), 0.020, 1.0 - net)) * vu; vu *= 0.91;
    }
    return c;
}
#endif
#if defined PORTAIL_NETHER || defined LAVE
// portail du Nether : la vraie texture animee du jeu (ou du pack), repetee en profondeur derriere la surface
vec3 dessin(vec2 P, vec2 mid, vec2 hf) {
    vec2 tp = max(floor(hf * 2.0 * vec2(textureSize(gtexture, 0)) + 0.5), vec2(1.0)), l = (floor(fract(vec2(P.x, -P.y)) * tp) + 0.5) / tp;
    return toLinear(lireNet(gtexture, mid + (l - 0.5) * 2.0 * hf).rgb);
}
#endif
#ifdef PORTAIL_NETHER
vec4 portailNether(vec2 p, vec2 q, vec2 mid, vec2 hf) {
    float moy = max(luma(toLinear(textureLod(gtexture, mid, 3.0).rgb)), 0.01), t = frameTimeCounter;
    vec3 x = dessin(p, mid, hf); float s0 = smoothstep(0.70, 2.10, luma(x) / moy); // les spirales claires de la texture
    vec3 fond = vec3(0.020, 0.0025, 0.070); float vu = 1.0;
    for (int i = 1; i < 5; i++) {
        float f = float(i), s = 0.28 * f + 0.17 * f * f; vec3 y = dessin(p + q * s + vec2(0.5 * f, 0.5 * f * f), mid, hf);
        vu *= 0.56; fond += y * mix(vec3(0.95, 1.0, 1.0), vec3(0.35, 0.60, 1.10), f / 4.0) * (0.22 + 1.75 * smoothstep(0.80, 2.10, luma(y) / moy)) * vu;
    }
    float puls = 0.94 + 0.06 * sin(t * 1.3 + p.y * 1.1);
    vec3 c = mix(fond * 0.85 + x * 0.55, x * 2.5 + vec3(0.10, 0.03, 0.12), s0) * puls;
    return vec4(c, mix(0.985, 0.997, s0)); // a peine transparent : un nuage en plein soleil est 50 fois plus lumineux que le portail
}
#endif
#ifdef LAVE
// lave : la vraie texture animee du jeu (ou du pack) fait la croute, le coeur brulant se voit en dessous, en profondeur
// x = pixel de la texture (lineaire), p et q comme les portails, fp = taille d'un pixel d'ecran (blocs)
vec3 lave(vec3 x, vec2 p, vec2 q, vec2 mid, vec2 hf, float fp) {
    vec3 mx = toLinear(textureLod(gtexture, mid, 3.0).rgb); float moy = max(luma(mx), 0.01), t = frameTimeCounter, net = 1.0 - smoothstep(0.7, 2.2, fp * 16.0);
    vec2 g = floor(p * 16.0) / 16.0, g2 = floor((p + q * 0.35) * 16.0) / 16.0;
    // grandes plaques de croute qui derivent lentement ; bords en pixels
    float loin = 1.0 - smoothstep(0.7, 1.6, fp * 4.0); vec2 gc = mix(p, (floor(p * 4.0) + 0.5) / 4.0, loin); // carres de 4 pixels, alignes sur ceux du jeu
    float pl = vnoise(gc * 0.40 + vec2(t * 0.075, -t * 0.045)) * 0.58 + vnoise(gc * 1.10 - vec2(t * 0.120, t * 0.085) + 7.0) * 0.42;
    float ch = luma(x) / moy; ch = mix(1.0, ch, net); // chaleur de ce pixel dans le dessin du jeu
    float cr = smoothstep(0.50, 0.66, pl); // 1 = croute, 0 = lave a nu
    cr = mix(cr, floor(cr * 3.0 + 0.5) / 3.0, loin); // paliers nets : des carres, pas un degrade
    // coeur : deux couches plus profondes de la meme texture, de plus en plus chaudes
    vec3 y1 = dessin(p + q * 0.30 + vec2(0.5 + t * 0.020, 0.25), mid, hf), y2 = dessin(p + q * 0.75 + vec2(0.25, 0.625 - t * 0.030), mid, hf);
    float c1 = mix(1.0, luma(y1) / moy, net), c2 = mix(1.0, luma(y2) / moy, net), f = smoothstep(0.25, 0.75, vnoise(g2 * 0.55 + vec2(-t * 0.05, t * 0.04) + 31.0));
    x = mix(mx, x, net); y1 = mix(mx, y1, net); y2 = mix(mx, y2, net);
    // lave a nu : le dessin du jeu garde ses couleurs, les points chauds des couches profondes luisent a travers
    vec3 nu = x * mix(vec3(1.02, 0.74, 0.55), vec3(1.42, 1.16, 1.00), f) + (y1 * smoothstep(1.0, 1.7, c1) * 0.55 + y2 * smoothstep(1.0, 1.7, c2) * 0.40) * vec3(1.0, 0.62, 0.45);
    vec3 cro = x * vec3(0.66, 0.42, 0.24) + x * vec3(0.45, 0.36, 0.22) * smoothstep(0.95, 1.60, ch); // croute : le meme dessin, en orange plus fonce
    float bord = smoothstep(0.02, 0.45, cr) * (1.0 - smoothstep(0.45, 0.98, cr));
    return (mix(nu, cro, cr) + mx * vec3(0.75, 0.55, 0.4) * bord * 0.6) * vec3(1.12, 0.84, 0.60);
}
#endif
#endif
