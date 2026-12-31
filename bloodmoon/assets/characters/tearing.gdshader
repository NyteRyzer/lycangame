shader_type spatial;
render_mode cull_disabled;
// Cloth and skin coming apart over fur that is growing underneath. See Tearing.

uniform float tear : hint_range(0.0, 1.0) = 0.0;
// How long this material holds out.
uniform float toughness : hint_range(0.0, 0.9) = 0.0;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : hint_roughness_g, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// 0 where it gives way first. Long rips rather than round holes.
float hold(vec2 uv) {
	vec2 bent = uv + 0.05 * vec2(value(uv * 14.0), value(uv * 14.0 + 40.0));
	float rips = value(bent * vec2(34.0, 9.0));
	return rips * 0.62 + value(bent * 58.0) * 0.26 + value(bent * 150.0) * 0.12;
}

float open(vec2 uv) {
	float give = max(tear - toughness, 0.0) / (1.0 - toughness);
	return give * 1.05 - hold(uv);
}

void vertex() {
	float gone = smoothstep(-0.12, 0.1, open(UV));
	// Muscle pushes out first, then the fur stands up through the rip.
	VERTEX += NORMAL * (0.012 * tear + 0.016 * gone * step(0.001, tear));
	at = VERTEX;
}

void fragment() {
	vec4 cloth = texture(colour_map, UV) * albedo;
	float gap = open(UV);
	float gone = tear > 0.001 ? smoothstep(-0.008, 0.012, gap) : 0.0;
	float edge = tear > 0.001 ? smoothstep(-0.07, 0.0, gap) * (1.0 - gone) : 0.0;
	float strand = value(UV * vec2(700.0, 90.0)) * 0.6 + value(UV * vec2(260.0, 60.0)) * 0.4;
	vec3 fur = mix(vec3(0.012, 0.010, 0.009), vec3(0.085, 0.066, 0.052), strand * strand);
	ALBEDO = mix(mix(cloth.rgb, cloth.rgb * vec3(0.32, 0.12, 0.10), edge), fur, gone);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.0, 0.2, gone);
	ROUGHNESS = mix(mix(texture(rough_map, UV).g, 0.35, edge * 0.7), 0.85, gone);
	SPECULAR = 0.4;
}
