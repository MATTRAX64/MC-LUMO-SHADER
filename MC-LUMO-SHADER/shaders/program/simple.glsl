// petits programmes : lignes, ciel, eclat d'armure, fissures, faisceaux
#include "/lib/common.glsl"
#include "/lib/net.glsl"
#if (defined SKYBASIC || defined SKYTEX) && defined SKY_CLOUDS && defined OVERWORLD
    #define CIEL_NUAGES
#endif
#if defined SKYBASIC && defined OVERWORLD && !defined FULL_SKY && defined MC_RENDER_STAGE_SKY
    #define CIEL_FONDU
#endif
#if defined SKYTEX && defined END
    #define CIEL_END
#endif
#ifdef VSH
out vec2 uv; out vec4 tint;
#ifdef FAISCEAU
out vec3 plPos;
#endif
#ifdef CIEL_NUAGES
#include "/lib/sky.glsl"
flat out vec3 sunC, ambC;
#endif
#if defined CIEL_NUAGES || defined CIEL_FONDU || defined CIEL_END
out vec3 vers;
#endif
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy; tint = gl_Color;
    vec3 v = (gl_ModelViewMatrix * gl_Vertex).xyz; gl_Position = gl_ProjectionMatrix * vec4(v, 1.0);
#ifdef FAISCEAU
    plPos = viewToPlayer(v);
#endif
#ifdef CIEL_NUAGES
    lightColors(sunC, ambC);
#endif
#if defined CIEL_NUAGES || defined CIEL_FONDU || defined CIEL_END
    vers = mat3(gbufferModelViewInverse) * v;
#endif
    // meme calcul que les entites : l'eclat colle a l'armure
#if AA_MODE == 2 && !defined SKY
  #ifdef ECLAT
    if (abs(gl_ProjectionMatrix[2][2]) > 0.5 * abs(gbufferProjection[2][2])) // la main ne tremble pas, son eclat non plus
  #endif
    gl_Position.xy += taaJitter() * gl_Position.w;
#endif
}
#endif
#ifdef FSH
in vec2 uv; in vec4 tint;
#ifdef FAISCEAU
in vec3 plPos;
#endif
#ifdef CIEL_NUAGES
#include "/lib/sky.glsl"
flat in vec3 sunC, ambC;
#endif
#ifdef CIEL_END
#include "/lib/sky.glsl"
#endif
#if defined CIEL_NUAGES || defined CIEL_FONDU
uniform int renderStage;
#endif
#if defined CIEL_NUAGES || defined CIEL_FONDU || defined CIEL_END
in vec3 vers;
#endif
uniform sampler2D gtexture;
#if defined GBUF && (defined LINES || defined FAISCEAU || defined CRACK)
/* DRAWBUFFERS:02 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o2;
#else
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
#endif
void main() {
#if defined SKYBASIC
  #ifdef FULL_SKY
    discard;
  #endif
    o0 = vec4(toLinear(tint.rgb), tint.a);
  #ifdef CIEL_FONDU
    // le jeu fond le ciel dans la couleur de l'horizon ; sans ca, le ciel s'arrete d'un coup au-dessus d'une bande pale
    if (renderStage == MC_RENDER_STAGE_SKY) o0.rgb = mix(o0.rgb, toLinear(fogColor), 1.0 - smoothstep(0.035, 0.20, normalize(vers).y)); // seulement pres de l'horizon : plus haut, le ciel reste bien bleu
  #endif
  #ifdef CIEL_NUAGES
    // preset leger : les nuages plats sont peints directement sur le ciel du jeu
    if (cameraPosition.y <= float(CLOUD_HEIGHT)) {
        vec4 cl = blockClouds(cameraPosition, normalize(vers), 1e5, 0.5, sunC, ambC);
        if (renderStage == MC_RENDER_STAGE_SKY) o0.rgb = mix(o0.rgb, cl.rgb, cl.a); else o0.a *= 1.0 - cl.a; // les etoiles et la lueur du soir restent derriere les nuages
    }
  #endif
#elif defined SKYTEX
    vec4 c = texture(gtexture, uv) * tint;
  #ifdef END
    // le cube du ciel repete sa texture 16 fois : on le remplace par notre ciel ; l'eclair de l'End (une image simple) reste
    vec3 dv = normalize(vers); float serre = length(fwidth(uv)) / max(length(fwidth(dv)), 1e-7);
    if (serre > 3.0) {
    #ifdef FULL_SKY
        discard;
    #else
        o0 = vec4(endSky(dv), 1.0); return;
    #endif
    }
    if (endFlashIntensity > 0.001) discard; // l'eclair est dessine avec notre ciel
    c.rgb = toLinear(c.rgb) * 0.6;
  #else
    c.rgb = toLinear(c.rgb) * (sunPosition.z < 0.0 ? 5.0 : 1.6) * (1.0 - 0.9 * rainStrength);
    #ifdef FULL_SKY
    c.rgb *= smoothstep(0.045, 0.075, max(c.r, max(c.g, c.b)) / (sunPosition.z < 0.0 ? 5.0 : 1.6)); // sans le halo rond de l'image : le ciel dessine un halo carre
    #endif
  #endif
  #ifdef CIEL_NUAGES
    if (cameraPosition.y <= float(CLOUD_HEIGHT)) c *= 1.0 - blockClouds(cameraPosition, normalize(vers), 1e5, 0.5, sunC, ambC).a; // soleil et lune derriere les nuages
  #endif
    o0 = c;
#elif defined LINES
    o0 = vec4(toLinear(tint.rgb), tint.a);
  #ifdef GBUF
    o2 = vec4(0.0, 0.0, 0.0, tint.a);
  #endif
#elif defined CRACK
    o0 = lireNetAuto(gtexture, uv) * tint;
    if (o0.a < 0.1) discard;
  #ifdef GBUF
    o2 = vec4(sqrt(min(o0.rgb * 2.0, vec3(4.0))) * 0.5, 1.0); // la fissure assombrit aussi la lumiere indirecte
  #endif
#elif defined FAISCEAU
    // faisceau du beacon : coeur blanc, bords colores et halo rond autour de l'axe du bloc
    vec4 tx = lireNetAuto(gtexture, uv); if (tx.a * tint.a < 0.004) discard;
    vec3 eye = gbufferModelViewInverse[3].xyz, rd = plPos - eye; float dist = length(plPos), t = frameTimeCounter;
    vec2 fc = fract(cameraPosition.xz), ax = floor(plPos.xz + fc) + 0.5 - fc, h = normalize(rd.xz + 1e-6), o = ax - eye.xz;
    float d = abs(o.x * h.y - o.y * h.x), pres = 1.0 - smoothstep(70.0, 95.0, dist); // au loin le jeu elargit le faisceau : dessin simple
    vec3 tc = toLinear(tint.rgb); float mx = max(tc.r, max(tc.g, tc.b)), mn = min(tc.r, min(tc.g, tc.b)); tc /= max(mx, 0.02);
    tc = mix(tc, vec3(0.22, 0.78, 1.0), smoothstep(0.75, 0.95, mn / max(mx, 0.02))); // sans vitre coloree : bleu du beacon
    // traits d'energie qui montent, en pixels
    float cx = floor(uv.x * 8.0), y = plPos.y + cameraPosition.y, v = 1.4 + 1.8 * hash12(vec2(cx, 3.0)), r = hash12(vec2(cx, floor(y * 4.0 - t * v * 4.0))), trait = smoothstep(0.55, 0.95, r);
    if (tint.a > 0.5) {
        float k = mix(0.45, sq(sat(1.0 - d / 0.17)), pres);
        o0 = vec4(mix(tc * 1.5, vec3(2.6) + tc * 0.8, k) * (0.78 + 0.55 * trait) * max(EMISSIVE_POWER, 0.4), 1.0);
    } else {
        float k = mix(0.30, sq(sat(1.0 - d / 0.27)), pres), puls = 0.92 + 0.08 * sin(t * 2.2 - y * 0.6);
        o0 = vec4(tc * (1.5 + 0.9 * trait) * puls * max(EMISSIVE_POWER, 0.4), sat(k * 0.85 + 0.02));
    }
  #ifdef GBUF
    o2 = vec4(0.0, 0.0, 0.0, o0.a); // les blocs caches derriere n'ajoutent plus leur lumiere par-dessus
  #endif
#elif defined ECLAT
    vec4 c = texture(gtexture, uv) * tint;
    if (c.a < 0.004) discard;
    o0 = vec4(c.rgb * 0.92, c.a); // le jeu ajoute cette couleur au carre : proche de l'eclat d'origine
#else
    vec4 c = lireNetAuto(gtexture, uv) * tint;
    if (c.a < 0.004) discard;
    o0 = vec4(toLinear(c.rgb) * GLOWMUL, c.a);
#endif
}
#endif
