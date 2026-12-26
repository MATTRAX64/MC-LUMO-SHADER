#include "/lib/common.glsl"
#include "/lib/net.glsl"
#include "/lib/sky.glsl"
#ifdef VSH
out vec2 uv; out vec2 lmV; out vec4 tint; out vec3 plPos; out vec3 nrm;
flat out vec3 sunC, ambC; flat out int mat;
#ifdef TERRAIN
flat out vec4 lueur; // bloc a pixels brillants : couleur et force ; force < 0 = surcouche lumineuse d'un pack
#endif
out vec4 tang; flat out vec2 midT, halfT; out vec3 relB;
// une seule entree par ligne : OptiFine ignore les suivantes
in vec4 mc_Entity;
in vec2 mc_midTexCoord;
in vec4 at_tangent;
#ifdef TERRAIN
in vec4 at_midBlock;
#endif
uniform int blockEntityId;
#if defined HAND && defined VOXEL && defined VSH_IMAGE
// minerai tenu en main dont un pack fait briller les pixels : note pour l'image suivante, la lumiere en main s'allume
layout(rgba16f) uniform writeonly image3D vue0;
layout(rgba16f) uniform writeonly image3D vue1;
uniform sampler2D gtexture;
uniform int currentRenderedItemId;
#endif
#ifdef TERRAIN
uniform sampler2D gtexture;
#endif
#if defined TERRAIN && defined VOXEL
uniform usampler3D voxAS;
uniform usampler3D voxBS;
// la case voisine contient-elle un vrai bloc (porte, vitre, dalle...) ? les plantes et les torches ne comptent pas
bool occupe(vec3 c) {
    if (any(lessThan(c, vec3(0.0))) || any(greaterThanEqual(c, vec3(VOXEL_SIZE, VY, VOXEL_SIZE)))) return false;
    if ((texelFetch(voxAS, ivec3(c), 0).r & 0xFFFFFu) == 0u) return false;
    uint s = (texelFetch(voxBS, ivec3(c), 0).r >> 24u) & 15u; return s < 3u;
}
#endif
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy * 1.0666667 - 0.0333333, 0.0, 1.0);
    tint = gl_Color;
    mat = 0;
#if defined TERRAIN || defined WATER
    mat = int(mc_Entity.x + 0.5);
  #ifdef TERRAIN
    lueur = vec4(0.0); bool maxi = min(lm.x, lm.y) > 0.97 && min(tint.r, min(tint.g, tint.b)) > 0.98 && (mat < 10001 || mat > 10005 && mat < 10030 || mat >= 10080 && mat <= 10089 || mat == 10054);
    if (mat == 10084 || mat == 10054) lueur = vec4(minerai(10084), mat == 10054 ? 1.0 : 0.75);
    #if ORE_GLOW > 0
    else if (mat >= 10081 && mat <= 10088) lueur = vec4(minerai(mat), 0.30 + 0.12 * float(ORE_GLOW));
    #endif
  #endif
    if (mat >= 10080 && mat <= 10089 && min(lm.x, lm.y) > 0.97) lm.y = 0.0; // surcouche lumineuse d'un minerai : pas du vrai ciel
#elif defined BLOCKENT
    mat = blockEntityId;
#endif
    lmV = lm;
    mat3 toW = mat3(gbufferModelViewInverse);
    vec3 nn = toW * (gl_NormalMatrix * gl_Normal); nrm = dot(nn, nn) > 1e-8 ? normalize(nn) : vec3(0.0, 1.0, 0.0); // certains mods n'envoient pas de normale
    tang = vec4(normalize(toW * (gl_NormalMatrix * at_tangent.xyz) + 1e-6), at_tangent.w);
    midT = mc_midTexCoord; halfT = abs(uv - mc_midTexCoord);
#ifdef TERRAIN
    relB = -at_midBlock.xyz / 64.0;
    if (maxi) { // dessin a trous eclaire au maximum : ce sont les pixels lumineux du pack
        vec2 T = abs(uv - mc_midTexCoord); float vides = 0.0;
        for (int i = 0; i < 16; i++) vides += step(lireNet(gtexture, mc_midTexCoord + (vec2(float(i & 3), float(i >> 2)) * 0.5 - 0.75) * T).a, 0.1);
        if (vides > 2.5) lueur.a = -1.0;
    }
  #ifdef VOXEL
    if (lueur.a == 0.0 && mat >= 10081 && mat <= 10088) {
        vec3 c = floor(viewToPlayer((gl_ModelViewMatrix * gl_Vertex).xyz) - relB + fract(cameraPosition) + vec3(VOXEL_SIZE, VY, VOXEL_SIZE) * 0.5);
        if (all(greaterThanEqual(c, vec3(0.0))) && all(lessThan(c, vec3(VOXEL_SIZE, VY, VOXEL_SIZE)))) {
            uint b = texelFetch(voxBS, ivec3(c) + ivec3(0, VY, 0), 0).r;
            if (((b >> 12u) & 15u) != 0u) lueur = vec4(float((b >> 16u) & 31u) / 31.0, float((b >> 21u) & 63u) / 63.0, float(b >> 27u) / 31.0, 0.45);
        }
    }
  #endif
#else
    relB = vec3(0.0);
#endif
    vec3 v = (gl_ModelViewMatrix * gl_Vertex).xyz;
    plPos = viewToPlayer(v);
#if defined TERRAIN && defined WAVING_PLANTS
    if ((mat >= 10001 && mat <= 10003) || mat == 10005) {
        vec3 w = plPos + cameraPosition;
        float h = uv.y < midT.y ? 1.0 : 0.0;
        // une plante bouge d'un seul bloc : ses faces superposees restent collees (sinon elles clignotent)
        if (mat != 10003 && dot(at_midBlock.xyz, at_midBlock.xyz) > 0.5) { vec3 c = floor(w + at_midBlock.xyz / 64.0); h = clamp(w.y - c.y, -0.5, 1.5); w = c + 0.5; }
        float a = mat == 10003 ? 0.030 : (mat == 10002 ? 0.050 * h : (mat == 10005 ? 0.050 + 0.050 * h : 0.085 * h));
        a *= 0.25 + 0.75 * lm.y; a *= 1.0 + rainStrength;
        float t = frameTimeCounter * 1.7;
        plPos.x += a * (sin(t + w.x * 0.9 + w.z * 0.6) + 0.5 * sin(t * 2.3 + w.z * 1.7));
        plPos.z += a * (cos(t * 0.9 + w.z * 0.8 + w.x * 0.5));
        v = playerToView(plPos);
    }
#endif
#ifdef TERRAIN
    // pack 3D : un morceau qui depasse de son cube ne doit pas entrer dans le bloc d'a cote (porte, vitre, dalle...)
    bool sort = max(abs(relB.x), max(abs(relB.y), abs(relB.z))) > 0.503 && dot(at_midBlock.xyz, at_midBlock.xyz) > 0.5 && (mat < 10001 || mat > 10005);
  #ifdef VOXEL
    if (sort && dot(plPos, plPos) < 1600.0) {
        vec3 c = floor(plPos - relB + fract(cameraPosition) + vec3(VOXEL_SIZE, VY, VOXEL_SIZE) * 0.5), s = sign(relB), d = step(vec3(0.503), abs(relB)), r = relB;
        if (d.x > 0.5 && occupe(c + vec3(s.x, 0.0, 0.0))) r.x = s.x * 0.498; // rentre derriere la face : invisible
        if (d.y > 0.5 && occupe(c + vec3(0.0, s.y, 0.0))) r.y = s.y * 0.498;
        if (d.z > 0.5 && occupe(c + vec3(0.0, 0.0, s.z))) r.z = s.z * 0.498;
        plPos += r - relB; v = playerToView(plPos);
    }
  #endif
#endif
    gl_Position = gl_ProjectionMatrix * vec4(v, 1.0);
#ifdef TERRAIN
    if (mat == 10032) gl_Position.z += priorite(length(plPos)) * gl_Position.w; else
    if (sort) gl_Position.z += 2.5e-5 * gl_Position.w; // a egalite de profondeur, le vrai bloc d'a cote passe devant : plus de faces qui se battent
    // packs 3D : faces de plantes exactement superposees, un ordre fixe evite le scintillement
    if (mat == 10001 || mat == 10002 || mat == 10004 || mat == 10005) gl_Position.z -= float(((gl_VertexID >> 2) * 5) & 15) * 5e-7 * gl_Position.w;
#endif
#if AA_MODE == 2 && !defined HAND
    gl_Position.xy += taaJitter() * gl_Position.w;
#endif
    lightColors(sunC, ambC);
#if defined HAND && defined VOXEL && defined VSH_IMAGE
    if (currentRenderedItemId >= 10080 && currentRenderedItemId <= 10089 && min(lm.x, lm.y) > 0.97) {
        vec2 T = abs(uv - mc_midTexCoord); float vides = 0.0;
        for (int i = 0; i < 16; i++) vides += step(lireNet(gtexture, mc_midTexCoord + (vec2(float(i & 3), float(i >> 2)) * 0.5 - 0.75) * T).a, 0.1);
        if (vides > 2.5) { if ((frameCounter & 1) == 0) imageStore(vue0, ivec3(0), vec4(0.0, 0.0, 0.0, 4096.0)); else imageStore(vue1, ivec3(0), vec4(0.0, 0.0, 0.0, 4096.0)); }
    }
#endif
}
#endif

#ifdef FSH
in vec2 uv; in vec2 lmV; in vec4 tint; in vec3 plPos; in vec3 nrm;
flat in vec3 sunC, ambC; flat in int mat;
#ifdef TERRAIN
flat in vec4 lueur;
#endif
in vec4 tang; flat in vec2 midT, halfT; in vec3 relB;
uniform sampler2D gtexture;
uniform sampler2D normals;
uniform sampler2D specular;
uniform vec4 entityColor;
uniform int entityId;
uniform int currentRenderedItemId;
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/material.glsl"
#include "/lib/surface.glsl"
#if defined TERRAIN && defined OVERWORLD
uniform float solSec;
#endif
#ifdef BLOCKENT
#define PORTAIL_END
#include "/lib/portail.glsl"
#elif defined TERRAIN
#define LAVE
#include "/lib/portail.glsl"
#endif
#if defined TERRAIN && defined FONDU
uniform sampler2D colortex4;
// eclairage du jeu lisse dans le temps : une lampe posee ou cassee s'allume et s'eteint en douceur
bool cache = false; // ce pixel etait derriere un autre a l'image precedente
float fondu(vec3 pl, float x) {
    vec3 pp = pl + cameraPosition - previousCameraPosition; vec4 c = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(pp, 1.0));
    if (c.w <= 0.0) return x;
    vec2 u = c.xy / c.w * 0.5 + 0.5; if (any(greaterThan(abs(u - 0.5), vec2(0.499)))) return x;
    vec2 h = texelFetch(colortex4, ivec2(u * vec2(viewWidth, viewHeight)), 0).xy; float l = length(pp);
  #if defined SANS_IRIS && defined GBUF && defined LAMP_FADE
    if (h.y > 0.1 && l > h.y * 1.02 + 0.15) { // cache seulement si les quatre pixels autour etaient aussi devant : les bords gardent le vrai calcul
        ivec2 b = ivec2(u * vec2(viewWidth, viewHeight)), m = ivec2(viewWidth, viewHeight) - 1; float f = h.y;
        for (int i = 0; i < 4; i++) f = max(f, texelFetch(colortex4, clamp(b + ivec2((i & 1) * 2 - 1, (i & 2) - 1), ivec2(0), m), 0).y);
        cache = l > f * 1.02 + 0.15;
    }
  #endif
  #ifdef LUEUR
    h.x = mod(h.x, 2.0);
  #endif
  #ifndef LAMP_FADE
    return x;
  #endif
    return abs(h.y - l) > 0.05 + 0.03 * l ? x : mix(x, h.x, exp(-min(frameTime, 0.2) * (x > h.x ? 8.0 : 6.0)));
}
#endif
#if defined TERRAIN && defined FONDU && defined GBUF
/* DRAWBUFFERS:0127 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1; layout(location = 2) out vec4 o2; layout(location = 3) out vec4 o3;
#elif defined TERRAIN && defined FONDU
/* DRAWBUFFERS:07 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o3;
#elif defined GBUF && (defined PARTICLE || defined LATE)
/* DRAWBUFFERS:02 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o2;
#elif defined GBUF
/* DRAWBUFFERS:012 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1; layout(location = 2) out vec4 o2;
#else
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
#endif
void main() {
    vec2 tuv = uv; vec3 n = normalize(nrm + 1e-6); vec3 gn = n; vec2 lm = lmV;
#if defined TERRAIN && defined VOXEL
    insetLight(plPos, gn, lm);
#endif
    float dist = length(plPos);
#if defined TERRAIN && defined SANS_IRIS
    bool leger = mat >= 10001 && mat <= 10005 && dist > 7.0; ombreRapide = leger; // le feuillage se superpose : chaque feuille cachee serait calculee en entier pour rien
#else
    const bool leger = false;
#endif
    float relief = 1.0, relSo = 1.0; vec3 relN = vec3(0.0);
#if defined TERRAIN && defined OVERWORLD
    mouille = wetness * (1.0 - solSec) * smoothstep(0.87, 0.97, lm.y);
#endif
#if defined TERRAIN && defined FONDU
    lm.x = fondu(plPos, lm.x);
  #ifdef LUEUR
    o3 = vec4(lm.x + 2.0 * float(lampeId(mat)), dist, 0.0, 1.0); // numero de la lampe, lu par la passe deferred
  #else
    o3 = vec4(lm.x, dist, 0.0, 1.0);
  #endif
#endif
#if defined TERRAIN && defined SANS_IRIS && defined FONDU && defined GBUF && !defined SOLIDPASS
    if (cache && mat < 10050) { // presque surement invisible : lumiere juste mais sans relief ni flou d'ombre (visible une image au plus, quand un bord se decouvre)
        vec4 t0 = texture(gtexture, uv); if (t0.a < 0.1) discard;
        vec3 a0 = toLinear(t0.rgb * tint.rgb), d0 = vec3(0.0);
    #ifdef HAS_SUN
        float w0 = max(dot(n, lightDirW()), 0.0); if (mat >= 10001 && mat <= 10005) w0 = mix(w0, 0.45, 0.6);
        d0 = sunC * w0 * smoothstep(0.0, 0.12, lm.y);
      #if SHADOW_QUALITY > 0
        if (w0 > 0.001) { vec3 s0 = distortShadow(shadowSpace(plPos + n * 0.12)) * 0.5 + 0.5; d0 *= step(s0.z - 0.0004, texture(shadowtex0, s0.xy).x); }
      #endif
    #endif
        o0 = vec4(a0 * (d0 + ambientLight(plPos, n, lm, ambC) * mix(1.0, tint.a, 0.85)), 1.0);
        o1 = vec4(octEnc(n), pack8(vec2(0.0, 0.04)), pack8(lm)); o2 = vec4(sqrt(a0), F_GEN); return;
    }
#endif
#if defined TERRAIN && PBR_MODE > 0
    mat3 tbn = mat3(tang.xyz, normalize(cross(n, tang.xyz)) * (tang.w < 0.0 ? -1.0 : 1.0), n);
    vec2 dx = dFdx(uv), dy = dFdy(uv);
  #ifdef POM
    if (dist < POM_FIN && !leger && (mat == 10003 || (mat < 10001 || mat > 10005) && (mat < 10050 || mat >= 10080) && mat != 10030 && mat != 10034 && dot(relB, relB) > 1e-4 && max(abs(gn.x), max(abs(gn.y), abs(gn.z))) > 0.999)) {
        vec2 ts = vec2(textureSize(gtexture, 0)); vec3 lt = vec3(0.0);
    #ifdef HAS_SUN
        lt = transpose(tbn) * lightDirW();
    #endif
        tuv = parallax(uv, plPos, tbn, lt, dist, max(length(dx * ts), length(dy * ts)), relief, relN, relSo);
    }
  #endif
    vec4 tex = lireNet(gtexture, tuv, dx, dy);
#else
    vec4 tex = lireNetAuto(gtexture, tuv);
#endif
#if defined PARTICLE || defined WATER
    if (tex.a * tint.a < 0.004) discard;
#elif !defined SOLIDPASS
    if (tex.a < 0.1) discard;
#endif
    vec3 srgb = tex.rgb * tint.rgb;
    float ao = 1.0;
#ifdef TERRAIN
    ao = tint.a;
#endif
#if defined ENTITY || defined HAND
    srgb = mix(srgb, entityColor.rgb, entityColor.a);
#endif
    vec3 alb = toLinear(srgb);
    float lum = luma(tex.rgb);
    int mid = mat;
#if defined ENTITY || defined HAND
    if (currentRenderedItemId >= 10000 && currentRenderedItemId < 10100) { // objets tenus, poses au sol et armures
        mid = currentRenderedItemId;
        if (mid < 10015 && mid != 10012 && tex.r > tex.b * 1.45 && tex.g < tex.r * 0.80 && lum < 0.52) mid = 0; // le manche en bois ne brille pas
    }
#endif
    Mat m = autoMaterial(mid, tex.rgb, lum);
#if PBR_MODE == 0
    m.smooth0 = 0.0; m.f0 = 0.04;
#endif
#if PBR_MODE == 2
    if (mid < 10050) { m.smooth0 = 0.0; m.f0 = 0.04; }
#endif
#if PBR_MODE > 0 && (defined TERRAIN || defined ENTITY || defined HAND || defined BLOCKENT)
  #ifdef PACK_SPECULAR
    vec4 sp = leger ? vec4(0.0) : lireNetAuto(specular, tuv);
    if (sp.r + sp.g > 0.002) {
        m.smooth0 = sp.r; m.f0 = max(sp.g, 0.02); if (sp.g > 0.895) m.f0 = 0.95;
        if (sp.b > 0.255) m.sss = max(m.sss, (sp.b - 0.255) * 1.34);
    }
    if (sp.a > 0.0 && sp.a < 0.998) m.emit = max(m.emit, sp.a);
  #endif
  #ifdef TERRAIN
    if (dist < 26.0 && !leger) n = surfaceNormal(tuv, tbn, n, dist, m.emit, relief < 1.0 || relN != vec3(0.0) ? 0.35 : 1.0);
    vec3 nPlat = n; if (relN != vec3(0.0)) n = normalize(relN.z > 0.5 ? mix(n, tbn * vec3(relN.xy, 0.0), 0.8 * FORCE * max(abs(relN.x), abs(relN.y))) : n + tbn * vec3(relN.xy, 0.0) * min(NORMAL_STRENGTH, 1.5));
  #endif
#endif
    m.smooth0 = sat(m.smooth0 * SMOOTH_BOOST);
#if defined TERRAIN && defined OVERWORLD
    float trempe = wetness * (1.0 - solSec);
    if (trempe > 0.01 && lm.y > 0.86 && gn.y > -0.5) {
        // tous les blocs sous le ciel se mouillent : le dessus en entier, les cotes par coulures, rien sous un toit
        float film, herbe = step(max(tint.r, tint.b) * 1.08, tint.g), bu = humide(mat, herbe, lum, film), ex = trempe * smoothstep(0.87, 0.97, lm.y);
        vec3 wq = (floor((plPos + cameraPosition) * 16.0 + gn * 0.01) + 0.5) / 16.0; bool haut = gn.y > 0.7;
        float col = abs(gn.x) > abs(gn.z) ? wq.z : wq.x, coul = haut ? 1.0 : smoothstep(0.35, 0.65, vnoise(vec2(col * 5.3 + 17.0 * gn.z, wq.y * 0.45 + col * 0.3)) );
        bu *= ex * (haut || (mat >= 10001 && mat <= 10005) ? 1.0 : 0.50 + 0.45 * coul);
        alb = max(mix(vec3(luma(alb)), alb, 1.0 + (0.22 - 0.17 * herbe) * bu), vec3(0.0)) * (1.0 - 0.62 * bu);
  #ifdef RAIN_PUDDLES
        // le dessus des blocs pleins et durs luit un peu et porte des flaques. Rien sur les autres (chemin, dalle, marche, tapis, cotes, sable) : l'eau n'y tient pas, et aucun rayon n'est lance pour rien
        if (haut && film > 0.5 && abs(relB.y - 0.5) < 0.03) {
            m.smooth0 = max(m.smooth0, (0.30 + 0.18 * film) * ex);
            float s0 = mix(0.70, 0.545, film), pd = smoothstep(s0, s0 + 0.05, vnoise(wq.xz * 0.37 + 11.0) * 0.62 + vnoise(wq.xz * 1.15) * 0.38 + 0.08 * lum) * ex;
            m.smooth0 = mix(m.smooth0, max(m.smooth0, 0.93), pd); m.f0 = max(m.f0, 0.045 * pd); n = normalize(mix(n, gn, pd)); alb *= 1.0 - 0.25 * pd;
        }
  #endif
    }
#endif
#ifdef TERRAIN
    if (lueur.a < 0.0) m.emit = max(m.emit, 0.55); // pixels lumineux du pack
#endif
    vec3 emis = alb * m.emit * 3.4 * EMISSIVE_POWER;
#ifdef TERRAIN
    if (lueur.a > 0.0 && dist < 28.0) emis += (min(alb, vec3(0.085)) * 2.6 + 0.010) * lueur.rgb * halo(tuv) * lueur.a * EMISSIVE_POWER * (1.0 - smoothstep(20.0, 28.0, dist)); // la pierre autour des pixels brillants prend leur couleur
    if (mat == 10050) { // lave : croute sombre en surface, coeur brulant en profondeur
        vec2 pp, pq; plan(plPos + cameraPosition, normalize(plPos - gbufferModelViewInverse[3].xyz), gn, pp, pq); if (abs(gn.y) < 0.5) pp.y += frameTimeCounter * 0.35;
        emis = lave(alb, pp, pq, midT, halfT, max(length(dFdx(pp)), length(dFdy(pp)))) * 1.05 * max(EMISSIVE_POWER, 0.4); alb *= 0.12; n = gn; m.smooth0 = 0.0;
    }
#endif
#ifdef GLOW
    emis = alb * 2.2 * tint.a; 
#endif
    vec3 direct, amb, ln = n;
#if defined TERRAIN && PBR_MODE > 0
    if (relN != vec3(0.0)) ln = nPlat; // la lumiere en raytracing garde la face entiere, sinon elle grouille
#endif
#if defined TERRAIN && defined VOXEL
    if (mat < 10001 || mat > 10005) { vec3 rn = reliefNormal(plPos, gn, relB); if (dot(rn, gn) < 0.99) ln = rn; }
#endif
#if defined TERRAIN && SHADOW_QUALITY == 0 && defined HAS_SUN
    { // sans ombres : le petit cote d'un morceau 3D n'est jamais plus au soleil que la face qui le porte
        vec3 h = step(vec3(0.5005), abs(relB)) * (1.0 - step(vec3(0.5), abs(gn)));
        if (h.x + h.y + h.z > 0.5 && dot(relB, gn) < 0.49 && (mat < 10001 || mat > 10005)) { h = normalize(h * sign(relB)); if (dot(h, lightDirW()) < dot(gn, lightDirW())) gn = n = h; }
    }
#endif
    shade(plPos, n, gn, lm, ao * relief, m.sss, direct, amb); direct *= relSo * mix(1.0, relief, 0.80); // soleil, torche en main et lampe torche entrent moins dans les creux
#if defined RTGI && !defined PARTICLE && !defined WATER && !defined LATE
    vec3 col = alb * direct + emis;
#else
    vec3 col = alb * (direct + amb) + emis;
#endif
#if defined ENTITY || defined HAND || defined BLOCKENT || defined PARTICLE
    if (min(lm.x, lm.y) > 0.97) col = max(col, alb * 0.9); // lumiere forcee au maximum : encre lumineuse, interfaces et modeles de mods
#endif
#ifdef FULLBRIGHT
    col = alb * 1.0 + emis * 0.5;
#endif
#if defined IRIS_INLINE_GLINT && (defined ENTITY || defined HAND)
    if (mc_hasGlint()) { vec3 gl0 = mc_sampleGlint(), k0 = toSrgb(min(col + alb * 0.20, vec3(1.0))); col += (toLinear(k0 + gl0 * gl0) - toLinear(k0)) * 1.25; } // objets enchantes (Minecraft 26.3)
#endif
#ifdef TERRAIN
    col = helpers(col, plPos + cameraPosition, gn, lm, dist);
#endif
    float a = 1.0;
#if defined PARTICLE || defined ENTITY || defined HAND || defined BLOCKENT
    a = tex.a * tint.a;
#endif
#ifdef PARTICLE
    col = mix(col, col * 1.4, 0.0);
#endif
#if defined BLOCKENT
    // portail de l'End : reconnu par son bloc, ou par la couleur fixe que lui donnent Iris et OptiFine
    if (mat == 10070 || all(lessThan(abs(tint.rgb - vec3(0.075, 0.15, 0.2)), vec3(0.004)))) {
        vec2 pp, pq; plan(plPos + cameraPosition, normalize(plPos - gbufferModelViewInverse[3].xyz), gn, pp, pq);
        col = portailEnd(pp, pq, max(length(dFdx(pp)), length(dFdy(pp)))) * max(EMISSIVE_POWER, 0.4); a = 1.0; alb = vec3(0.0); m.smooth0 = 0.0; m.emit = 1.0;
    }
#endif
#if defined NETHER && !defined GBUF
    col = brumeNether(col, plPos, netherBrume(normalize(plPos + 1e-4), 0.5)); // brume simple des presets legers
#endif
    o0 = vec4(col, a);
#if defined GBUF && (defined PARTICLE || defined LATE)
    o2 = vec4(0.0, 0.0, 0.0, a); // efface le materiau cache derriere (melange fait par shaders.properties)
#elif defined GBUF
  #if defined ENTITY || defined BLOCKENT
    float flagV = m.emit > 0.2 ? F_EMIT : F_ENT;
  #else
    float flagV = m.emit > 0.2 ? F_EMIT : F_GEN;
  #endif
  #ifdef HAND
    flagV = F_HAND;
  #endif
    o1 = vec4(octEnc(ln), pack8(vec2(m.smooth0, m.f0)), pack8(lm * vec2(1.0, 1.0)));
    o2 = vec4(sqrt(sat(luma(alb)) > 0.0 ? alb * relief : vec3(0.0)), flagV);
#endif
}
#endif
