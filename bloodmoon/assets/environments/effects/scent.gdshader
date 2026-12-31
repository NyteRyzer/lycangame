shader_type spatial;
// One puff of a scent trail. Brighter pulses run along the trail the way it was walked.
render_mode unshaded, depth_draw_never, cull_disabled, blend_add, fog_disabled, shadows_disabled;

uniform float energy = 0.55;
uniform float pulse_speed = 5.0;
uniform float pulse_gap = 7.0;
/** Farther than this, the nose loses it. */
uniform float carries = 24.0;
instance uniform vec4 colour : source_color = vec4(0.95, 0.20, 0.30, 1.0);
instance uniform float shown = 0.0;

varying flat float along;
varying flat float seed;
varying flat float nearness;

void vertex() {
	along = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y;
	vec3 middle = MODEL_MATRIX[3].xyz;
	float t = TIME * 0.5 + seed * 6.28;
	middle += vec3(sin(t), sin(t * 1.3 + 1.0) * 0.5, cos(t * 0.8)) * 0.07;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	nearness = 1.0 - smoothstep(carries * 0.35, carries, distance(middle, INV_VIEW_MATRIX[3].xyz));
	// Do not smother the camera when the wolf stands in it.
	nearness *= smoothstep(1.6, 4.2, distance(middle, INV_VIEW_MATRIX[3].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2], vec4(middle, 1.0));
}

void fragment() {
	float soft = 1.0 - smoothstep(0.0, 0.5, length(UV - 0.5));
	float phase = fract((along - TIME * pulse_speed) / pulse_gap);
	float pulse = smoothstep(0.55, 1.0, phase);
	ALBEDO = mix(colour.rgb, vec3(1.0, 0.62, 0.66), pulse * 0.45) * energy * (0.45 + 1.5 * pulse);
	ALPHA = soft * soft * shown * nearness * (0.22 + 0.4 * seed);
}
