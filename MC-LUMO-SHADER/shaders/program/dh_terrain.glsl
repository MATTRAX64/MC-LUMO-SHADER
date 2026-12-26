#include "/lib/common.glsl"
#include "/lib/sky.glsl"
#ifdef VSH
out vec2 lm; out vec4 tint; out vec3 plPos; out vec3 nrm; flat out vec3 sunC, ambC; flat out int mat;
void main() {
    lm = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy * 1.0666667 - 0.0333333, 0.0, 1.0); tint = gl_Color; mat = dhMaterialId;
    nrm = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    vec3 v = (gl_ModelViewMatrix * gl_Vertex).xyz; plPos = viewToPlayer(v);
    gl_Position = gl_ProjectionMatrix * vec4(v, 1.0);
#if AA_MODE == 2
    gl_Position.xy += taaJitter() * gl_Position.w;
#endif
    lightColors(sunC, ambC);
}
#endif
#ifdef FSH
in vec2 lm; in vec4 tint; in vec3 plPos; in vec3 nrm; flat in vec3 sunC, ambC; flat in int mat;
#ifdef GBUF
/* DRAWBUFFERS:012 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1; layout(location = 2) out vec4 o2;
#else
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
#endif
#ifdef OVERWORLD
uniform float solSec;
#endif
void main() {
    float dist = length(plPos);
    if (dist < far - 24.0 + 12.0 * dither(gl_FragCoord.xy)) discard;
    vec3 n = normalize(nrm), w = floor((plPos + cameraPosition - n * 0.05) * 2.0);
    float ns = hash12(w.xz + w.y * 7.0) * 0.12 + 0.94;
    vec3 alb = toLinear(tint.rgb * ns);
#ifdef OVERWORLD
    if (mat != DH_BLOCK_SNOW && mat != DH_BLOCK_LAVA && mat != DH_BLOCK_ILLUMINATED && n.y > -0.5) alb *= 1.0 - wetness * (1.0 - solSec) * smoothstep(0.80, 0.95, lm.y) * (n.y > 0.5 ? 0.27 : 0.18); // mouille au loin aussi
#endif
#ifdef NETHER
    vec3 am = ambC * (0.80 + 0.20 * n.y) + vec3(0.050, 0.016, 0.004) * max(-n.y, 0.0); // pas de lumiere du ciel ici : meme lueur que le terrain proche
#elif defined END
    vec3 am = ambC * (0.75 + 0.25 * n.y);
#else
    vec3 am = ambC * lm.y * lm.y * (0.72 + 0.28 * n.y);
#endif
    vec3 col = am + vec3(1.0, 0.58, 0.28) * lm.x * lm.x * lm.x * 1.6 + minAmbient();
#ifdef HAS_SUN
    col += sunC * max(dot(n, lightDirW()), 0.0) * smoothstep(0.80, 0.95, lm.y);
#endif
    col *= alb;
    if (mat == DH_BLOCK_ILLUMINATED) col = alb * 2.2;
    if (mat == DH_BLOCK_LAVA) { // meme lave que de pres : orange vif, plaques plus sombres en carres
        vec3 q = plPos + cameraPosition - n * 0.05; vec2 g = floor(abs(n.y) > 0.5 ? q.xz : vec2(q.x + q.z, q.y + frameTimeCounter * 0.8)) + 0.5; float t = frameTimeCounter, pl = vnoise(g * 0.40 + vec2(t * 0.075, -t * 0.045)) * 0.58 + vnoise(g * 1.10 - vec2(t * 0.120, t * 0.085) + 7.0) * 0.42;
        col = mix(vec3(1.55, 0.44, 0.045), vec3(0.95, 0.17, 0.018), floor(smoothstep(0.50, 0.66, pl) * 3.0 + 0.5) / 3.0 * (1.0 - 0.6 * smoothstep(200.0, 500.0, dist))) * max(EMISSIVE_POWER, 0.4);
    }
#ifdef FULLBRIGHT
    col = alb;
#endif
#if defined NETHER && !defined GBUF
    col = brumeNether(col, plPos, netherBrume(normalize(plPos + 1e-4), 0.5));
#endif
#if defined END && !defined GBUF
    col = mix(col, skyBase(normalize(plPos + 1e-4)), 1.0 - exp(-max(dist - far * 0.6, 0.0) * 0.0022 * FOG_POWER));
#endif
    o0 = vec4(col, 1.0);
#ifdef GBUF
    o1 = vec4(octEnc(n), pack8(vec2(0.0, 0.04)), pack8(lm)); o2 = vec4(sqrt(alb), F_EMIT);
#endif
}
#endif
