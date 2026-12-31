shader_type spatial;
// The county's ground: needles under the trees, dead grass in the open, dirt where people
// and tractors go, bare rock where it is steep. Which is where is painted on the mesh:
// red for grass, green for dirt.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 litter : source_color = vec3(0.31, 0.24, 0.175);
uniform vec3 moss : source_color = vec3(0.21, 0.25, 0.145);
uniform vec3 grass : source_color = vec3(0.37, 0.345, 0.205);
uniform vec3 dirt : source_color = vec3(0.30, 0.245, 0.19);
uniform vec3 stone : source_color = vec3(0.33, 0.31, 0.29);

varying vec3 world;
varying vec3 world_normal;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 at = world.xz;
	float broad = texture(noise, at * 0.045).r;
	float patch = texture(noise, at * 0.19 + 0.3).r;
	float fine = texture(noise, at * 0.9).r;
	vec3 colour = mix(litter, moss, smoothstep(0.48, 0.66, broad * 0.6 + patch * 0.4));
	float open = smoothstep(0.35, 0.65, COLOR.r + (patch - 0.5) * 0.7);
	colour = mix(colour, grass * (0.75 + 0.5 * broad), open);
	float worn = smoothstep(0.38, 0.62, COLOR.g + (patch - 0.5) * 0.5);
	colour = mix(colour, dirt, worn);
	float steep = 1.0 - smoothstep(0.62, 0.80, world_normal.y + (patch - 0.5) * 0.12);
	colour = mix(colour, stone, steep);
	colour *= 0.55 + 0.9 * texture(grain, at * 0.55).r * (0.6 + 0.8 * fine);
	float wet = worn * smoothstep(0.54, 0.80, broad);
	ALBEDO = colour * mix(1.0, 0.5, wet);
	ROUGHNESS = mix(0.95, 0.18, wet);
	SPECULAR = mix(0.25, 0.5, wet);
	vec3 bump = texture(bumps, at * 0.7).xyz * 2.0 - 1.0;
	vec3 n = normalize(world_normal + vec3(bump.x, 0.0, -bump.y) * 0.9 * mix(1.0, 0.1, wet));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
