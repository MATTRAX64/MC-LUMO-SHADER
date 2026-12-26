// pixels nets : le jeu peut envoyer les textures avec un filtre lisse (option "filtrage des textures") ; on lit toujours le centre du pixel
#ifndef NET_GLSL
#define NET_GLSL
vec2 centrePx(vec2 u, vec2 T) { return (floor(u * T) + 0.5) / T; }
vec4 lireNet(sampler2D s, vec2 u) { return textureLod(s, centrePx(u, vec2(textureSize(s, 0))), 0.0); }
#ifdef FSH
vec4 lireNet(sampler2D s, vec2 u, vec2 dx, vec2 dy) { return textureGrad(s, centrePx(u, vec2(textureSize(s, 0))), dx, dy); }
#ifdef SANS_IRIS
// normales et reflets : meme niveau de detail, sans le filtre anisotrope (bien plus rapide sur les puces Intel, rien ne se voit)
vec4 lireNetAuto(sampler2D s, vec2 u) {
    vec2 T = vec2(textureSize(s, 0)), dx = dFdx(u) * T, dy = dFdy(u) * T;
    return textureLod(s, centrePx(u, T), 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-6)));
}
#else
vec4 lireNetAuto(sampler2D s, vec2 u) { return lireNet(s, u, dFdx(u), dFdy(u)); }
#endif
#endif
#endif
