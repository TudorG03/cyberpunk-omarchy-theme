#version 300 es
// Optics filter: the world through cheap cyberoptics. Faint scanlines, a
// chromatic split that grows toward the edges, and a red-tinted vignette.
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

void main() {
    vec2 uv = v_texcoord;
    vec2 c = uv - 0.5;
    float r2 = dot(c, c);

    // Chromatic aberration, zero in the middle of the screen.
    vec2 shift = c * r2 * 0.012;
    float red = texture(tex, uv + shift).r;
    vec4 base = texture(tex, uv);
    float blue = texture(tex, uv - shift).b;
    vec3 col = vec3(red, base.g, blue);

    // Scanlines locked to physical rows.
    float line = mod(gl_FragCoord.y, 3.0) < 1.0 ? 0.93 : 1.0;
    col *= line;

    // Vignette that leans red at the edges.
    float v = smoothstep(0.75, 0.15, r2 * 1.6);
    col = mix(col * vec3(1.0, 0.35, 0.4) * 0.55, col, v);

    // A slight lift of the coral channel, like a HUD overlay is always on.
    col += vec3(0.012, 0.0, 0.004);

    fragColor = vec4(col, base.a);
}
