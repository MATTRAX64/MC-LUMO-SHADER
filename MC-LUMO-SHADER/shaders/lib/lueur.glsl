// sans Iris (OptiFine) : lumiere coloree des blocs. Les lampes vues a l'ecran sont gardees en memoire dans une grille 64x32x64 autour du joueur,
// puis leur couleur avance de bloc en bloc. colortex6 (528x520) : en bas la lumiere (32 etages de 66x66, un bord recopie), en haut ce que contient chaque bloc.
// un bloc du monde garde toujours la meme place dans la grille : rien a deplacer quand le joueur marche
const ivec3 LD = ivec3(64, 32, 64);
int lampeId(int m) { return m >= 10050 && m <= 10066 ? m - 10049 : (m >= 10081 && m <= 10088 ? m - 10063 : 0); }
int lampeMat(int i) { return i <= 17 ? i + 10049 : i + 10063; }
vec3 floodCurve(vec3 l) { float m = max(max(l.r, l.g), max(l.b, 1e-5)); return l / m * (pow(m, 0.72) * 1.9); }
// case temoin : si elle n'est pas intacte, la memoire vient d'etre creee (ou vient d'une autre dimension) et ne vaut rien
#if defined NETHER
const vec4 TEMOIN = vec4(0.25, 0.5, 0.75, 18.0);
#elif defined END
const vec4 TEMOIN = vec4(0.25, 0.5, 0.75, 19.0);
#else
const vec4 TEMOIN = vec4(0.25, 0.5, 0.75, 17.0);
#endif
#ifndef PASS_GI
#ifndef PLEIN_ECRAN
uniform sampler2D colortex6;
#endif
float lueurFade(vec3 pl) { vec3 e = abs(pl) / vec3(31.0, 15.0, 31.0); return sat((1.0 - max(e.x, max(e.y, e.z))) * 6.0); }
vec3 lueurRaw(vec3 pl) {
    vec3 u = pl + fract(cameraPosition) + vec3(ivec3(floor(cameraPosition)) & (LD - 1)); u.y -= 0.5;
    float f = floor(u.y); int a = int(f) & 31, b = (a + 1) & 31; vec2 q = mod(u.xz, 64.0) + 1.0; const vec2 k = 1.0 / vec2(528.0, 520.0);
    vec3 l = mix(textureLod(colortex6, (vec2(ivec2(a & 7, a >> 3) * 66) + q) * k, 0.0).rgb, textureLod(colortex6, (vec2(ivec2(b & 7, b >> 3) * 66) + q) * k, 0.0).rgb, u.y - f);
    return any(isnan(l)) || dot(l, vec3(1.0)) > 90.0 ? vec3(0.0) : l;
}
#endif
