shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.15, 0.8, 0.85, 1.0);
uniform sampler2D asphalt : repeat_enable, filter_linear_mipmap;

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float edge = max(0.0, 1.0 - dot(p, p));
    float grain = texture(asphalt, UV * vec2(2.0, 5.0)).r;
    float ripple = 0.55 + 0.45 * sin(UV.y * 160.0 + grain * 15.0);
    ALBEDO = tint.rgb;
    ALPHA = edge * edge * (0.14 + 0.24 * grain) * (0.55 + 0.45 * ripple);
}
