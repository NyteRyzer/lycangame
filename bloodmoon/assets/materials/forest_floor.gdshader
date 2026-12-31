shader_type spatial;
// Pine litter with patches of moss, and a rutted, wet track worn through it.
// Laid out in world space, so any piece of ground placed in the yard lines up.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 litter : source_color = vec3(0.33, 0.26, 0.19);
uniform vec3 moss : source_color = vec3(0.22, 0.26, 0.15);
uniform vec3 mud : source_color = vec3(0.23, 0.18, 0.14);

varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

/** Middle of the track at this depth into the yard. */
float track(float z) {
	float south = -4.0 * smoothstep(29.0, 1.0, z);
	float north = -4.0 * (1.0 - smoothstep(-10.0, -20.0, z));
	return (z > -5.0 ? south : north) + 1.6 * sin(z * 0.22) * smoothstep(1.0, 9.0, abs(z));
}

void fragment() {
	vec2 at = world.xz;
	float broad = texture(noise, at * 0.045).r;
	float patch = texture(noise, at * 0.19 + 0.3).r;
	float fine = texture(noise, at * 0.9).r;
	vec3 colour = mix(litter, moss, smoothstep(0.48, 0.66, broad * 0.6 + patch * 0.4));
	colour *= 0.55 + 0.9 * texture(grain, at * 0.55).r * (0.6 + 0.8 * fine);
	float rough = 0.96;
	float depth = 1.0;
	float away = abs(at.x - track(at.y)) + (patch - 0.5) * 1.1;
	float road = 1.0 - smoothstep(1.25, 1.9, away);
	float rut = smoothstep(0.55, 0.05, abs(away - 0.75));
	colour = mix(colour, mud * (0.6 + 0.7 * fine), road);
	float water = road * smoothstep(0.62, 0.86, rut * 0.5 + broad * 0.75);
	colour *= mix(1.0, 0.45, max(water, road * rut * 0.7));
	rough = mix(mix(rough, 0.55, road * rut), 0.10, water);
	depth = mix(1.0, 0.05, water);
	ALBEDO = colour;
	ROUGHNESS = rough;
	SPECULAR = mix(0.25, 0.5, water);
	vec3 bump = texture(bumps, at * 0.7).xyz * 2.0 - 1.0;
	vec3 n = normalize(world_normal + vec3(bump.x, 0.0, -bump.y) * 0.9 * depth * step(0.5, world_normal.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
