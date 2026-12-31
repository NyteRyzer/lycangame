shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Fur drawn as thin shells over the skin. FurCoat adds one pass per shell.
//
// The model carries what this needs: UV and UV2.x hold the resting position, UV2.y how long
// the fur is, TANGENT which way it lies, COLOR its colour (as a square root) and how open
// to the air that spot is.

// 0 at the skin, 1 at the tips.
uniform float shell : hint_range(0.0, 1.0) = 0.0;
uniform float length_scale = 1.0;
// Strands per metre.
uniform float density = 235.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 tip_tint : source_color = vec3(0.62, 0.60, 0.57);
uniform float tip_amount : hint_range(0.0, 1.0) = 0.10;

varying vec3 rest;
varying float fur_length;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float blotch(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void vertex() {
	rest = vec3(UV, UV2.x);
	fur_length = UV2.y * length_scale;
	// Strands leave the skin and then lie over.
	vec3 lie = normalize(mix(NORMAL, TANGENT, 0.45 + 0.4 * shell));
	VERTEX += lie * fur_length * shell;
}

void fragment() {
	float clump = blotch(rest * 34.0) * 0.65 + blotch(rest * 90.0) * 0.35;
	vec3 colour = COLOR.rgb * COLOR.rgb * tint;
	float open_air = mix(0.35, 1.0, COLOR.a);
	if (shell > 0.0) {
		if (fur_length < 0.004) {
			discard;
		}
		// Turned off the axes, and each strand off its cell, so no rows show.
		vec3 cell = mat3(vec3(0.36, 0.48, -0.80), vec3(-0.80, 0.60, 0.0), vec3(0.48, 0.64, 0.60)) * rest * density;
		vec3 id = floor(cell);
		float strand = hash(id);
		vec3 shift = vec3(hash(id + 7.0), hash(id + 19.0), hash(id + 31.0)) - 0.5;
		float off_centre = length(fract(cell) - 0.5 - shift * 0.45);
		float tall = clamp(0.25 + 1.15 * clump * (0.45 + 0.75 * strand), 0.0, 1.0);
		if (shell > tall || off_centre > 0.80 * (1.0 - 0.72 * shell / tall)) {
			discard;
		}
		float up = shell / tall;
		colour *= mix(0.22, 1.15, up) * (0.60 + 0.70 * strand);
		colour = mix(colour, tip_tint * (0.25 + colour * 2.0), tip_amount * up * up * strand);
		open_air *= mix(0.45, 1.0, up);
		ROUGHNESS = mix(0.95, 0.62, up);
	} else {
		// Bare skin where there is no fur, dark undercoat where there is.
		colour *= mix(1.1, 0.35, smoothstep(0.0, 0.02, fur_length)) * (0.75 + 0.5 * clump);
		ROUGHNESS = mix(0.45, 0.95, smoothstep(0.0, 0.012, fur_length));
	}
	ALBEDO = colour;
	AO = open_air;
	AO_LIGHT_AFFECT = 0.7;
	SPECULAR = 0.35;
}
