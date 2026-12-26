// terrain de Distant Horizons sous OptiFine : le petit mod "MC LUMO - Distant Horizons" donne ses images, le shader les eclaire comme le reste
#ifdef OVERWORLD
uniform float solSec;
#endif
ivec2 pontPx(vec2 u) { return ivec2(u * vec2(textureSize(pontProf, 0))); }
// vrai si le terrain lointain est recouvert d'eau a cet endroit
bool pontEau(vec2 u) {
    if (texelFetch(pontInfos, ivec2(0), 0).w < 0.5) return false;
    ivec2 p = pontPx(u); return abs(texelFetch(pontProf, p, 0).x - texelFetch(pontSolide, p, 0).x) > 1e-7;
}
vec3 pontVague(vec3 pl) {
    vec2 w = (pl + cameraPosition).xz; float t = frameTimeCounter, k = 0.050 * WATER_WAVES * (1.0 - smoothstep(150.0, 900.0, length(pl)));
    return normalize(vec3((vnoise(w * 0.21 + vec2(t * 0.30, -t * 0.22)) - 0.5) * k, 1.0, (vnoise(w * 0.21 + vec2(31.7 - t * 0.26, 11.3 + t * 0.24)) - 0.5) * k));
}
// sens de la face, retrouve avec la distance des pixels voisins ; les blocs sont droits, donc un seul axe
vec3 pontFace(vec2 u, vec3 v) {
    vec2 e = 1.0 / vec2(textureSize(pontProf, 0)); vec3 a, b, c, d; float q;
    bool ga = pontLit(u + vec2(e.x, 0.0), false, a), gb = pontLit(u - vec2(e.x, 0.0), false, b), gc = pontLit(u + vec2(0.0, e.y), false, c), gd = pontLit(u - vec2(0.0, e.y), false, d);
    vec3 x = ga && (!gb || abs(a.z - v.z) < abs(b.z - v.z)) ? a - v : v - b, y = gc && (!gd || abs(c.z - v.z) < abs(d.z - v.z)) ? c - v : v - d;
    vec3 n = mat3(gbufferModelViewInverse) * cross(x, y), m = abs(n);
    n = m.y >= m.x && m.y >= m.z ? vec3(0.0, sign(n.y), 0.0) : (m.x > m.z ? vec3(sign(n.x), 0.0, 0.0) : vec3(0.0, 0.0, sign(n.z)));
    return dot(n, mat3(gbufferModelViewInverse) * v) > 0.0 ? -n : n;
}
vec4 pontTerrain(vec2 u, vec3 v, vec3 sunC, vec3 ambC) {
    vec4 t = texelFetch(pontCouleur, pontPx(u), 0); vec3 pl = viewToPlayer(v); float dist = length(pl);
    // tres loin, une marche tient dans moins d'un pixel : on passe a un eclairage moyen, sinon ca scintille
    float net = 1.0 - smoothstep(280.0, 700.0, dist); vec3 n = net > 0.0 ? pontFace(u, v) : vec3(0.0, 1.0, 0.0);
    bool eau = pontEau(u); if (eau) { n = vec3(0.0, 1.0, 0.0); net = 1.0; }
    // Distant Horizons envoie une couleur deja eclairee par le jeu : on retire cette lumiere et l'ombre de la face
    float ombre = mix(0.90, n.y > 0.5 ? 1.0 : (n.y < -0.5 ? 0.5 : (abs(n.x) > 0.5 ? 0.6 : 0.8)), net);
    vec3 lum = texelFetch(pontLumiere, ivec2(0, 15), 0).rgb, c = t.rgb / max(t.a, 0.05) / max(lum * ombre, vec3(0.06));
    float lampe = sat((max(c.r, max(c.g, c.b)) - 1.15) * 0.6); vec3 alb = toLinear(min(c, vec3(1.0))); // plus clair que possible : une lampe eclaire cet endroit
#ifdef OVERWORLD
    if (!eau) alb *= 1.0 - wetness * (1.0 - solSec) * (n.y > 0.5 ? 0.27 : 0.18);
#endif
#ifdef NETHER
    vec3 am = ambC * (0.80 + 0.20 * n.y);
#elif defined END
    vec3 am = ambC * (0.75 + 0.25 * n.y);
#else
    vec3 am = ambC * mix(0.93, 0.72 + 0.28 * n.y, net);
#endif
    vec3 L = am + minAmbient() + vec3(1.0, 0.58, 0.28) * lampe * 1.2;
#ifdef HAS_SUN
    vec3 l = lightDirW(); L += sunC * mix(max(l.y, 0.0) * 0.80 + 0.10, max(dot(n, l), 0.0), net);
#endif
    if (eau) { // meme fond bleu que l'eau proche ; le reflet est ajoute avec les autres reflets
        vec3 e = mix(alb, vec3(0.02, 0.10, 0.20), 0.55) * (ambC + minAmbient() * 0.5 + sunC * 0.12) * 0.80;
#if REFLECT == 0
  #ifdef FULL_SKY
        vec3 ciel = skyBase(reflect(normalize(pl), pontVague(pl)));
  #else
        vec3 ciel = toLinear(fogColor);
  #endif
        e = mix(e, ciel, 0.06 + 0.70 * pow(1.0 - sat(-pl.y / max(dist, 1.0)), 4.0));
#endif
        return vec4(e, sat(t.a));
    }
#ifdef FULLBRIGHT
    return vec4(alb, sat(t.a));
#endif
    return vec4(alb * L, sat(t.a));
}
