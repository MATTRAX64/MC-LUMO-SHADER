#include "/lib/common.glsl"
#include "/lib/net.glsl"
#include "/lib/sky.glsl"
// houle : trois directions sans rapport entre elles, tordues par un bruit lent, avec des zones calmes et agitees
vec2 warp(vec2 p) { float t = frameTimeCounter; return p + 5.0 * vec2(vnoise(p * 0.09 + vec2(t * 0.05, -t * 0.03)), vnoise(p * 0.09 + vec2(41.7 - t * 0.04, 17.3 + t * 0.05))) - 2.5; }
float gust(vec2 p) { return 0.45 + 0.75 * vnoise(p * 0.045 + frameTimeCounter * 0.03); }
const vec2 H1 = vec2(1.058, 0.449), H2 = vec2(-0.270, 0.827), H3 = vec2(1.043, -1.255);
vec3 houle(vec2 q) { float t = frameTimeCounter; return vec3(dot(q, H1) + t * 1.6, dot(q, H2) + t * 1.27, dot(q, H3) + t * 2.1); }
const float HAUT = 0.0625 * WATER_WAVES * 0.46;
float swell(vec2 p) { vec3 a = houle(warp(p)); return HAUT * gust(p) * (sin(a.x) + 0.8 * sin(a.y) + 0.6 * sin(a.z)); }
float loin(float d) { return 1.0 - smoothstep(32.0, 80.0, d); } // au loin les sommets sont trop espaces : elle ferait des rangees
#ifdef VSH
out vec2 uv; out vec2 lm; out vec4 tint; out vec3 plPos; out vec3 nrm;
flat out vec3 sunC, ambC; flat out int mat;
#ifndef DHWATER
in vec4 mc_Entity;
in vec2 mc_midTexCoord;
flat out vec2 midT, halfT;
#endif
void main() {
#ifdef DHWATER
    uv = vec2(0.0); mat = dhMaterialId == DH_BLOCK_WATER ? 10030 : 0;
    lm = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy * 1.0666667 - 0.0333333, 0.0, 1.0);
#else
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy; mat = int(mc_Entity.x + 0.5); midT = mc_midTexCoord; halfT = abs(uv - mc_midTexCoord);
    lm = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy * 1.0666667 - 0.0333333, 0.0, 1.0);
#endif
    tint = gl_Color;
    nrm = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    vec3 v = (gl_ModelViewMatrix * gl_Vertex).xyz; plPos = viewToPlayer(v);
#ifndef DHWATER
    // houle : la surface monte et descend vraiment d'un pixel de bloc (les bords suivent, le fond ne bouge pas)
    vec3 w = plPos + cameraPosition;
    if (mat == 10030 && fract(w.y + 0.01) > 0.08) {
        float k = max(smoothstep(1.0, 4.0, length(plPos.xz)), smoothstep(0.12, 0.35, abs(plPos.y - gbufferModelViewInverse[3].y))); // calme contre l'oeil
        plPos.y += clamp(swell(w.xz) * k * loin(length(plPos.xz)), -0.16, 0.095); v = playerToView(plPos);
    }
#endif
    gl_Position = gl_ProjectionMatrix * vec4(v, 1.0);
#ifndef DHWATER
    if (mat == 10032) gl_Position.z += priorite(length(plPos)) * gl_Position.w;
#endif
#if AA_MODE == 2
    gl_Position.xy += taaJitter() * gl_Position.w;
#endif
    lightColors(sunC, ambC);
}
#endif
#ifdef FSH
in vec2 uv; in vec2 lm; in vec4 tint; in vec3 plPos; in vec3 nrm;
flat in vec3 sunC, ambC; flat in int mat;
#ifndef DHWATER
flat in vec2 midT, halfT;
uniform sampler2D gtexture;
#define PORTAIL_NETHER
#else
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
#endif
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/portail.glsl"
#ifdef EAU_DERRIERE
/* DRAWBUFFERS:0128 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1; layout(location = 2) out vec4 o2; layout(location = 3) out vec4 o3;
#elif defined GBUF
/* DRAWBUFFERS:012 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1; layout(location = 2) out vec4 o2;
#else
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
#endif
// chaque couche est tournee et s'efface quand elle devient plus fine qu'un pixel : ni motif qui se repete, ni grain au loin
float waveH(vec2 p, float fp) {
    float t = frameTimeCounter; const mat2 R = mat2(0.788, 0.616, -0.616, 0.788);
    vec4 k = 1.0 - smoothstep(vec4(0.25), vec4(0.70), fp * vec4(0.23, 0.55, 1.25, 2.9));
    float h = vnoise(p * 0.23 + vec2(-t * 0.16, t * 0.21)) * 0.80 * k.x; p = R * p;
    if (k.y > 0.0) h += vnoise(p * 0.55 + vec2(t * 0.45, t * 0.22)) * 0.50 * k.y; p = R * p;
    if (k.z > 0.0) h += vnoise(p * 1.25 - vec2(t * 0.55, t * 0.35)) * 0.26 * k.z; p = R * p;
    if (k.w > 0.0) h += vnoise(p * 2.9 + vec2(-t * 0.8, t * 0.7)) * 0.10 * k.w;
    return h;
}
void main() {
    vec3 n = normalize(nrm); float dist = length(plPos);
#ifdef DHWATER
    // l'eau et la glace lointaines ont leur propre profondeur : elles doivent aussi s'arreter derriere le joueur et les autres entites transparentes (depthtex0), pas seulement derriere les blocs pleins
    ivec2 ipx = ivec2(gl_FragCoord.xy); if (min(texelFetch(depthtex0, ipx, 0).x, texelFetch(depthtex1, ipx, 0).x) < 1.0 || dist < far - 16.0) discard;
#endif
    vec4 tex = vec4(1.0);
#ifndef DHWATER
    tex = lireNetAuto(gtexture, uv);
#endif
    vec4 tc = tint;
#ifdef DHWATER
    if (mat == 10030) tc.rgb = min(tc.rgb * 1.44, vec3(1.0)); // Distant Horizons envoie la couleur deja multipliee par la texture (69 %) : meme bleu que l'eau proche
#endif
    vec4 c = tex * tc;
    if (dot(n, plPos - gbufferModelViewInverse[3].xyz) > 0.0) n = -n; // le jeu dessine la surface dans les deux sens : toujours celui qui regarde l'oeil
    vec3 dir = vec3(0.0), amb;
#ifdef HAS_SUN
    dir = sunC * 0.62 * sunShadow(plPos, n, 0.7, dither(gl_FragCoord.xy), lm.y);
#endif
    amb = ambientLight(plPos, n, lm, ambC) + handLight(plPos, n) + flashlight(plPos, vec3(0.0));
    float sm = 0.0, f0 = 0.04, flagV = F_GLASS;
    if (mat == 10030) {
        vec2 wp = (plPos + cameraPosition).xz; if (abs(n.y) < 0.5) wp = vec2(dot(plPos + cameraPosition, vec3(n.z, 0.0, n.x)), (plPos + cameraPosition).y + frameTimeCounter * 2.0);
        float fp = max(length(dFdx(wp)), length(dFdy(wp))), gu = gust(wp); vec2 wq = abs(n.y) > 0.5 ? warp(wp) : wp;
        float e = 0.12, h0 = waveH(wq, fp), hx = waveH(wq + vec2(e, 0.0), fp), hz = waveH(wq + vec2(0.0, e), fp);
        vec2 g = vec2(h0 - hx, h0 - hz) / e * 0.17 * gu * WATER_WAVES / (1.0 + dist * 0.018) 
  #if REFLECT > 0
            * mix(0.30, 1.0, smoothstep(0.3, 5.0, dist)); // calme contre l'oeil, sinon le fond se deforme
  #else
            ;
  #endif
        if (abs(n.y) > 0.5) { vec3 ca = cos(houle(wq)); g -= HAUT * gu * loin(length(plPos.xz)) * (H1 * ca.x + H2 * 0.8 * ca.y + H3 * 0.6 * ca.z); }
        if (abs(n.y) > 0.5) n = normalize(vec3(g.x, sign(n.y), g.y)); else n = normalize(n + vec3(g.x, 0.0, g.y) * 0.5);
        sm = 0.95; f0 = 0.02; flagV = F_WATER;
        vec3 wc = toLinear(tc.rgb) * 0.45 + vec3(0.0, 0.015, 0.03);
  #if REFLECT > 0
        c = vec4(wc * (dir * 0.4 + amb), 0.10);
  #else
        vec3 v = normalize(plPos); float fr = 0.04 + 0.7 * pow(1.0 - sat(abs(dot(v, n))), 4.0);
        c = vec4(mix(wc * (dir * 0.5 + amb) * 1.3, skyBase(reflect(v, n)) * sq(lm.y), fr), 0.62 + 0.3 * fr);
  #endif
    } else {
        if (c.a < 0.004) discard;
        vec3 al = toLinear(c.rgb);
        sm = mat == 10031 ? 0.86 : (mat == 10033 ? 0.55 : 0.93); f0 = 0.045;
        c.rgb = al * (dir + amb) * (mat == 10032 ? 0.42 : 0.85);
    #ifndef DHWATER
        if (mat == 10032 && c.a > 0.5 && c.a < 0.99) { vec2 ht = halfT * vec2(textureSize(gtexture, 0)); if (min(ht.x, ht.y) < 1.0) c.a = 1.0 - sq(1.0 - c.a); } // barre 3D d'un pixel : une seule copie est dessinee, elle garde l'opacite des deux
    #endif
    #ifndef DHWATER
        if (mat == 10034) {
            vec2 pp, pq; plan(plPos + cameraPosition, normalize(plPos - gbufferModelViewInverse[3].xyz), n, pp, pq);
            c = portailNether(pp, pq, midT, halfT); c.rgb *= max(EMISSIVE_POWER, 0.4); sm = 0.0;
        }
    #endif
        if (mat == 0) sm = 0.0;
    }
#ifdef FULLBRIGHT
    if (mat != 10030) c.rgb = toLinear(tex.rgb * tint.rgb);
#endif
#if defined NETHER && !defined GBUF
    c.rgb = brumeNether(c.rgb, plPos, netherBrume(normalize(plPos + 1e-4), 0.5)); // brume simple des presets legers
#endif
    o0 = c;
#ifdef GBUF
    o1 = vec4(octEnc(n), pack8(vec2(sm, f0)), pack8(lm));
    o2 = vec4(sqrt(toLinear(tint.rgb * tex.rgb)), flagV);
  #ifdef EAU_DERRIERE
    o3 = vec4(dist, 0.0, 0.0, mat == 10030 ? 1.0 : 0.0); // une vitre (alpha 0) ne touche pas a la distance deja ecrite
  #endif
#endif
}
#endif
