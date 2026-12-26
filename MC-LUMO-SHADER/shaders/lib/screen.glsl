// outils des passes plein ecran
uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D colortex4;
uniform sampler2D colortex5;
uniform sampler2D colortex6;
uniform sampler2D colortex7;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
#ifdef EAU_DERRIERE
uniform sampler2D colortex8;
#endif
#ifdef DISTANT_HORIZONS
uniform sampler2D dhDepthTex0;
uniform sampler2D dhDepthTex1;
#endif
vec2 pixel() { return 1.0 / vec2(viewWidth, viewHeight); }
vec3 viewFrom(vec2 uv, float d) {
    vec3 p = vec3(uv, d) * 2.0 - 1.0;
#if AA_MODE == 2
    p.xy -= taaJitter();
#endif
    return projDiv(gbufferProjectionInverse, p);
}
#ifdef DH_PONT
// lit la distance du terrain lointain ; faux quand il n'y en a pas (ou quand le petit mod n'est pas la)
bool pontLit(vec2 u, bool solid, out vec3 v) {
    vec4 i = texelFetch(pontInfos, ivec2(0), 0), j = texelFetch(pontInfos, ivec2(1, 0), 0); v = vec3(0.0);
    if (abs(i.x - 0.7318) > 0.0005 || any(lessThan(u, vec2(0.0))) || any(greaterThanEqual(u, vec2(1.0)))) return false;
    vec2 s = vec2(textureSize(pontProf, 0)); ivec2 p = ivec2(u * s); float q = solid ? texelFetch(pontSolide, p, 0).x : texelFetch(pontProf, p, 0).x;
    if (q == i.z) return false;
    mat4 m = mat4(texelFetch(pontInfos, ivec2(2, 0), 0), texelFetch(pontInfos, ivec2(3, 0), 0), texelFetch(pontInfos, ivec2(4, 0), 0), texelFetch(pontInfos, ivec2(5, 0), 0));
    v = projDiv(m, vec3((vec2(p) + 0.5) / s * 2.0 - 1.0, q * j.x + j.y)); return true;
}
#endif
// position de la scene (y compris Distant Horizons) ; renvoie false pour le ciel
bool scenePos(ivec2 px, vec2 uv, bool solid, out vec3 v, out float d) {
    d = solid ? texelFetch(depthtex1, px, 0).x : texelFetch(depthtex0, px, 0).x;
    v = viewFrom(uv, d);
#ifdef DISTANT_HORIZONS
    if (d >= 1.0) {
        float q = solid ? texelFetch(dhDepthTex1, px, 0).x : texelFetch(dhDepthTex0, px, 0).x;
        if (q < 1.0) { v = projDiv(dhProjectionInverse, vec3(uv, q) * 2.0 - 1.0); return true; }
        v = projDiv(gbufferProjectionInverse, vec3(uv, 1.0) * 2.0 - 1.0);
    }
#elif defined DH_PONT
    if (d >= 1.0) { vec3 p; if (pontLit(uv, solid, p)) { v = p; return true; } }
#endif
    return d < 1.0;
}
