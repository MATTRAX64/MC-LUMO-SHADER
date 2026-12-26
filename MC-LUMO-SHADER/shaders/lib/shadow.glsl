// OptiFine ne lit qu'une declaration par ligne : ne jamais les regrouper, sinon la texture n'est pas remplie
uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;
vec3 distortShadow(vec3 p) { float d = length(p.xy) * 0.9 + 0.1; return vec3(p.xy / d, p.z * 0.2); }
vec3 shadowSpace(vec3 pl) { return (shadowProjection * (shadowModelView * vec4(pl, 1.0))).xyz; }
bool ombreRapide = false; // feuilles et plantes un peu loin : quatre lectures suffisent, leur dessin cache le grain
float shadowHard(vec3 pl) {
    vec3 s = distortShadow(shadowSpace(pl)) * 0.5 + 0.5;
    if (max(abs(s.x - 0.5), abs(s.y - 0.5)) > 0.499) return 1.0;
    return step(s.z - 0.0004, texture(shadowtex1, s.xy).x);
}
vec3 shadowSample(vec3 s) {
    float a = step(s.z, texture(shadowtex0, s.xy).x);
    if (a > 0.5) return vec3(1.0);
    float b = step(s.z, texture(shadowtex1, s.xy).x);
    if (b < 0.5) return vec3(0.0);
#ifndef SHADOW_COLORED
    return vec3(0.55);
#endif
    vec4 c = texture(shadowcolor0, s.xy);
    return c.rgb * c.rgb * (1.0 - c.a * 0.25);
}
// ombres cubiques : tout un pixel de bloc prend la meme ombre, comme sur Bedrock
vec3 cubique(vec3 p, vec3 o, vec3 n) {
#if SHADOW_PIXEL > 0
    vec3 a = abs(n); if (max(a.x, max(a.y, a.z)) < 0.999) return p;
    vec3 w = p + o; return p + ((floor(w * float(SHADOW_PIXEL)) + 0.5) / float(SHADOW_PIXEL) - w) * step(a, vec3(0.5));
#else
    return p;
#endif
}
// pl : position relative au joueur, n : normale geometrique monde
vec3 sunShadow(vec3 pl, vec3 n, float ndl, float dit, float skyLm) {
    float dist = length(pl);
    float fade = sat((dist - shadowDistance * 0.82) / (shadowDistance * 0.16));
    float far0 = smoothstep(0.80, 0.95, skyLm);
#if SHADOW_QUALITY == 0
    return vec3(far0 * 0.74);
#else
    if (fade >= 1.0) return vec3(far0);
  #if SHADOW_PIXEL > 0
    vec3 pc = cubique(pl, fract(cameraPosition), n); if (pc != pl) { pl = pc; dit = 0.5; }
  #endif
    vec3 cs = shadowSpace(pl);
    float df = length(cs.xy) * 0.9 + 0.1;
    float texel = 2.0 * shadowDistance / float(shadowMapResolution) * df;
    cs = shadowSpace(pl + n * texel * (1.2 + 1.8 * (1.0 - ndl)) + n * 0.012);
    float bias = 0.00006 + 0.00022 * df;
    vec3 r = vec3(0.0);
  #if SHADOW_QUALITY == 1
    vec3 s = distortShadow(cs) * 0.5 + 0.5; s.z -= bias;
    r = shadowSample(s);
  #else
    float rad = 0.045 * SHADOW_SOFT;
    #if SHADOW_QUALITY >= 3
    if (!ombreRapide) {
    float blk = 0.0, cnt = 0.0; vec3 sc = distortShadow(cs) * 0.5 + 0.5;
    for (int i = 0; i < 6; i++) {
        float a = (float(i) + dit) * 2.4, q = sqrt((float(i) + 0.5) / 6.0) * 0.6;
        vec3 o = distortShadow(cs + vec3(cos(a), sin(a), 0.0) * q / shadowDistance) * 0.5 + 0.5;
        float z = texture(shadowtex1, o.xy).x;
        if (z < sc.z - bias) { blk += z; cnt += 1.0; }
    }
  #ifdef SANS_IRIS
    // plein soleil ou pleine ombre : la recherche a deja la reponse, le flou du bord ne sert a rien
    if (cnt > 5.5 ? texture(shadowtex1, sc.xy).x < sc.z - bias : cnt < 0.5 && texture(shadowtex0, sc.xy).x >= sc.z - bias) return mix(vec3(cnt > 5.5 ? 0.0 : smoothstep(0.0, 0.12, skyLm + 0.12 * float(isEyeInWater))), vec3(far0), fade);
  #endif
    if (cnt > 0.0) rad = clamp((sc.z - blk / cnt) * 2.0 * 5.0 * 256.0 * 0.016, 0.02, 0.8) * SHADOW_SOFT;
    } else rad = 0.12 * SHADOW_SOFT;
    #endif
    #if SHADOW_PIXEL > 0
    rad *= 0.4;
    #endif
    #if SHADOW_QUALITY == 4
    const int N = 14;
    #elif SHADOW_QUALITY == 3
    const int N = 8;
    #else
    const int N = 5;
    #endif
  #ifdef SANS_IRIS
    int M = ombreRapide ? min(N, 4) : (dist > 36.0 ? (N + 1) / 2 : N);
  #else
    const int M = N;
  #endif
    for (int i = 0; i < M; i++) {
        float a = (float(i) + dit) * 2.3999632, q = sqrt((float(i) + 0.5) / float(M)) * rad;
        vec3 s = distortShadow(cs + vec3(cos(a), sin(a), 0.0) * q / shadowDistance) * 0.5 + 0.5;
        s.z -= bias * (1.0 + rad * 2.0);
        r += shadowSample(s);
    }
    r /= float(M);
  #endif
    r *= smoothstep(0.0, 0.12, skyLm + 0.12 * float(isEyeInWater));
    return mix(r, vec3(far0), fade);
#endif
}
