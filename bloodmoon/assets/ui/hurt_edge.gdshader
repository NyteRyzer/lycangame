shader_type canvas_item;
// Blood-dark edges that close in as the hunter is hurt.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 colour : source_color = vec3(0.30, 0.0, 0.0);

void fragment() {
	vec2 from_middle = (UV - 0.5) * vec2(1.0, 0.9) * 2.0;
	float edge = smoothstep(1.05 - 0.55 * strength, 1.5, length(from_middle));
	COLOR = vec4(colour * (1.0 - 0.6 * edge), edge * strength);
}
