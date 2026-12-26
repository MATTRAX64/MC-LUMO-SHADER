vec3 applyFog(vec3 col, vec3 pl, float eyeSky) {
    float d = length(pl); vec3 dir = pl / max(d, 1e-4);
    float fa = portee();
#ifdef OVERWORLD
    vec3 sk = skyBase(normalize(vec3(dir.x, max(dir.y, 0.03), dir.z)));
    float open = smoothstep(0.0, 0.55, eyeSky);
    float hz = 1.0 - exp(-d * 0.0008 * FOG_POWER * (1.0 + 5.0 * rainStrength));
    col = mix(col, sk * open + vec3(0.003, 0.0035, 0.005) * (1.0 - open), hz);
    float cave = (1.0 - open) * (1.0 - exp(-sq(d / 90.0) * FOG_POWER));
    col = mix(col, vec3(0.004, 0.0045, 0.006), cave);
    float b = sat(length(pl.xz) / fa); b = pow(b, 7.0);
    col = mix(col, sk * open, b);
#elif defined NETHER
    col = brumeNether(col, pl, netherBrume(dir));
#else
    col = mix(col, skyBase(dir), max(1.0 - exp(-d * 0.0018 * FOG_POWER), pow(sat(length(pl.xz) / fa), 6.0)));
#endif
#if defined HORROR && HORROR_FOG > 0
    float hf = 1.0 - exp(-pow(d * 0.013 * float(HORROR_FOG), 1.5));
    float drift = 0.75 + 0.5 * vnoise((pl + cameraPosition).xz * 0.05 + frameTimeCounter * 0.12);
    col = mix(col, vec3(0.010, 0.011, 0.013) * drift, hf);
#endif
    return col;
}
vec3 eyeFog(vec3 col, float d, vec3 ambC) {
    if (isEyeInWater == 1) {
        float sk = 0.25 + 0.75 * sq(float(eyeBrightnessSmooth.y) / 240.0);
        col *= exp(-vec3(0.16, 0.045, 0.030) * d / WATER_CLARITY);
        col = mix(vec3(0.012, 0.075, 0.15) * (ambC * 1.6 + 0.02) * sk * 2.2, col, exp(-d * 0.030 / WATER_CLARITY));
    } else if (isEyeInWater == 2) col = mix(vec3(1.6, 0.38, 0.05), col, exp(-d * 1.8));
    else if (isEyeInWater == 3) col = mix(vec3(0.7, 0.8, 0.95) * (ambC + 0.05), col, exp(-d * 1.4));
    float bl = max(blindness, darknessFactor * 0.85);
    if (bl > 0.0) col *= mix(1.0, exp(-d * 0.35), bl);
    return col;
}
