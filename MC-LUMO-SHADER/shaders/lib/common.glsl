#include "/lib/settings.glsl"
#define PI 3.14159265
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferPreviousModelView;
uniform mat4 gbufferPreviousProjection;
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;
uniform mat4 shadowProjection;
uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;
uniform vec3 sunPosition;
uniform vec3 shadowLightPosition;
uniform vec3 fogColor;
uniform vec3 skyColor;
uniform float viewWidth;
uniform float viewHeight;
uniform float near;
uniform float far;
uniform float frameTimeCounter;
uniform float frameTime;
uniform float rainStrength;
uniform float wetness;
uniform float nightVision;
uniform float blindness;
uniform float darknessFactor;
uniform float screenBrightness;
uniform int frameCounter;
uniform int isEyeInWater;
uniform int heldItemId;
uniform int heldItemId2;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
uniform ivec2 eyeBrightnessSmooth;
#ifdef DISTANT_HORIZONS
uniform mat4 dhProjection;
uniform mat4 dhProjectionInverse;
uniform int dhRenderDistance;
#endif
#ifdef DH_PONT
layout(binding = 40) uniform sampler2D pontCouleur;
layout(binding = 41) uniform sampler2D pontProf;
layout(binding = 42) uniform sampler2D pontSolide;
layout(binding = 43) uniform sampler2D pontInfos;
layout(binding = 44) uniform sampler2D pontLumiere;
#endif
// jusqu'ou il y a du terrain, Distant Horizons compris
float portee() {
#ifdef DISTANT_HORIZONS
    return max(far, float(dhRenderDistance));
#elif defined DH_PONT
    vec2 i = texelFetch(pontInfos, ivec2(0), 0).xy; return abs(i.x - 0.7318) < 0.0005 ? max(far, i.y) : far;
#else
    return far;
#endif
}

float sq(float x) { return x * x; }
float sat(float x) { return clamp(x, 0.0, 1.0); }
vec2 sat2(vec2 x) { return clamp(x, vec2(0.0), vec2(1.0)); }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3 toLinear(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 toSrgb(vec3 c) { return max(1.055 * pow(max(c, vec3(0.0)), vec3(0.416667)) - 0.055, vec3(0.0)); }
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ign(vec2 p) { return fract(52.9829189 * fract(0.06711056 * p.x + 0.00583715 * p.y)); }
float dither(vec2 p) {
#if AA_MODE == 2
    p += 5.588238 * float(frameCounter & 63);
#endif
    return ign(p);
}
// le grain des reflets ne change d'une image a l'autre que si le TAA est la pour le lisser ; sinon il reste fixe et ne scintille pas
float grainT() {
#if AA_MODE == 2
    return float(frameCounter & 255);
#else
    return 0.0;
#endif
}
vec2 octEnc(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 e = n.y >= 0.0 ? n.xz : (1.0 - abs(n.zx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.z >= 0.0 ? 1.0 : -1.0);
    return (floor(e * 32767.0 + 0.5) + 32768.0) / 65535.0;
}
vec3 octDec(vec2 v) {
    vec2 e = (v * 65535.0 - 32768.0) / 32767.0;
    vec3 n = vec3(e.x, 1.0 - abs(e.x) - abs(e.y), e.y);
    float t = max(-n.y, 0.0);
    n.x += n.x >= 0.0 ? -t : t;
    n.z += n.z >= 0.0 ? -t : t;
    return normalize(n);
}
float pack8(vec2 v) { v = floor(clamp(v, 0.0, 1.0) * 255.0 + 0.5); return (v.x * 256.0 + v.y) / 65535.0; }
// type de surface garde dans colortex2.a : valeurs espacees pour qu'un fondu ne transforme jamais une surface en eau
#define F_GEN (10.0 / 255.0)
#define F_HAND (40.0 / 255.0)
#define F_EMIT (50.0 / 255.0)
#define F_ENT (60.0 / 255.0)
#define F_GLASS (241.0 / 255.0)
#define F_WATER (253.0 / 255.0)
int flagOf(float a) { int v = int(a * 255.0 + 0.5); return v == 253 ? 2 : (v == 241 ? 3 : (v == 50 ? 5 : (v == 40 ? 4 : (v > 0 && v < 255 ? 1 : 0)))); } // 255 : rien a eclairer ni a refleter (faisceau)
vec2 unpack8(float p) { p = floor(p * 65535.0 + 0.5); float h = floor(p / 256.0); return vec2(h, p - h * 256.0) / 255.0; }
vec3 projDiv(mat4 m, vec3 p) { vec4 h = m * vec4(p, 1.0); return h.xyz / h.w; }
vec3 viewToPlayer(vec3 v) { return mat3(gbufferModelViewInverse) * v + gbufferModelViewInverse[3].xyz; }
vec3 playerToView(vec3 p) { return mat3(gbufferModelView) * (p - gbufferModelViewInverse[3].xyz); }
// distance exacte, lue dans la vraie projection du jeu
float linDepth(float d) { return gbufferProjection[3][2] / min(d * 2.0 - 1.0 + gbufferProjection[2][2], -1e-7); }
vec2 taaJitter() {
    int i = (frameCounter & 7) + 1;
    vec2 r = fract(float(i) * vec2(0.754877666, 0.569840291) + 0.5) - 0.5;
    return 2.0 * r / vec2(viewWidth, viewHeight);
}
mat3 basis(vec3 n) {
    float s = n.z >= 0.0 ? 1.0 : -1.0; float a = -1.0 / (s + n.z); float b = n.x * n.y * a;
    return mat3(vec3(1.0 + s * n.x * n.x * a, s * b, -s * n.x), vec3(b, s + n.y * n.y * a, -n.y), n);
}
vec3 cosineDir(vec3 n, vec2 r) {
    float a = 6.2831853 * r.x; float d = sqrt(r.y);
    return normalize(basis(n) * vec3(cos(a) * d, sin(a) * d, sqrt(max(1.0 - r.y, 0.0))));
}
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}
// minerais : couleur de leurs pixels, pour la lumiere qu'ils donnent autour et en main
vec3 minerai(int m) {
    if (m == 10081) return vec3(1.0, 0.62, 0.40);
    if (m == 10082) return vec3(1.0, 0.46, 0.22);
    if (m == 10083) return vec3(1.0, 0.72, 0.16);
    if (m == 10084) return vec3(1.0, 0.13, 0.06);
    if (m == 10085) return vec3(0.12, 0.28, 1.0);
    if (m == 10086) return vec3(0.22, 0.90, 1.0);
    if (m == 10087) return vec3(0.14, 1.0, 0.38);
    return vec3(1.0, 0.88, 0.80);
}
#ifdef VSH
// packs 3D : une meme barre de verre est dessinee deux ou trois fois au meme endroit. Un ordre fixe (la premiere devant) donne toujours la meme gagnante : les faces ne se battent plus
float priorite(float d) { return -float(63 - ((gl_VertexID >> 2) & 63)) * 4e-7 * (1.0 - smoothstep(24.0, 64.0, d) * 0.85); }
#endif
