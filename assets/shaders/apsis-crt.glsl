// Apsis Subtle CRT Scanline & Warm Brass Phosphor Bloom Shader for Ghostty.
// Disabled by default; enable in Ghostty via:
//   custom-shader = ~/.config/ghostty/shaders/apsis-crt.glsl
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 base = texture(iChannel0, uv);

    // Whisper-light horizontal scanlines (~2.5% amplitude)
    float scan = 1.0 - 0.025 * (0.5 + 0.5 * sin(fragCoord.y * 3.14159265));

    // Gentle 4-tap optical phosphor bloom restricted to bright foreground glyphs
    vec2 px = 1.25 / iResolution.xy;
    vec3 glow = (
        texture(iChannel0, uv + vec2( px.x,  0.0)).rgb +
        texture(iChannel0, uv + vec2(-px.x,  0.0)).rgb +
        texture(iChannel0, uv + vec2( 0.0,  px.y)).rgb +
        texture(iChannel0, uv + vec2( 0.0, -px.y)).rgb
    ) * 0.25;
    float lum = dot(glow, vec3(0.299, 0.587, 0.114));
    vec3 bloom = glow * smoothstep(0.42, 0.92, lum) * 0.10 * vec3(1.04, 0.99, 0.88);

    fragColor = vec4(base.rgb * scan + bloom, base.a);
}
