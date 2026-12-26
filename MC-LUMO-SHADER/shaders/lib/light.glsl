#ifdef VOXEL
#include "/lib/voxel.glsl"
#endif
#ifdef LUEUR
#include "/lib/lueur.glsl"
#endif
vec3 flashTint() {
#if FLASH_COLOR == 1
    return vec3(1.0, 0.78, 0.48);
#elif FLASH_COLOR == 2
    return vec3(0.60, 0.80, 1.15);
#elif FLASH_COLOR == 3
    return vec3(1.1, 0.16, 0.10);
#elif FLASH_COLOR == 4
    return vec3(0.35, 1.1, 0.40);
#else
    return vec3(1.0, 0.95, 0.86);
#endif
}
// lampe tenue en main : s'allume et s'eteint en douceur (uniforms calcules par shaders.properties ; mainOk = 0 si le mod ne sait pas le faire)
uniform float mainR;
uniform float mainV;
uniform float mainB;
uniform float mainF;
uniform float mainOk;
float heldLight() {
#ifdef LAMP_FADE
    if (mainOk > 0.5) return mainF;
#endif
    return max(float(max(heldBlockLightValue, heldBlockLightValue2)) / 15.0, heldItemId == 10084 || heldItemId2 == 10084 ? 0.40 : 0.0);
}
// autre minerai tenu en main : il eclaire si l'option le fait briller, ou si le pack de textures le fait briller
vec4 mineraiEnMain() {
    int id = heldItemId >= 10080 && heldItemId <= 10089 ? heldItemId : heldItemId2; if (id < 10081 || id > 10088 || id == 10084) return vec4(0.0);
#if ORE_GLOW > 0
    return vec4(minerai(id), 0.30);
#elif defined VOXEL
    float v = (frameCounter & 1) == 0 ? texelFetch(vueS1, ivec3(0), 0).a : texelFetch(vueS0, ivec3(0), 0).a; return vec4(minerai(id), v > 4000.0 ? 0.30 : 0.0);
#else
    return vec4(0.0);
#endif
}
// faisceau : anneau central brillant + halo
vec3 flashlight(vec3 pl, vec3 n) {
#if FLASHLIGHT > 0
    float on = 1.0;
  #if FLASHLIGHT == 1
    on = heldItemId == 10084 || heldItemId2 == 10084 ? 0.0 : smoothstep(0.02, 0.45, heldLight()); // un minerai n'allume pas la lampe torche
  #endif
  #if defined HORROR && defined HORROR_FLICKER
    float fl = sin(frameTimeCounter * 1.7) + sin(frameTimeCounter * 2.9 + 1.0);
    on *= fl > 1.85 ? 0.25 + 0.75 * step(0.5, fract(frameTimeCounter * 13.0)) : 1.0;
  #endif
    if (on <= 0.0) return vec3(0.0);
    vec3 v = playerToView(pl) - vec3(0.22, -0.18, 0.0); float d = length(v); vec3 dir = v / max(d, 1e-4);
    float ca = cos(radians(float(FLASH_ANGLE)));
    float c = -dir.z;
    float beam = smoothstep(ca, mix(ca, 1.0, 0.45), c);
    beam = beam * 0.8 + 0.35 * smoothstep(mix(ca, 1.0, 0.70), mix(ca, 1.0, 0.92), c) + 0.05 * smoothstep(ca - 0.25, ca, c);
    float att = sq(sat(1.0 - d / float(FLASH_RANGE))) * 15.0 / (1.0 + 0.040 * d * d + 0.12 * d);
    vec3 vn = mat3(gbufferModelView) * n;
    float nl = dot(n, n) > 0.5 ? max(dot(vn, -dir), 0.0) * 0.85 + 0.15 : 0.5;
    return flashTint() * beam * att * nl * on * FLASH_POWER;
#else
    return vec3(0.0);
#endif
}
vec3 handLight(vec3 pl, vec3 n) {
#if HAND_LIGHT > 0 && FLASHLIGHT != 1
    float h = heldLight(); vec4 mi = vec4(0.0); if (h <= 0.004) { mi = mineraiEnMain(); h = mi.a; } if (h <= 0.004) return vec3(0.0);
    float d = length(pl);
    float r = 14.0 * max(h, 0.55);
    float a = sq(sat(1.0 - d / r)) / (1.0 + 0.055 * d * d) * 3.0 * h;
    vec3 c = vec3(1.0, 0.56, 0.24);
    int id = heldItemId >= 10050 && heldItemId < 10090 ? heldItemId : heldItemId2;
    if (id == 10053) c = vec3(0.22, 0.70, 1.0); else if (id == 10054 || id == 10084) c = vec3(1.0, 0.16, 0.08); else if (id == 10056) c = vec3(0.62, 0.88, 1.0);
    else if (id == 10057) c = vec3(1.0, 0.8, 0.45); else if (id == 10058) c = vec3(0.5, 1.0, 0.52); else if (id == 10059) c = vec3(1.0, 0.58, 0.92);
#ifdef LAMP_FADE
    if (mainOk > 0.5 && mi.a == 0.0) c = vec3(mainR, mainV, mainB) / max(mainF, 0.004);
#endif
    if (mi.a > 0.0) c = mi.rgb;
    float nl = dot(n, n) > 0.5 ? max(dot(n, -normalize(pl + 1e-4)), 0.0) * 0.6 + 0.4 : 0.6;
    float k = float(HAND_LIGHT) * 0.5;
    return c * a * nl * k * 1.4;
#else
    return vec3(0.0);
#endif
}
// lumiere des blocs : couleur par voxels, sinon lightmap classique
vec3 blockLight(vec3 pl, vec3 n, float bl) {
    float v = bl * bl * 0.55 + 1.6 * pow(bl, 9.0) + 0.12 * bl;
    vec3 warm = vec3(1.0, 0.58, 0.28) * v * 1.25;
#ifdef NETHER
    warm = mix(warm, vec3(1.0, 0.45, 0.2) * v * 1.25, 0.5);
#endif
#ifdef VOXEL
    vec3 vp = toVoxel(pl) + n * 0.025, dn = n;
    if (inVoxel(vp)) { openCell(vp, dn); vp += dn * 0.525; }
    if (inVoxel(vp)) warm = mix(warm, floodCurve(floodRaw(vp)), voxelFade(vp));
#endif
#ifdef LUEUR
    // couleur des lampes deja vues ; la lumiere du jeu reste la base (lampe pas encore vue, ou trop loin)
    vec3 fl = floodCurve(lueurRaw(pl + n * 0.525)) * lueurFade(pl); float fm = max(fl.r, max(fl.g, fl.b)), wm = max(warm.r, max(warm.g, warm.b));
    warm = mix(warm, fl * (max(fm, wm) / max(fm, 1e-4)), sat(fm / (0.08 * wm + 0.004)));
#endif
    return warm * BLOCKLIGHT_POWER;
}
// lumiere sans rayons : ciel + blocs + minimum
vec3 ambientLight(vec3 pl, vec3 n, vec2 lm, vec3 ambC) {
    float sk = lm.y * lm.y * (0.35 + 0.65 * lm.y);
    vec3 a = ambC * sk * (0.72 + 0.28 * n.y + 0.06 * abs(n.x));
#ifdef NETHER
    a = ambC * (0.80 + 0.20 * n.y) + vec3(0.050, 0.016, 0.004) * max(-n.y, 0.0); // lueur de lave qui vient d'en bas
#elif defined END
    a = ambC * (0.75 + 0.25 * n.y);
#endif
    return a + blockLight(pl, n, lm.x) + minAmbient() * (0.85 + 0.15 * n.y);
}
