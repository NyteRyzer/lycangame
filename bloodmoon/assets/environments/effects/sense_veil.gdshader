shader_type spatial;
// Covers the whole view, whatever the quad's size, before anything a sense adds is drawn.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.05, 0.06, 0.08);
uniform float middle : hint_range(0.0, 1.0) = 0.35;
uniform float edge : hint_range(0.0, 1.0) = 0.93;
instance uniform float shown = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float out_from_middle = length((SCREEN_UV - 0.5) * vec2(1.25, 1.1));
	ALBEDO = tint;
	ALPHA = mix(middle, edge, smoothstep(0.12, 0.72, out_from_middle)) * shown;
}
