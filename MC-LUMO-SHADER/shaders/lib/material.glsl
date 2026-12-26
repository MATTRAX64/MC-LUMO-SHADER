// materiaux : lisse, F0 (>= 0.9 = metal), emission, sous-surface
// part brillante d'un pixel de minerai
float brille(int id, vec3 t) {
    if (id == 10054 || id == 10084) return smoothstep(0.35, 0.8, t.r - 0.6 * t.g);
    float mx = max(t.r, max(t.g, t.b)); return id == 10088 ? smoothstep(0.62, 0.80, mx) : smoothstep(0.10, 0.26, mx - min(t.r, min(t.g, t.b)));
}
struct Mat { float smooth0; float f0; float emit; float sss; };
Mat autoMaterial(int id, vec3 tx, float lum) {
    Mat m; m.smooth0 = 0.04 + 0.16 * sq(lum); m.f0 = 0.04; m.emit = 0.0; m.sss = 0.0;
    if (id == 10001 || id == 10002) { m.sss = 0.75; m.smooth0 = 0.10; }
    else if (id == 10004 || id == 10005) { m.sss = id == 10005 ? 0.75 : 0.45; m.smooth0 = 0.10; }
    else if (id == 10003) { m.sss = 0.55; m.smooth0 = 0.18; }
    else if (id == 10010 || id == 10021) { m.smooth0 = 0.70 + 0.22 * lum; m.f0 = 0.95; }
    else if (id == 10011) { m.smooth0 = 0.74 + 0.20 * lum; m.f0 = 0.95; }
    else if (id == 10012) { m.smooth0 = 0.56 + 0.22 * lum; m.f0 = 0.95; }
    else if (id == 10013) { m.smooth0 = 0.62 + 0.40 * lum; m.f0 = 0.95; }
    else if (id == 10014) { m.smooth0 = 0.78 + 0.17 * lum; m.f0 = 0.17; }
    else if (id == 10015) { m.smooth0 = 0.66 + 0.22 * lum; m.f0 = 0.06; }
    else if (id == 10016) { m.smooth0 = 0.50 + 0.12 * lum; m.f0 = 0.045; }
    else if (id == 10017) { m.smooth0 = 0.22 + 0.34 * lum; m.f0 = 0.04; }
    else if (id == 10018) { m.smooth0 = 0.80 - 0.25 * lum; m.f0 = 0.07; }
    else if (id == 10019) { m.smooth0 = 0.38 + 0.2 * lum; }
    else if (id == 10031) { m.smooth0 = 0.84 + 0.06 * lum; m.f0 = 0.10; } // glace compacte et bleue
    else if (id == 10020) { m.smooth0 = 0.72 + 0.2 * lum; m.f0 = 0.10; }
    float mx = max(tx.r, max(tx.g, tx.b)), mn = min(tx.r, min(tx.g, tx.b));
    float chroma = mx - mn;
    if (id >= 10050 && id <= 10064) {
        float e = smoothstep(0.30, 0.85, mx);
        if (id == 10050 || id == 10052) m.emit = 0.55 + 0.45 * e;
        else if (id == 10051 || id == 10053) m.emit = smoothstep(0.62, 0.95, mx) * 1.1;
        else if (id == 10054) m.emit = smoothstep(0.35, 0.8, tx.r - 0.6 * tx.g) * 0.9;
        else if (id == 10061) m.emit = smoothstep(0.35, 0.8, mx) * 0.8;
        else if (id == 10062 || id == 10063) m.emit = 0.35 * e;
        else if (id == 10064) m.emit = smoothstep(0.55, 0.95, tx.r) * 0.8;
        else m.emit = e;
    }
    if (id == 10084) m.emit = smoothstep(0.35, 0.8, tx.r - 0.6 * tx.g) * 0.7; // minerai de redstone : brille meme sans etre touche
#if ORE_GLOW > 0
    if (id >= 10080 && id <= 10089) {
        float g = id == 10080 ? 0.0 : smoothstep(0.10, 0.26, chroma);
        if (id == 10088) g = smoothstep(0.62, 0.80, mx);
        m.emit = max(m.emit, g * float(ORE_GLOW) * 0.14);
    }
#endif
    if (id == 10066) { float g = smoothstep(0.12, 0.35, chroma) * smoothstep(0.35, 0.8, mx); m.emit = 0.95 * g; m.smooth0 = mix(0.80, 0.0, g); m.f0 = 0.05; } // beacon : seul le coeur brille, le verre reste du verre
    if (id == 10065) { m.emit = 0.05 + 0.15 * smoothstep(0.45, 0.95, tx.r); m.smooth0 = 0.55 + 0.2 * lum; m.f0 = 0.06; }
    if (id >= 10080 && id <= 10089) m.smooth0 = mix(m.smooth0, 0.72, smoothstep(0.08, 0.22, chroma));
    return m;
}
// pluie : chaque bloc se mouille a sa facon. Renvoie l'eau qu'il boit (il s'assombrit) ; film = l'eau qui reste dessus (il brille)
float humide(int id, float herbe, float l, out float film) {
    film = 0.0;
    if (id >= 10001 && id <= 10005) return id == 10003 ? 0.50 : 0.35;   // feuilles et plantes
    if (id == 10025) { film = 0.30 * (1.0 - herbe); return mix(0.75, 0.55, herbe); } // terre, herbe
    if (id == 10027) { film = 0.20; return 0.85; }                        // sable
    if (id == 10023) return 0.55 * (1.0 - smoothstep(0.80, 0.95, l));      // laine ; la neige ne change pas
    if (id == 10019 || id == 10103) { film = 0.45; return 0.75; }         // argile, boue, chemin
    if (id == 10017 || id == 10024) { film = 0.60; return 0.80; }         // bois
    if (id >= 10010 && id <= 10016 || id == 10018 || id == 10020 || id == 10021) { film = 1.0; return 0.45; } // metal, beton, blocs polis : l'eau reste dessus
    if (id == 10022 || id == 10026 || id >= 10080 && id <= 10089) { film = 0.85; return 0.85; } // pierre, briques, minerais
    if (id == 10031 || id >= 10050 && id <= 10070) return 0.0;             // glace, blocs lumineux
    film = 0.55 * (1.0 - herbe); return 0.65;                              // tout le reste, blocs de mods compris
}
