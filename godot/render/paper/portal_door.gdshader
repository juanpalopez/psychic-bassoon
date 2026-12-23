// The Blot's door in the stone portal: purple ink turning slowly into a dark middle, brighter
// toward the stones, at twelve poses a second like everything made of paper. `motion` 0 holds
// it still.
shader_type spatial;
render_mode unshaded;

uniform vec3 deep : source_color = vec3(0.09, 0.02, 0.20);
uniform vec3 ink : source_color = vec3(0.42, 0.10, 0.80);
uniform vec3 light : source_color = vec3(0.85, 0.45, 1.0);
uniform float energy = 1.7;
uniform float motion : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float time = floor(TIME * 12.0) / 12.0 * motion;
	vec2 at = (UV - 0.5) * 2.0;
	float out_from = length(at);
	float turn = atan(at.y, at.x);
	// two sets of arms wound round the middle, one against the other
	float arms = sin(turn * 3.0 + out_from * 9.0 - time * 1.6);
	float finer = sin(turn * 5.0 - out_from * 14.0 + time * 1.1 + arms);
	float streak = smoothstep(0.1, 0.95, arms * 0.6 + finer * 0.4) * smoothstep(0.12, 0.6, out_from);
	vec3 colour = mix(deep, ink, smoothstep(0.1, 1.0, out_from));
	colour = mix(colour, light, streak * 0.75);
	ALBEDO = colour * mix(0.6, energy, smoothstep(0.2, 1.0, out_from));
}
