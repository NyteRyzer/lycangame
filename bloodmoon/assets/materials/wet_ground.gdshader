shader_type spatial;
// Wet road. Water darkens the surface, and gathers into still puddles in world space so
// the pattern never repeats with the road pieces.

uniform sampler2D albedo_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D puddle_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.5);
/** 0 is dry ground, 1 is flooded. */
uniform float water : hint_range(0.0, 1.0) = 0.45;
uniform float puddle_size = 11.0;
uniform float damp_roughness : hint_range(0.0, 1.0) = 0.42;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 orm = texture(orm_map, UV).rgb;
	float n = texture(puddle_noise, world.xz / puddle_size).r * 0.7
			+ texture(puddle_noise, world.zx / (puddle_size * 0.31) + 0.37).r * 0.3;
	float level = 1.0 - water;
	float puddle = smoothstep(level, level + 0.09, n);
	float damp = smoothstep(level - 0.35, level, n);
	ALBEDO = texture(albedo_map, UV).rgb * tint * mix(1.0, 0.42, max(damp * 0.6, puddle));
	ROUGHNESS = mix(mix(orm.g, damp_roughness, 0.45 + 0.55 * damp), 0.03, puddle);
	SPECULAR = mix(0.5, 0.6, puddle);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = mix(0.8, 0.02, puddle);
	AO = mix(orm.r, 1.0, puddle);
}
