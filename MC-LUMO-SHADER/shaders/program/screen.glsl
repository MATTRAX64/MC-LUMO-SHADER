// toutes les passes plein ecran, choisies par PASS_*
#include "/lib/common.glsl"
#include "/lib/sky.glsl"
#ifdef VSH
out vec2 uv; flat out vec3 sunC, ambC;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy; gl_Position = ftransform();
    lightColors(sunC, ambC);
}
#endif
#ifdef FSH
in vec2 uv; flat in vec3 sunC, ambC;
#define PLEIN_ECRAN
#include "/lib/screen.glsl"
#if defined DH_PONT && (defined PASS_COMBINE || defined PASS_REFLECT || defined COUCHES_FIN)
#include "/lib/pont.glsl"
#endif

// passes de raytracing sur un mod qui ne sait pas les desactiver : elles ne font rien
#if defined LUEUR && defined PASS_GI
#include "/program/lueur.glsl"
#elif !defined RTGI && (defined PASS_GI || defined PASS_ATROUS1 || defined PASS_ATROUS2)
/* DRAWBUFFERS:6 */
layout(location = 0) out vec4 o0;
void main() { o0 = vec4(0.0); }
#else
// ---------- lancer de rayons : lumiere indirecte ----------
// memoire de lumiere : nombre d'images + 64 * numero de face (7 = main du joueur)
float faceId(vec3 n, bool hand) { if (hand) return 7.0; vec3 a = abs(n); return a.x > a.y && a.x > a.z ? (n.x > 0.0 ? 1.0 : 2.0) : (a.y > a.z ? (n.y > 0.0 ? 3.0 : 4.0) : (n.z > 0.0 ? 5.0 : 6.0)); }
#ifdef PASS_GI
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
/* DRAWBUFFERS:47 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1;
void main() {
    ivec2 fp = min(ivec2(gl_FragCoord.xy) * GI_RES + ivec2(GI_RES / 2), ivec2(viewWidth, viewHeight) - 1);
    vec2 fuv = (vec2(fp) + 0.5) * pixel();
    float d = texelFetch(depthtex0, fp, 0).x;
    o0 = vec4(0.0); o1 = vec4(0.0);
    if (d >= 1.0) return;
    vec3 v = viewFrom(fuv, d), pl = viewToPlayer(v);
    vec4 g = texelFetch(colortex1, fp, 0); vec3 n = octDec(g.xy); vec2 lm = unpack8(g.w);
    vec3 vp = toVoxel(pl) + n * 0.025, dn = n; vec3 L = vec3(0.0); if (inVoxel(vp)) openCell(vp, dn); float cnt = 1.0, lampe = inVoxel(vp) ? floodWave(vp) : 0.0;
    if (inVoxel(vp)) {
        float sv = pow(smoothstep(0.02, 0.9, lm.y), 1.6); // au fond d'une grotte le jour n'arrive presque plus
        for (int i = 0; i < GI_RAYS; i++) {
            float fr = float((frameCounter & 1023) * GI_RAYS + i);
            vec2 r = fract(vec2(hash12(gl_FragCoord.xy + 0.5), hash12(gl_FragCoord.yx + 91.7)) + fr * vec2(0.754877666, 0.569840291));
            vec3 rd = cosineDir(n, r);
            Hit h = traceVoxel(vp, rd, float(GI_DIST), GI_DIST * 2, false);
            vec3 c;
            if (h.ok) c = shadeHit(h, sunC, ambC, true);
            else {
  #ifdef OVERWORLD
                c = (skyBase(vec3(rd.x, abs(rd.y), rd.z)) * 0.72 + ambC * 0.72) * sv;
  #else
                c = ambC;
  #endif
            }
            L += min(c, vec3(7.0));
        }
        L *= GI_POWER / float(GI_RAYS);
#ifdef NEE
        vec4 rn = fract(vec4(hash12(gl_FragCoord.xy + 13.1), hash12(gl_FragCoord.xy + 47.7), hash12(gl_FragCoord.yx + 5.3), hash12(gl_FragCoord.yx + 71.9)) + float(frameCounter & 1023) * vec4(0.754877666, 0.569840291, 0.618033989, 0.445041868));
        vec3 tl = torchLight(vp, n, rn);
  #if TORCH_SHADOWS == 3
        tl = (tl + torchLight(vp, n, fract(rn + vec4(0.5, 0.31, 0.77, 0.13)))) * 0.5;
  #endif
        L += min(tl, vec3(12.0));
        L += floodCurve(floodRaw(vp + dn * 0.55)) * BLOCKLIGHT_POWER * (TORCH_SHADOWS == 1 ? 0.28 : 0.12);
#else
        L += floodCurve(floodRaw(vp + dn * 0.55)) * BLOCKLIGHT_POWER * 0.5;
#endif
        L = mix(ambientLight(pl, n, lm, ambC) - minAmbient() * 0.9, L, voxelFade(vp));
    } else { L = ambientLight(pl, n, lm, ambC) - minAmbient() * 0.9; cnt = 30.0; }
    L = max(L, vec3(0.0));
    float z = -v.z;
    vec3 pp = pl + cameraPosition - previousCameraPosition;
    vec3 pv = mat3(gbufferPreviousModelView) * pp + gbufferPreviousModelView[3].xyz;
    vec4 pc = gbufferPreviousProjection * vec4(pv, 1.0); vec2 pu = pc.xy / pc.w * 0.5 + 0.5;
    bool hand = d < 0.56; float fid = faceId(n, hand);
    if (hand) { pu = fuv; pv = v; pc.w = 1.0; } // la main suit l'ecran, pas le monde
    if (pc.w > 0.0 && all(lessThan(abs(pu - 0.5), vec2(0.499)))) {
        vec2 sz = vec2(textureSize(colortex7, 0)); vec2 pq = pu * sz - 0.5; ivec2 b = ivec2(floor(pq)); vec2 f = fract(pq);
        vec3 hs = vec3(0.0); float hw = 0.0, hc = 0.0;
        for (int i = 0; i < 4; i++) {
            ivec2 q = b + ivec2(i & 1, i >> 1); if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, ivec2(sz)))) continue;
            vec2 m = texelFetch(colortex7, q, 0).xy; float mc = mod(m.y, 64.0);
            float w = ((i & 1) == 1 ? f.x : 1.0 - f.x) * ((i >> 1) == 1 ? f.y : 1.0 - f.y);
            if (mc < 0.5 || abs(m.y - mc - fid * 64.0) > 1.0 || abs(m.x + pv.z) > 0.06 * -pv.z + 0.04) continue;
            hs += texelFetch(colortex4, q, 0).rgb * w; hc += mc * w; hw += w;
        }
        if (hw <= 0.02) { // coin ou rebord : cherche la meme face un peu plus loin
            ivec2 ce = ivec2(floor(pq + 0.5));
            for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
                ivec2 q = ce + ivec2(x, y); if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, ivec2(sz)))) continue;
                vec2 m = texelFetch(colortex7, q, 0).xy; float mc = mod(m.y, 64.0);
                if (mc < 0.5 || abs(m.y - mc - fid * 64.0) > 1.0 || abs(m.x + pv.z) > 0.06 * -pv.z + 0.04) continue;
                float w = exp(-0.5 * float(x * x + y * y)); hs += texelFetch(colortex4, q, 0).rgb * w; hc += mc * w; hw += w;
            }
        }
        if (hw > 0.02) { hs /= hw; hc /= hw; if (lampe > 0.5) {
  #ifdef LAMP_FADE
            hc = min(hc, clamp(0.12 / max(frameTime, 0.002), 2.0, 30.0));
  #else
            hc = min(hc, 2.0);
  #endif
        } cnt = floor(min(hc + 1.0, hand ? 20.0 : 36.0) + 0.5); L = mix(hs, L, 1.0 / cnt); }
    }
    if (any(isnan(L)) || any(isinf(L))) L = vec3(0.0);
    o0 = vec4(L, cnt); o1 = vec4(z, cnt + 64.0 * fid, 0.0, 0.0);
}
#endif

// ---------- debruitage a trous ----------
#if defined PASS_ATROUS1 || defined PASS_ATROUS2
/* DRAWBUFFERS:6 */
layout(location = 0) out vec4 o0;
#ifdef PASS_ATROUS1
#define SRC colortex4
#define STEPW 1
#else
#define SRC colortex6
#define STEPW GI_DENOISE
#endif
void main() {
    ivec2 p = ivec2(gl_FragCoord.xy), sz = textureSize(colortex7, 0);
    vec4 c = texelFetch(SRC, p, 0); vec2 m = texelFetch(colortex7, p, 0).xy; m.y = mod(m.y, 64.0);
    if (m.y < 0.5) { o0 = c; return; }
    vec3 n = octDec(texelFetch(colortex1, min(p * GI_RES + GI_RES / 2, ivec2(viewWidth, viewHeight) - 1), 0).xy);
    int st = STEPW + (m.y < 6.0 ? 1 : 0);
    vec3 s = c.rgb * 0.36; float w = 0.36; float lc = luma(c.rgb);
    for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
        if (x == 0 && y == 0) continue;
        ivec2 q = p + ivec2(x, y) * st; if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, sz))) continue;
        float z = texelFetch(colortex7, q, 0).x; if (z <= 0.0) continue;
        vec3 qn = octDec(texelFetch(colortex1, min(q * GI_RES + GI_RES / 2, ivec2(viewWidth, viewHeight) - 1), 0).xy);
        vec3 qc = texelFetch(SRC, q, 0).rgb;
        float k = exp(-0.35 * float(x * x + y * y)) + 0.05;
        k *= pow(sat(dot(n, qn)), 24.0) * exp(-abs(z - m.x) / (0.02 * m.x * float(st) + 0.03));
        k *= exp(-abs(luma(qc) - lc) / (0.35 * lc + 0.06 + 1.5 / m.y));
        s += qc * k; w += k;
    }
    o0 = vec4(s / w, c.a);
}
#endif

#endif
// ---------- assemblage : ciel, lumiere indirecte, occlusion, contours ----------
#ifdef PASS_COMBINE
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
float ssao(vec3 v, vec3 n, float dit) {
#if AO_MODE == 2
    const int N = 14;
#else
    const int N = 7;
#endif
    float o = 0.0, rad = 0.9;
    for (int i = 0; i < N; i++) {
        float a = (float(i) + dit) * 2.3999632, h = fract(dit * 7.13 + float(i) * 0.618034);
        vec3 s = basis(n) * vec3(cos(a) * sqrt(1.0 - h * h), sin(a) * sqrt(1.0 - h * h), h * 0.95 + 0.05);
        vec3 p = v + n * 0.02 + s * rad * (float(i) + 0.6) / float(N);
        vec3 q = projDiv(gbufferProjection, p) * 0.5 + 0.5;
        if (any(greaterThan(abs(q.xy - 0.5), vec2(0.5)))) continue;
        float z = linDepth(texture(depthtex0, q.xy).x), dz = -p.z - z;
        if (dz > 0.015) o += smoothstep(1.6, 0.4, dz / rad);
    }
    return 1.0 - o / float(N);
}
void main() {
    ivec2 px = ivec2(gl_FragCoord.xy); vec3 v; float d;
    bool geo = scenePos(px, uv, false, v, d);
    vec3 c = texelFetch(colortex0, px, 0).rgb; vec3 pl = viewToPlayer(v);
    float dit = dither(gl_FragCoord.xy);
  #ifdef DH_PONT
    vec4 loin = vec4(0.0); // terrain de Distant Horizons : son bord est fondu avec le ciel
    if (geo && d >= 1.0) { loin = pontTerrain(uv, v, sunC, ambC); if (loin.a > 0.99) { o0 = vec4(loin.rgb, 1.0); return; } geo = false; }
  #endif
    if (!geo) {
        vec3 dir = normalize(pl);
  #ifndef NETHER
        vec3 sk = skyBase(dir);
    #ifdef OVERWORLD
        sk += stars(normalize(dir)) * smoothstep(0.02, -0.14, sunDirW().y) * (1.0 - rainStrength) * sat(dir.y * 5.0) * vec3(0.75, 0.85, 1.0) * 0.9 * horrorDim();
        c = (max(c, soleil(dir, 0.02))) * smoothstep(-0.06, 0.02, dir.y) * horrorDim() + sk;
        vec4 cl = blockClouds(cameraPosition, dir, 1e5, dit, sunC, ambC);
        c = mix(c, mix(cl.rgb, sk, 0.15), cl.a);
    #else
        c = c + endSky(dir);
    #endif
  #else
        c = netherSky(dir);
  #endif
  #ifdef DH_PONT
        c = mix(c, loin.rgb, loin.a);
  #endif
        o0 = vec4(c, 1.0); return;
    }
#ifdef GBUF
    vec4 g = texelFetch(colortex1, px, 0), a = texelFetch(colortex2, px, 0); vec3 alb = a.rgb * a.rgb; int fl = flagOf(a.a);
    vec3 n = octDec(g.xy); vec2 lm = unpack8(g.w); bool hand = d < 0.56;
    float ao = 1.0;
  #if AO_MODE > 0
    if (!hand && -v.z < 90.0 && fl > 0) { ao = ssao(v, mat3(gbufferModelView) * n, dit); ao = mix(ao, 1.0, smoothstep(50.0, 90.0, -v.z)); }
  #endif
  #ifdef RTGI
    if (fl > 0 && d < 1.0) {
        vec3 irr = vec3(0.0); float w = 0.0; vec2 q = vec2(px) / float(GI_RES) - 0.5 + 0.5 / float(GI_RES); ivec2 b = ivec2(floor(q)); vec2 f = fract(q); ivec2 sz = textureSize(colortex7, 0) - 1; float z = -v.z;
        for (int i = 0; i < 4; i++) {
            ivec2 k = clamp(b + ivec2(i & 1, i >> 1), ivec2(0), sz); float kz = texelFetch(colortex7, k, 0).x; if (kz <= 0.0) continue;
            vec3 kn = octDec(texelFetch(colortex1, min(k * GI_RES + GI_RES / 2, ivec2(viewWidth, viewHeight) - 1), 0).xy);
            float kw = (((i & 1) == 1 ? f.x : 1.0 - f.x) * ((i >> 1) == 1 ? f.y : 1.0 - f.y) + 0.01) * (pow(sat(dot(kn, n)), 12.0) + 1e-3) * (exp(-abs(kz - z) / (0.02 * z + 0.05)) + 1e-4);
    #if GI_DENOISE > 0
            irr += texelFetch(colortex6, k, 0).rgb * kw; 
    #else
            irr += texelFetch(colortex4, k, 0).rgb * kw;
    #endif
            w += kw;
        }
        irr = w > 0.0 ? irr / w : vec3(0.0);
        irr += minAmbient() * 0.9;
        c += alb * irr * mix(1.0, ao, 0.75) * (hand ? 0.9 : 1.0);
        ao = mix(1.0, ao, 0.2);
    }
  #endif
    c *= fl == 5 ? 1.0 : mix(1.0, ao, 0.8);
  #if CONTACT_SHADOWS > 0 && defined HAS_SUN
    vec3 lv = normalize(shadowLightPosition); float nlc = dot(mat3(gbufferModelView) * n, lv);
    if (!hand && fl == 1 && nlc > 0.05 && lm.y > 0.5 && -v.z < 160.0) {
        float len = (0.12 + 0.02 * -v.z) * (CONTACT_SHADOWS == 2 ? 1.6 : 1.0), oc = 0.0;
        // un sol vu en rasant change de distance d'un pixel au suivant : la marge suit cette pente, sinon le sol se fait de l'ombre tout seul (points qui clignotent au loin)
        vec4 vo = vec4(linDepth(texelFetchOffset(depthtex0, px, 0, ivec2(1, 0)).x), linDepth(texelFetchOffset(depthtex0, px, 0, ivec2(-1, 0)).x), linDepth(texelFetchOffset(depthtex0, px, 0, ivec2(0, 1)).x), linDepth(texelFetchOffset(depthtex0, px, 0, ivec2(0, -1)).x));
        vo = abs(vo + v.z); float marge = 0.012 + min(vo.x, vo.y) + min(vo.z, vo.w);
        for (int i = 0; i < 10; i++) {
            vec3 p = v + lv * len * (float(i) + dit) / 10.0 + mat3(gbufferModelView) * n * 0.01; vec3 q = projDiv(gbufferProjection, p) * 0.5 + 0.5;
    #if AA_MODE == 2
            q.xy += taaJitter() * 0.5; // l'image du lissage est decalee d'un demi-pixel : on lit au meme endroit
    #endif
            float z = linDepth(texture(depthtex0, q.xy).x), dz = -p.z - z; if (dz > marge && dz < len * 0.8 + marge) { oc = 1.0; break; }
        }
        c *= 1.0 - oc * 0.45 * smoothstep(0.05, 0.3, nlc);
    }
  #endif
  #if OUTLINE > 0
    vec2 px1 = pixel(); float z0 = linDepth(d), e = 0.0;
    vec2 ofs[4] = vec2[4](vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1));
    for (int i = 0; i < 4; i++) { ivec2 q = px + ivec2(ofs[i]); float z = linDepth(texelFetch(depthtex0, q, 0).x); vec3 qn = octDec(texelFetch(colortex1, q, 0).xy);
        e = max(e, max(smoothstep(0.02, 0.05, (z - z0) / z0), step(dot(qn, n), 0.6) * step(z0, z + 0.05 * z0))); }
    e *= (hand ? 0.0 : 1.0) * (1.0 - smoothstep(48.0, 96.0, z0));
    #if OUTLINE == 1
    c *= 1.0 - 0.85 * e;
    #else
    c = mix(c, c * 1.9 + 0.02, e);
    #endif
  #endif
#endif
    o0 = vec4(c, 1.0);
}
#endif

// ---------- reflets des blocs + brouillard ----------
#ifdef PASS_REFLECT
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
#include "/lib/reflect.glsl"
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
void main() {
    ivec2 px = ivec2(gl_FragCoord.xy); vec3 v; float d;
    bool geo = scenePos(px, uv, false, v, d);
    vec3 c = texelFetch(colortex0, px, 0).rgb;
    if (!geo) { o0 = vec4(c, 1.0); return; }
    vec3 pl = viewToPlayer(v);
#if defined DH_PONT && REFLECT > 0 && !defined FULLBRIGHT
    if (d >= 1.0 && isEyeInWater == 0 && pontEau(uv)) { // mer et lacs lointains : meme reflet que l'eau proche
        vec3 vd = normalize(pl - gbufferModelViewInverse[3].xyz), n = pontVague(pl); float dit = dither(gl_FragCoord.xy), F = 0.06 + 0.94 * pow(1.0 - sat(-dot(n, vd)), 4.0);
        vec2 rnd = fract(vec2(hash12(gl_FragCoord.xy), hash12(gl_FragCoord.yx + 37.0)) + grainT() * vec2(0.754877666, 0.569840291));
        c = mix(c, reflectColor(v, pl, n, 0.95, 1.0, dit, rnd, sunC, ambC), sat(F * REFLECT_POWER));
  #ifdef HAS_SUN
        float sp = eclat(n, vd, lightDirW(), 0.93, 0.45); if (sp > 0.002) c += sunC * min(sp, 22.0) * F;
  #endif
    }
#endif
#if REFLECT > 0 && !defined FULLBRIGHT
    vec4 g = texelFetch(colortex1, px, 0), a = texelFetch(colortex2, px, 0); vec2 sf = unpack8(g.z); float sm = sf.x;
    float k = smoothstep(0.30, 0.68, sm);
    bool main0 = d < 0.56 && flagOf(a.a) == 4;
    if (flagOf(a.a) > 0 && k > 0.0 && (d > 0.56 || main0)) {
        sansMoi = main0; // l'objet est colle a la camera : il ne montre pas l'interieur de ta tete
        vec3 n = octDec(g.xy), alb = a.rgb * a.rgb; vec2 lm = unpack8(g.w); bool metal = sf.y > 0.88;
        vec3 vd = normalize(pl - gbufferModelViewInverse[3].xyz);
        vec3 f0 = metal ? mix(alb, vec3(luma(alb)), 0.1) : vec3(sf.y);
        vec3 F = fresnel(f0, max(dot(n, -vd), 0.0)); if (!metal) F *= sq(sm);
        float dit = dither(gl_FragCoord.xy);
        vec2 rnd = fract(vec2(hash12(gl_FragCoord.xy), hash12(gl_FragCoord.yx + 37.0)) + grainT() * vec2(0.754877666, 0.569840291));
        if (!metal) nuageK = 0.25;
        vec3 r = reflectColor(v, pl, n, sm, lm.y, dit, rnd, sunC, ambC) + minAmbient() * 0.15;
        float mi = metal ? 0.667 : 1.0; // metal : miroir 1,5 fois plus discret, la texture du bloc reste visible
  #ifdef OVERWORLD
        if (metal && !main0) mi = mix(mi, 0.90, wetness * smoothstep(0.84, 0.94, lm.y)); // mouille : le miroir ressort plus
  #endif
        vec3 w = min(F * k * REFLECT_POWER, vec3(1.0)) * mi;
        c = c * (metal ? vec3(1.0 - (main0 ? 0.48 : 0.70) * k * min(REFLECT_POWER, 1.0)) : 1.0 - w) + r * w;
  #ifdef HAS_SUN
        vec3 l = lightDirW(); float sp = eclat(n, vd, l, sm, 0.12 + 2.0 * (1.0 - sm));
        if (sp > 0.002 && lm.y > 0.05) c += sunC * min(sp, 14.0) * F * k * shadowHard(pl + n * 0.10) * smoothstep(0.7, 0.95, lm.y);
  #endif
    }
#endif
    c = applyFog(c, pl, float(eyeBrightnessSmooth.y) / 240.0);
    if (isEyeInWater != 1) c = eyeFog(c, length(pl), ambC);
    o0 = vec4(max(c, vec3(0.0)), 1.0);
}
#endif

// ---------- eau, verre, rayons de lumiere ----------
#ifdef PASS_WATER
#include "/lib/shadow.glsl"
#include "/lib/light.glsl"
#include "/lib/fog.glsl"
#include "/lib/reflect.glsl"
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
vec3 volumetric(vec3 pl, float dit) {
    float len = min(length(pl), min(shadowDistance, far)); vec3 dir = normalize(pl);
#if VL_MODE == 2
    const int N = 9;
#else
    const int N = 8;
#endif
    vec3 acc = vec3(0.0); float ds = len / float(N);
    float eye = float(eyeBrightnessSmooth.y) / 240.0;
    bool wet = isEyeInWater == 1; float prof = (1.0 - eye) * 15.0; // la lumiere du ciel perd 1 niveau par bloc d'eau
    float dens = (wet ? 0.016 : 0.0014 + 0.006 * rainStrength) * VL_POWER;
#ifdef HORROR
    dens *= 2.2;
#endif
#ifdef HAS_SUN
    vec3 l = lightDirW(); float mu = dot(dir, l); float ph = 0.10 + 0.50 * pow(sat(mu), 6.0) + 1.0 * pow(sat(mu), 40.0);
    float lowS = 1.0 + 3.0 * sat(1.0 - abs(l.y) * 2.2);
    if (wet) { ph = 0.22 + 0.30 * pow(sat(mu), 4.0) + 0.25 * pow(sat(mu), 24.0); lowS = 1.0; }
#endif
    float at = 1.0, atk = exp(-ds * dens * 0.8);
    for (int i = 0; i < N; i++) {
        vec3 p = dir * (float(i) + dit) * ds; vec3 s = vec3(0.0);
#if defined HAS_SUN && SHADOW_QUALITY > 0
        vec3 ps = p, wk = vec3(1.0);
        // bord des ombres adouci avec la distance : pas de ligne nette dans l'air
        float an = (float(i) + dit) * 2.3999632, ra = (wet ? 1.4 : 0.25 + 0.035 * length(p)) * sqrt(fract(dit * 5.3 + float(i) * 0.618034)); ps += vec3(cos(an) * ra, 0.0, sin(an) * ra);
        if (wet) { // rayons doux, colores et affaiblis par l'eau traversee, decoupes par les vagues
            float ly = max(l.y, 0.35), h = max(prof - p.y, 0.0); vec2 sw = (p + cameraPosition).xz + l.xz / ly * h;
            float w = vnoise(sw * 0.55 + frameTimeCounter * 0.35) * 0.6 + vnoise(sw * 1.3 - frameTimeCounter * 0.45) * 0.4;
            wk = vec3(0.30, 0.82, 1.0) * exp(-vec3(0.16, 0.045, 0.030) * (length(p) + h / ly) / WATER_CLARITY) * (0.25 + 1.6 * smoothstep(0.35, 0.75, w));
        }
        vec3 q = distortShadow(shadowSpace(ps)) * 0.5 + 0.5; q.z -= 0.0003;
        float a = step(q.z, texture(shadowtex1, q.xy).x);
        if (a > 0.5) { s += sunC * wk * ph * lowS * dens * mix(1.0, 0.35, smoothstep(0.0, 1.0, eye) * smoothstep(0.45, -0.45, mu)); }
#endif
#ifdef VOXEL
        vec3 vp = toVoxel(p); if (inVoxel(vp)) s += floodCurve(floodRaw(vp)) * 0.0065 * VL_POWER * (isEyeInWater == 1 ? 3.0 : 1.0) * mix(1.0, 0.3, eye);
#endif
#if FLASHLIGHT > 0
        s += flashlight(p, vec3(0.0)) * 0.0022 * VL_POWER;
#endif
        acc += s * at; at *= atk;
    }
    return acc * ds;
}
void main() {
    ivec2 px = ivec2(gl_FragCoord.xy); vec3 v; float d;
    bool geo = scenePos(px, uv, false, v, d);
    vec3 c = texelFetch(colortex0, px, 0).rgb, pl = viewToPlayer(v); float dit = dither(gl_FragCoord.xy);
#ifdef GBUF
    vec4 a = texelFetch(colortex2, px, 0); int fl = flagOf(a.a);
    float d1 = texelFetch(depthtex1, px, 0).x;
    if ((fl == 2 || fl == 3) && geo) {
        vec4 g = texelFetch(colortex1, px, 0); vec3 n = octDec(g.xy); vec2 lm = unpack8(g.w); float sm = unpack8(g.z).x;
        vec3 vd = normalize(pl - gbufferModelViewInverse[3].xyz); float z0 = -v.z;
        if (fl == 2 && isEyeInWater != 1) {
            vec2 off = (mat3(gbufferModelView) * n).xy - (mat3(gbufferModelView) * vec3(0.0, 1.0, 0.0)).xy;
            if (abs(n.y) < 0.5) off *= 0.0;
            // peu de deformation quand la surface touche presque l'oeil ou quand le fond est tout pres
            vec3 vs; float ds; float thS = scenePos(px, uv, true, vs, ds) ? max(-vs.z - z0, 0.0) : 8.0;
            off *= mix(0.10, 1.0, smoothstep(0.4, 6.0, z0)) * sat(thS * 0.6);
            off *= 0.12 / (1.0 + z0 * 0.35); vec2 bord = min(uv, 1.0 - uv) / max(abs(off), vec2(1e-5)); off *= sat(min(bord.x, bord.y) * 0.5);
            vec2 ru = uv; ivec2 rp = px;
            // si le decalage tombe sur la berge ou un objet devant l'eau, on le reduit peu a peu au lieu de le couper net
            for (int i = 0; i < 4; i++) { vec2 q = clamp(uv + off, vec2(0.001), vec2(0.999)); ivec2 qp = ivec2(q * vec2(viewWidth, viewHeight)); if (texelFetch(depthtex1, qp, 0).x >= d) { ru = q; rp = qp; break; } off *= 0.5; }
            vec3 v1; float dd; bool g1 = scenePos(rp, ru, true, v1, dd);
            float th = g1 ? max(length(v1) - length(v), 0.0) : 40.0;
            c = texelFetch(colortex0, rp, 0).rgb;
            vec3 tintW = mix(a.rgb * a.rgb, vec3(0.02, 0.10, 0.20), 0.55);
            c *= exp(-vec3(0.34, 0.085, 0.055) * th / WATER_CLARITY);
            vec3 sc = tintW * (ambC * lm.y + sunC * 0.12 * lm.y + minAmbient() * 0.5);
            c = mix(sc * 0.75, c, exp(-th * 0.13 / WATER_CLARITY));
        }
  #ifdef EAU_DERRIERE
        float ew = texelFetch(colortex8, px, 0).x;
        if (fl == 3 && sm > 0.3 && isEyeInWater != 1 && ew > length(pl) + 0.02) { // de l'eau derriere la vitre : meme bleu, meme profondeur et meme ciel que l'eau vue sans vitre
            vec3 v1; float dd, th = scenePos(px, uv, true, v1, dd) ? max(length(v1) - ew, 0.0) : 40.0; vec3 tv = mix(vec3(1.0), a.rgb * a.rgb, 0.65), wd = normalize(pl);
            vec3 e = c * exp(-vec3(0.34, 0.085, 0.055) * th / WATER_CLARITY), sc = vec3(0.035, 0.105, 0.215) * tv * (ambC * lm.y + sunC * 0.12 * lm.y + minAmbient() * 0.5);
            e = mix(sc * 0.75, e, exp(-th * 0.13 / WATER_CLARITY)); float fw = 0.06 + 0.94 * pow(1.0 - min(abs(wd.y), 1.0), 4.0);
    #if REFLECT > 0 && defined OVERWORLD
            e = mix(e, skyBase(vec3(wd.x, abs(wd.y), wd.z)) * tv * sq(lm.y), fw * 0.8);
    #endif
            c = mix(c, e, sm > 0.90 ? 0.72 : 0.28); // la glace et le slime sont plus opaques que le verre
        }
  #endif
  #if REFLECT > 0 && !defined FULLBRIGHT
        if (sm > 0.3) {
            vec3 nn = dot(n, vd) > 0.0 ? -n : n; float co = sat(dot(nn, -vd));
            float F = 0.02 + 0.98 * pow(1.0 - co, 5.0); if (fl == 2) F = isEyeInWater == 1 ? smoothstep(0.75, 0.55, co) : 0.06 + 0.94 * pow(1.0 - co, 4.0); if (fl == 3) F = min(F * sq(sm) + (abs(sm - 0.86) < 0.01 ? 0.16 : 0.02), 0.75); // la glace renvoie plus que le verre
            vec2 rnd = fract(vec2(hash12(gl_FragCoord.xy), hash12(gl_FragCoord.yx + 37.0)) + grainT() * vec2(0.754877666, 0.569840291));
            if (fl == 3) nuageK = REFLECT == 3 ? 0.50 : 0.25;
            vec3 r = reflectColor(v, pl, nn, sm, lm.y, dit, rnd, sunC, ambC);
            if (fl == 2) F = max(F, vuJoueur > 0.5 ? 0.42 : 0.05); // ton reflet reste visible en regardant vers le bas
            c = mix(c, r, sat(F * REFLECT_POWER));
    #ifdef HAS_SUN
            float sp = eclat(nn, vd, lightDirW(), min(sm, 0.93), 0.45); if (sp > 0.002 && lm.y > 0.5) c += sunC * min(sp, 22.0) * F * shadowHard(pl + nn * 0.1);
    #endif
        }
  #endif
        c = applyFog(c, pl, float(eyeBrightnessSmooth.y) / 240.0);
    }
#endif
    float dl = geo ? length(pl) : far;
    if (isEyeInWater == 1) c = eyeFog(c, dl, ambC);
#if CLOUD_MODE > 0 && defined OVERWORLD
    // nuages devant le relief et l'eau (en altitude ou en vol) : dessines en dernier, ils cachent bien tout ce qui est dessous
    if (geo && d > 0.56 && isEyeInWater == 0 && max(cameraPosition.y, cameraPosition.y + pl.y) > float(CLOUD_HEIGHT)) { vec3 dc = normalize(pl); vec4 cl = blockClouds(cameraPosition, dc, length(pl), dit, sunC, ambC); c = mix(c, mix(cl.rgb, skyBase(dc), 0.15), cl.a); }
#endif
#if VL_MODE > 0
    vec3 vl = volumetric(geo ? pl : normalize(pl) * far, dit);
  #ifdef OVERWORLD
    if (!geo && isEyeInWater == 0) { // le voile de lumiere rendait le ciel gris : bleu loin du soleil, dore autour de lui
        float mu = dot(normalize(pl), lightDirW()); vl *= mix(vec3(1.0), vec3(0.22, 0.42, 1.0), (1.0 - smoothstep(0.55, 0.97, mu)) * (1.0 - rainStrength) * smoothstep(-0.05, 0.20, sunDirW().y));
    }
  #endif
    c += vl;
#endif
    if (any(isnan(c)) || any(isinf(c))) c = vec3(0.0);
    o0 = vec4(max(c, vec3(0.0)), 1.0);
}
#endif

// ---------- lissage temporel ----------
#ifdef PASS_TAA
/* DRAWBUFFERS:03 */
layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1;
vec3 ycc(vec3 c) { c = c / (1.0 + luma(c)); return vec3(dot(c, vec3(0.25, 0.5, 0.25)), dot(c, vec3(0.5, 0.0, -0.5)), dot(c, vec3(-0.25, 0.5, -0.25))); }
vec3 iycc(vec3 y) { vec3 c = vec3(y.x + y.y - y.z, y.x + y.z, y.x - y.y - y.z); c = max(c, vec3(0.0)); return c / max(1.0 - luma(c), 0.02); }
void main() {
    ivec2 px = ivec2(gl_FragCoord.xy), sz = ivec2(viewWidth, viewHeight) - 1; vec3 c0 = texelFetch(colortex0, px, 0).rgb;
    vec3 m1 = vec3(0.0), m2 = vec3(0.0), cc = ycc(c0); float dm = 1.0; ivec2 bp = px;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        ivec2 q = clamp(px + ivec2(x, y), ivec2(0), sz); vec3 s = ycc(texelFetch(colortex0, q, 0).rgb); m1 += s; m2 += s * s;
        float z = texelFetch(depthtex0, q, 0).x; if (z < dm) { dm = z; bp = q; }
    }
    m1 /= 9.0; vec3 sg = sqrt(max(m2 / 9.0 - m1 * m1, vec3(0.0)));
    vec2 buv = (vec2(bp) + 0.5) * pixel(); vec3 v = projDiv(gbufferProjectionInverse, vec3(buv, dm) * 2.0 - 1.0); vec3 pl = viewToPlayer(v);
    vec3 pp = pl + (dm < 1.0 ? cameraPosition - previousCameraPosition : vec3(0.0)); vec4 pc = gbufferPreviousProjection * vec4(mat3(gbufferPreviousModelView) * pp + gbufferPreviousModelView[3].xyz, 1.0);
    vec2 pu = pc.xy / pc.w * 0.5 + 0.5 + (uv - buv); vec3 r = c0;
    if (dm < 0.56) { pu = uv; pc.w = 1.0; } // main : lissee sur place
    if (pc.w > 0.0 && all(lessThan(abs(pu - 0.5), vec2(0.5)))) {
        // historique : filtre Catmull-Rom 5 lectures (image nette)
        vec2 rs = vec2(viewWidth, viewHeight), pq = pu * rs, ct = floor(pq - 0.5) + 0.5, f = pq - ct;
        vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f)), w1 = 1.0 + f * f * (-2.5 + 1.5 * f), w2 = f * (0.5 + f * (2.0 - 1.5 * f)), w3 = f * f * (-0.5 + 0.5 * f), w12 = w1 + w2;
        vec2 t0 = (ct - 1.0) / rs, t3 = (ct + 2.0) / rs, t12 = (ct + w2 / w12) / rs;
        vec4 hh = vec4(texture(colortex3, vec2(t12.x, t0.y)).rgb, 1.0) * (w12.x * w0.y) + vec4(texture(colortex3, vec2(t0.x, t12.y)).rgb, 1.0) * (w0.x * w12.y) + vec4(texture(colortex3, t12).rgb, 1.0) * (w12.x * w12.y) + vec4(texture(colortex3, vec2(t3.x, t12.y)).rgb, 1.0) * (w3.x * w12.y) + vec4(texture(colortex3, vec2(t12.x, t3.y)).rgb, 1.0) * (w12.x * w3.y);
        vec3 h = ycc(max(hh.rgb / hh.a, vec3(0.0))); h = clamp(h, m1 - sg * 1.25, m1 + sg * 1.25);
        float mv = length((pu - uv) * rs); float k = mix(0.93, 0.84, sat(mv * 0.06));
        r = iycc(mix(cc, h, k));
    }
    if (any(isnan(r)) || any(isinf(r))) r = c0;
    o0 = vec4(r, 1.0); o1 = vec4(r, 1.0);
}
#endif

// ---------- halo lumineux ----------
#ifdef PASS_BLOOM
/* DRAWBUFFERS:5 */
layout(location = 0) out vec4 o0;
const bool colortex0MipmapEnabled = true;
vec3 tileB(float l, vec2 o) {
    float s = exp2(l); vec2 c = (uv - o) * s; vec2 p = pixel() * s;
    if (any(lessThan(c, -2.0 * p)) || any(greaterThan(c, 1.0 + 2.0 * p))) return vec3(0.0);
    vec3 a = vec3(0.0); float w = 0.0;
    for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) { float k = exp(-0.32 * float(x * x + y * y)); a += min(textureLod(colortex0, clamp(c + vec2(x, y) * p, vec2(0.0), vec2(1.0)), l).rgb, vec3(40.0)) * k; w += k; }
    return a / w;
}
void main() { o0 = vec4(tileB(2.0, vec2(0.0)) + tileB(3.0, vec2(0.30, 0.0)) + tileB(4.0, vec2(0.30, 0.20)) + tileB(5.0, vec2(0.45, 0.0)) + tileB(6.0, vec2(0.45, 0.10)), 1.0); }
#endif

// ---------- profondeur de champ et flou de mouvement ----------
#ifdef PASS_LENS
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
uniform float centerDepthSmooth;
void main() {
    vec3 c = texelFetch(colortex0, ivec2(gl_FragCoord.xy), 0).rgb; float d = texelFetch(depthtex0, ivec2(gl_FragCoord.xy), 0).x;
#if DOF > 0
    if (d > 0.56) {
        float z = linDepth(d), f = linDepth(centerDepthSmooth); float coc = min(abs(1.0 / f - 1.0 / max(z, 0.1)) * 0.022 * float(DOF), 0.012);
        if (coc > 0.0006) { vec3 a = c; float w = 1.0; float dit = dither(gl_FragCoord.xy);
            for (int i = 0; i < 24; i++) { float t = (float(i) + dit) * 2.3999632, q = sqrt((float(i) + 0.5) / 24.0) * coc; vec2 u = uv + vec2(cos(t) * viewHeight / viewWidth, sin(t)) * q;
                if (linDepth(texture(depthtex0, u).x) > min(z, f) - 0.8) { a += texture(colortex0, u).rgb; w += 1.0; } } c = a / w; }
    }
#endif
#if MOTION_BLUR > 0
    if (d > 0.56) {
        vec3 pl = viewToPlayer(projDiv(gbufferProjectionInverse, vec3(uv, d) * 2.0 - 1.0)) + cameraPosition - previousCameraPosition;
        vec4 pc = gbufferPreviousProjection * vec4(mat3(gbufferPreviousModelView) * pl + gbufferPreviousModelView[3].xyz, 1.0);
        vec2 mv = clamp((uv - (pc.xy / pc.w * 0.5 + 0.5)) * 0.22 * float(MOTION_BLUR), vec2(-0.03), vec2(0.03)); float dit = dither(gl_FragCoord.xy);
        if (length(mv) > 0.0007) { vec3 a = c; for (int i = 0; i < 6; i++) a += texture(colortex0, clamp(uv - mv * (float(i) + dit) / 6.0, vec2(0.0), vec2(1.0))).rgb; c = a / 7.0; }
    }
#endif
    o0 = vec4(c, 1.0);
}
#endif

#if defined PASS_TONE || defined PASS_FINAL
#ifdef COUCHES_FIN
#include "/lib/fog.glsl"
#endif
#if defined COUCHES_FIN && defined OVERWORLD
// preset leger : le ciel du jeu est pale ; on enleve du rouge et du vert la ou il est deja bleu (nuages, pluie et soleil couchant ne changent pas)
vec3 plusBleu(vec3 c) { float k = smoothstep(0.12, 0.50, (c.b - c.r) / max(c.b, 1e-3)); return c * mix(vec3(1.0), vec3(0.46, 0.68, 1.0), k); }
#endif
vec3 image(vec2 u) {
    vec3 c = texture(colortex0, u).rgb;
#ifdef COUCHES_FIN
    vec3 v; float d; bool geo = scenePos(ivec2(u * vec2(viewWidth, viewHeight)), u, false, v, d); vec3 pl = viewToPlayer(v), dir = normalize(pl);
  #ifdef DH_PONT
    if (geo && d >= 1.0) { vec4 loin = pontTerrain(u, v, sunC, ambC); c = mix(c, loin.rgb, loin.a); }
  #endif
  #if defined NETHER && !defined FULL_SKY
    if (isEyeInWater == 0 && !geo) c = netherSky(dir);
  #endif
  #if defined OVERWORLD && !defined FULL_SKY
    if (!geo && isEyeInWater == 0) { vec3 ec = abs(c - fogColor); c = plusBleu(max(ec.r, max(ec.g, ec.b)) < 0.02 ? toLinear(fogColor) : c); }
  #endif
  #ifdef OVERWORLD
    vec3 hori = plusBleu(toLinear(fogColor));
    if (geo && d > 0.56 && isEyeInWater == 0) { // le bord du monde se fond dans l'horizon du jeu
        float fa = portee();
    #if defined DISTANT_HORIZONS || defined DH_PONT
      #ifdef DH_PONT
        if (fa > far)
      #endif
        c = mix(c, hori, 1.0 - exp(-max(length(pl) - far * 0.6, 0.0) * 0.0011 * FOG_POWER * (1.0 + 4.0 * rainStrength))); // brume legere sur le terrain lointain
    #endif
        c = mix(c, hori, pow(sat(length(pl.xz) / fa), 7.0));
    }
    #if CLOUD_MODE > 0
    // en altitude, les nuages passent devant le sol et la mer
    if (d > 0.56 && isEyeInWater == 0 && (cameraPosition.y > float(CLOUD_HEIGHT) || geo && cameraPosition.y + pl.y > float(CLOUD_HEIGHT))) {
        vec3 sunC, ambC; lightColors(sunC, ambC); vec4 cl = blockClouds(cameraPosition, dir, geo ? length(pl) : 1e5, 0.5, sunC, ambC); c = mix(c, cl.rgb, cl.a);
    }
    #endif
  #endif
    if (isEyeInWater > 0 || blindness > 0.0 || darknessFactor > 0.0) { vec3 sunC, ambC; lightColors(sunC, ambC); if (d > 0.56 || isEyeInWater == 0) c = eyeFog(c, geo ? length(pl) : far, ambC); }
#endif
    return c;
}
vec3 bloomAt(float l, vec2 o) { return texture(colortex5, uv / exp2(l) + o).rgb; }
vec3 curve(vec3 x) {
#if LOOK == 0
    return x / pow(1.0 + pow(x, vec3(3.0)), vec3(0.333333)) ;
#elif LOOK == 1
    x *= 1.12; return x / pow(1.0 + pow(x, vec3(1.8)), vec3(0.555556));
#elif LOOK == 2
    x *= 0.98; x = x * (2.35 * x + 0.06) / (x * (2.25 * x + 0.62) + 0.13); return x;
#else
    x *= 0.92; x = x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14); return x;
#endif
}
vec3 grade(vec3 c) {
    float el = float(eyeBrightnessSmooth.y) / 240.0;
#ifndef HORROR
    c *= mix(1.08, 1.0, smoothstep(0.1, 0.8, el));
#endif
#if BLOOM > 0
    vec3 b = bloomAt(2.0, vec2(0.0)) * 0.30 + bloomAt(3.0, vec2(0.30, 0.0)) * 0.25 + bloomAt(4.0, vec2(0.30, 0.20)) * 0.20 + bloomAt(5.0, vec2(0.45, 0.0)) * 0.15 + bloomAt(6.0, vec2(0.45, 0.10)) * 0.10;
    c = mix(c, b, 0.045 * float(BLOOM)) + b * 0.012 * float(BLOOM);
#endif
    c *= EXPOSURE;
    c = curve(max(c, vec3(0.0)));
    c = toSrgb(clamp(c, 0.0, 1.0));
    c = pow(c, vec3(1.0 / GAMMA_ADJ));
    c = c * (1.0 - 0.03 * float(BLACK_LEVEL)) + 0.03 * float(BLACK_LEVEL);
    c += c * c * (1.0 - c * 0.6) * 0.09 * float(HIGHLIGHTS);
    float st = SATURATION, ct = CONTRAST;
#if LOOK == 1
    st *= 1.08;
#elif LOOK == 2
    st *= 1.10;
#elif LOOK == 3
    st *= 0.95; ct *= 1.06; c = mix(c, c * mix(vec3(0.88, 1.0, 1.12), vec3(1.10, 1.0, 0.88), smoothstep(0.2, 0.8, luma(c))), 0.7);
#endif
#ifdef HORROR
    st *= 0.55; c *= vec3(0.96, 1.0, 0.98);
#endif
    c = mix(vec3(luma(c)), c, st);
    c = (c - 0.5) * ct + 0.5;
    c *= vec3(1.0 + 0.035 * float(WARMTH), 1.0, 1.0 - 0.040 * float(WARMTH)) * vec3(TINT_R, TINT_G, TINT_B) * 0.01;
#if VIBRANCE != 0
    float mxc = max(c.r, max(c.g, c.b)), mnc = min(c.r, min(c.g, c.b)); c = mix(vec3(luma(c)), c, 1.0 + 0.14 * float(VIBRANCE) * (1.0 - sat(mxc - mnc)));
#endif
#if HUE != 0
    float ha = radians(float(HUE)); vec3 kx = vec3(0.57735); c = c * cos(ha) + cross(kx, c) * sin(ha) + kx * dot(kx, c) * (1.0 - cos(ha));
#endif
    float lf = luma(c);
#if FILTER == 1
    c = vec3(lf);
#elif FILTER == 2
    c = mix(vec3(lf), vec3(lf) * vec3(1.18, 1.0, 0.76) + vec3(0.03, 0.015, 0.0), 0.92);
#elif FILTER == 3
    c = mix(vec3(lf), c, 1.45); c = (c - 0.5) * 1.08 + 0.52;
#elif FILTER == 4
    c = mix(vec3(lf), c, 0.72) * 0.84 + 0.15;
#elif FILTER == 5
    c = mix(c, vec3(lf) * vec3(1.05, 0.55, 1.35) + vec3(0.05, 0.0, 0.10), 0.42); c = mix(vec3(luma(c)), c, 1.35);
#elif FILTER == 6
    c = mix(c, floor(c * 7.0 + 0.5) / 7.0, 0.85);
#elif FILTER == 7
    c = vec3(0.12, 1.0, 0.25) * pow(sat(lf * 1.7), 0.8);
#endif
    return clamp(c, vec3(0.0), vec3(1.0));
}
#endif
#ifdef PASS_TONE
/* DRAWBUFFERS:0 */
layout(location = 0) out vec4 o0;
void main() { o0 = vec4(grade(image(uv)), 1.0); }
#endif

// presets legers : copie de l'eclairage affiche, pour le fondu de l'image suivante
#ifdef PASS_FONDU
/* DRAWBUFFERS:4 */
layout(location = 0) out vec4 o0;
void main() { o0 = vec4(texelFetch(colortex7, ivec2(gl_FragCoord.xy), 0).xy, 0.0, 1.0); }
#endif

#ifdef PASS_FINAL
layout(location = 0) out vec4 o0;
vec3 src(vec2 u) {
#ifdef SPLIT_TONE
    return texture(colortex0, u).rgb;
#else
    return grade(image(u));
#endif
}
vec3 fxaa(vec2 u) {
    vec2 p = pixel(); vec3 m = src(u); float lm = luma(m), a = luma(src(u + vec2(-1, -1) * p)), b = luma(src(u + vec2(1, -1) * p)), c = luma(src(u + vec2(-1, 1) * p)), d = luma(src(u + vec2(1, 1) * p));
    float mn = min(lm, min(min(a, b), min(c, d))), mx = max(lm, max(max(a, b), max(c, d)));
    if (mx - mn < max(0.04, mx * 0.10)) return m;
    vec2 dir = vec2(-((a + b) - (c + d)), (a + c) - (b + d)); float rd = max((a + b + c + d) * 0.03125, 0.0078125);
    dir = clamp(dir / (min(abs(dir.x), abs(dir.y)) + rd), vec2(-8.0), vec2(8.0)) * p;
    vec3 A = 0.5 * (src(u + dir * (1.0 / 3.0 - 0.5)) + src(u + dir * (2.0 / 3.0 - 0.5))), B = A * 0.5 + 0.25 * (src(u - dir * 0.5) + src(u + dir * 0.5));
    float lb = luma(B); return lb < mn || lb > mx ? A : B;
}
void main() {
    vec2 u = uv; float t = frameTimeCounter;
#ifdef VHS
    float ln = floor(u.y * 240.0);
    float jt = (hash12(vec2(ln, floor(t * 30.0))) - 0.5) * 0.0011 + 0.0045 * smoothstep(0.985, 1.0, sin(u.y * 3.0 + t * 0.9)) * (hash12(vec2(ln, t)) - 0.3);
    jt += step(u.y, 0.028) * 0.03 * (hash12(vec2(ln, floor(t * 20.0))) - 0.2);
    u.x += jt * VHS_POWER; u = clamp(u, vec2(0.0), vec2(1.0));
#endif
#if AA_MODE == 1
    vec3 c = fxaa(u);
#else
    vec3 c = src(u);
#endif
#if CHROMA > 0
    vec2 cd = (u - 0.5) * dot(u - 0.5, u - 0.5) * 0.010 * float(CHROMA); c.r = src(u + cd).r; c.b = src(u - cd).b;
#endif
#if SHARPEN > 0
    vec2 p = pixel(); vec3 nb = src(u + vec2(p.x, 0.0)) + src(u - vec2(p.x, 0.0)) + src(u + vec2(0.0, p.y)) + src(u - vec2(0.0, p.y));
    vec3 hp = clamp(c - nb * 0.25, vec3(-0.08), vec3(0.08)); c += hp * 0.14 * float(SHARPEN);
#endif
#ifdef VHS
    vec2 q = pixel(); vec3 bl = vec3(0.0); for (int i = -3; i <= 3; i++) bl += src(u + vec2(float(i) * 2.2 + 3.0, 0.0) * q * VHS_POWER); bl /= 7.0;
    float ly = luma(c); vec3 yc = ly + (bl - luma(bl)) * 0.92; c = mix(c, yc, sat(0.85 * VHS_POWER));
    c = mix(c, c * vec3(1.04, 1.0, 0.93) + vec3(0.018, 0.014, 0.024), sat(VHS_POWER));
    c *= 1.0 - 0.05 * VHS_POWER * (0.5 + 0.5 * sin(u.y * 1508.0)); c += (hash12(floor(u * vec2(320.0, 240.0)) + fract(t) * 917.0) - 0.5) * 0.075 * VHS_POWER;
    c += step(0.9985, hash12(vec2(ln, floor(t * 24.0)))) * step(0.72, hash12(vec2(floor(u.x * 40.0), ln + t))) * 0.35 * VHS_POWER;
#endif
    float gr = float(GRAIN) * 0.016, vg = float(VIGNETTE) * 0.16;
#ifdef HORROR
    gr += 0.035; vg += 0.45 + 0.08 * sin(t * 1.3);
#endif
    if (gr > 0.0) c += (hash12(gl_FragCoord.xy + fract(t * 7.13) * 631.0) - 0.5) * gr * (1.0 - 0.5 * luma(c));
    vec2 vc = (uv - 0.5) * vec2(1.05, 1.0); c *= 1.0 - vg * smoothstep(0.10, 0.55, dot(vc, vc) * 1.35);
    c += (ign(gl_FragCoord.xy) - 0.5) / 255.0;
    o0 = vec4(c, 1.0);
}
#endif
#endif
