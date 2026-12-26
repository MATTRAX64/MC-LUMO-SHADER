// memoire des lampes et propagation de leur lumiere (voir lib/lueur.glsl)
#include "/lib/lampes.glsl"
#include "/lib/lueur.glsl"
/* DRAWBUFFERS:6 */
layout(location = 0) out vec4 o0;
ivec2 caseT(ivec3 s) { return ivec2((s.y & 7) * 64 + s.x, 264 + (s.y >> 3) * 64 + s.z); }
void main() {
    ivec2 t = ivec2(gl_FragCoord.xy); bool haut = t.y >= 264; ivec3 s; o0 = vec4(0.0);
    if (haut) { t.y -= 264; if (t.x >= 512) { o0 = TEMOIN; return; } s = ivec3(t.x & 63, (t.x >> 6) + (t.y >> 6) * 8, t.y & 63); }
    else { ivec2 e = t / 66, r = t - e * 66 - 1; s = ivec3(r.x & 63, e.x + e.y * 8, r.y & 63); }
    ivec3 cam = ivec3(floor(cameraPosition)), b0 = cam - LD / 2, b1 = ivec3(floor(previousCameraPosition)) - LD / 2, c = b0 + ((s - b0) & (LD - 1));
    bool vide = !all(equal(texelFetch(colortex6, ivec2(520, 400), 0), TEMOIN)), neuf = vide || any(lessThan(c, b1)) || any(greaterThanEqual(c, b1 + LD)); vec4 p = neuf ? vec4(0.0) : texelFetch(colortex6, caseT(s), 0);
    if (!haut) { // la lumiere avance d'un bloc par image ; alpha : distance a la lampe, pour s'eteindre vite quand on l'enleve
        if (p.a > 1.5) { vec4 L = lightTable(lampeMat(int(p.a) - 1)); o0 = vec4(L.rgb * sq(L.a / 15.0) * 2.2, 20.0); return; }
        if (p.a > 0.99) return;
        vec3 som = vec3(0.0); float niv = 0.0;
        for (int i = 0; i < 6; i++) {
            ivec3 q = c; q[i >> 1] += (i & 1) * 2 - 1;
            if (vide || any(lessThan(q, max(b0, b1))) || any(greaterThanEqual(q, min(b0, b1) + LD))) continue;
            q &= LD - 1; vec4 l = texelFetch(colortex6, ivec2((q.y & 7) * 66 + 1 + q.x, (q.y >> 3) * 66 + 1 + q.z), 0); som += l.rgb; niv = max(niv, l.a);
        }
        niv = max(niv - 1.0, 0.0); o0 = vec4(max(som * (0.985 / 6.0) - 0.00002, vec3(0.0)) * (niv < 0.5 ? 0.6 : 1.0), niv); return;
    }
    // contenu du bloc : 0 vide, 0.5 a 0.99 bloc a trous (dalle, escalier), 1 plein, 2 et plus : lampe (numero + 1, puis confiance en huitiemes ; rgb : point ou on l'a vue)
    o0 = p; bool lampe = p.a > 1.5;
    vec3 r = fract(vec3(hash12(gl_FragCoord.xy + 0.5), hash12(gl_FragCoord.yx + 31.7), hash12(gl_FragCoord.xy + 91.3)) + float(frameCounter & 1023) * vec3(0.8191725, 0.6710436, 0.5497005));
    vec3 h = lampe ? p.rgb : 0.5 + (r - 0.5) * ((frameCounter & 1) == 0 ? 0.8 : 0.25), fc = fract(cameraPosition), co = vec3(c - cam) - fc, eye = gbufferModelViewInverse[3].xyz;
    vec4 q = gbufferProjection * vec4(playerToView(co + h), 1.0); if (q.w < 0.05) return;
    vec2 u = q.xy / q.w * 0.5 + 0.5; if (any(greaterThan(abs(u - 0.5), vec2(0.499)))) return;
    ivec2 px = ivec2(u * vec2(viewWidth, viewHeight)); float d = texelFetch(depthtex0, px, 0).x; if (d < 0.56) return;
    vec3 S = viewToPlayer(viewFrom((vec2(px) + 0.5) / vec2(viewWidth, viewHeight), d)), dir = normalize(S - eye); float ls = d < 1.0 ? length(S - eye) : 1e5, lp = length(co + h - eye);
    bool rate = false; vec3 f = S + dir * 0.02 - co;
    if (d < 1.0 && all(greaterThanEqual(f, vec3(0.0))) && all(lessThan(f, vec3(1.0)))) {
        vec2 g = texelFetch(colortex7, px, 0).xy; float l = length(S); if (abs(g.y - l) > 0.03 + 0.01 * l) return; // creature ou objet : on garde
        int id = int(g.x * 0.5 + 0.004);
        if (id > 0 && lightTable(lampeMat(id)).a > 0.5) { o0 = vec4(f, float(id) + 1.875); return; }
        vec3 e = min(S - co, 1.0 - (S - co)); bool bord = min(e.x, min(e.y, e.z)) < 0.012 + 0.002 * l;
        if (lampe) rate = true; else o0.a = !bord ? 0.5 : (p.a < 0.25 ? 1.0 : min(p.a + 0.0125, 1.0));
    } else if (ls > lp + 0.06) { if (lampe) rate = true; else o0.a = p.a > 0.25 ? 0.5 : 0.0; }
    if (rate) { o0.a = p.a - 0.125; if (fract(p.a) < 0.12) o0 = vec4(0.0); }
}
