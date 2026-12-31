shader_type spatial;
// Rings spreading from a sound. Drawn over everything, so it shows through walls.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, blend_add, fog_disabled, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.62, 0.85, 1.0);
uniform float energy = 1.6;
/** Seconds a ring takes to reach the edge. */
uniform float spread = 1.5;
instance uniform float every = 2.0;
instance uniform float offset = 0.0;
instance uniform float strength = 1.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

float ring(float r, float age) {
	float at = pow(clamp(age, 0.0, 1.0), 0.7);
	float width = mix(0.03, 0.10, age);
	return smoothstep(width, 0.0, abs(r - at)) * (1.0 - age) * step(0.0, age) * step(age, 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float gap = every > 0.0 ? every : 0.5;
	float since = mod(TIME + offset, gap);
	float light = 0.0;
	for (int i = 0; i < 4; i++) {
		light += ring(r, (since + float(i) * gap) / spread);
		light += ring(r, (since + float(i) * gap - 0.16) / spread) * 0.45;
	}
	float core = smoothstep(0.10, 0.0, r) * (0.45 + 0.55 * exp(-since * 5.0));
	ALBEDO = colour * energy;
	ALPHA = clamp(light + core, 0.0, 1.0) * strength * smoothstep(1.0, 0.85, r);
}
