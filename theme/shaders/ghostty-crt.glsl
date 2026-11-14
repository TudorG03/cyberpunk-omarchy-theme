// Night City terminal glass: a soft neon halo around bright glyphs and faint
// scanlines. The glyphs themselves are sampled once, untouched, so text stays sharp.
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec2 px = 1.0 / iResolution.xy;
    vec4 base = texture(iChannel0, uv);

    // Halo from a sparse ring of taps; only bright pixels contribute.
    vec3 glow = vec3(0.0);
    for (int i = 0; i < 12; i++) {
        float ang = float(i) * 0.5236;
        for (int r = 2; r <= 3; r++) {
            vec2 o = vec2(cos(ang), sin(ang)) * px * float(r) * 2.0;
            vec3 s = texture(iChannel0, uv + o).rgb;
            float l = max(max(s.r, s.g), s.b);
            glow += s * smoothstep(0.75, 1.0, l);
        }
    }
    vec3 col = base.rgb + glow / 24.0 * 0.3;

    // Scanlines, light enough not to cut into glyph stems.
    col *= 0.975 + 0.025 * step(1.0, mod(fragCoord.y, 3.0));

    fragColor = vec4(col, base.a);
}
