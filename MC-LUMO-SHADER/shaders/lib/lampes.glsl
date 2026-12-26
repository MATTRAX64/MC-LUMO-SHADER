// couleur (rgb) et force (a, 0-15) des blocs lumineux connus
vec4 lightTable(int m) {
    if (m == 10034) return vec4(0.48, 0.10, 1.0, 11.0);
    if (m == 10050) return vec4(1.0, 0.42, 0.10, 15.0);
    if (m == 10051) return vec4(1.0, 0.56, 0.22, 14.0);
    if (m == 10052) return vec4(1.0, 0.48, 0.16, 15.0);
    if (m == 10053) return vec4(0.20, 0.72, 1.0, 11.0);
    if (m == 10054) return vec4(1.0, 0.13, 0.06, 9.0);
    if (m == 10055) return vec4(1.0, 0.68, 0.34, 15.0);
    if (m == 10056) return vec4(0.62, 0.90, 1.0, 15.0);
    if (m == 10066) return vec4(0.46, 0.86, 1.0, 15.0);
    if (m == 10057) return vec4(1.0, 0.80, 0.42, 15.0);
    if (m == 10058) return vec4(0.48, 1.0, 0.50, 15.0);
    if (m == 10059) return vec4(1.0, 0.56, 0.92, 15.0);
    if (m == 10060) return vec4(1.0, 0.54, 0.26, 15.0);
    if (m == 10061) return vec4(0.66, 0.28, 1.0, 11.0);
    if (m == 10062) return vec4(0.50, 0.82, 0.66, 7.0);
    if (m == 10063) return vec4(0.72, 0.46, 1.0, 5.0);
    if (m == 10064) return vec4(1.0, 0.36, 0.10, 5.0);
    if (m == 10065) return vec4(1.0, 0.10, 0.05, 5.0);
    if (m == 10084) return vec4(minerai(m), 7.0); // minerai de redstone : ses pixels brillent des qu'il est pose
  #if ORE_GLOW > 0
    if (m >= 10081 && m <= 10088) return vec4(minerai(m), 3.0 + 0.5 * float(ORE_GLOW));
  #endif
    return vec4(0.0);
}
