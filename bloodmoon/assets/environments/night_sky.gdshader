shader_type sky;
// The sky over Ashford: stars, thin cloud and a moon a few days short of full, or November
// daylight. DayNight sets the last four values below as time goes by.
// The first DirectionalLight3D in the scene is the moon, so its light comes from the disc.

uniform vec3 zenith : source_color = vec3(0.012, 0.018, 0.04);
uniform vec3 horizon : source_color = vec3(0.045, 0.055, 0.085);
uniform vec3 moon_color : source_color = vec3(1.0, 0.86, 0.70);
/** Much larger than life, which is about 0.0045. */
uniform float moon_radius = 0.034;
/** Part of the disc in shadow. */
uniform float waning = 0.16;
/** 0 at night, 1 by day. */
uniform float daylight = 0.0;
uniform float overcast = 0.0;
uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;

float hash(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = max(dir.y, 0.0);
	vec3 color = mix(horizon, zenith, pow(up, 0.45));

	vec3 cell = floor(dir * 190.0);
	float star = hash(cell);
	float spot = 1.0 - smoothstep(0.0, 0.42, length(fract(dir * 190.0) - 0.5));
	color += vec3(0.8, 0.88, 1.0) * step(0.9965, star) * spot * (0.25 + 0.9 * fract(star * 7919.0)) * smoothstep(0.02, 0.3, up);

	vec2 drift = dir.xz / (up + 0.18);
	float cloud = texture(cloud_noise, drift * 0.13).r * 0.65 + texture(cloud_noise, drift * 0.37 + 0.4).r * 0.35;
	cloud = smoothstep(0.46, 0.78, cloud);

	if (LIGHT0_ENABLED) {
		vec3 moon = LIGHT0_DIRECTION;
		float angle = acos(clamp(dot(dir, moon), -1.0, 1.0));
		vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), moon));
		vec3 top = cross(moon, right);
		vec2 disc = vec2(dot(dir, right), dot(dir, top)) / moon_radius;
		float r = length(disc);
		if (r < 1.05) {
			vec3 surface = vec3(disc, sqrt(max(1.0 - r * r, 0.0)));
			vec3 sun = normalize(vec3(waning * 4.2, 0.12, 1.0));
			float lit = smoothstep(-0.02, 0.22, dot(surface, sun));
			float seas = smoothstep(0.40, 0.66, texture(cloud_noise, disc * 0.11 + 0.2).r);
			vec3 face = moon_color * mix(1.0, 0.52, seas) * lit * 2.6;
			color = mix(color, face + zenith, 1.0 - smoothstep(0.97, 1.03, r));
		}
		float halo = exp(-angle * 9.0) * 0.30 + exp(-angle * 2.6) * 0.055;
		color = mix(color, vec3(0.03, 0.034, 0.05) + moon_color * (halo * 1.3), cloud * 0.72);
		color += moon_color * halo * 0.35;
	}
	color = mix(color, vec3(0.022, 0.026, 0.036), overcast * 0.9);
	vec3 blue = mix(vec3(0.52, 0.56, 0.60), vec3(0.20, 0.31, 0.47), pow(up, 0.55));
	blue = mix(blue, vec3(0.60, 0.61, 0.62), cloud * 0.7);
	blue = mix(blue, vec3(0.36, 0.38, 0.41) * (0.85 + 0.3 * cloud), overcast);
	COLOR = mix(color, blue, daylight);
}
