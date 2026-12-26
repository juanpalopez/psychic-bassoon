// The Prism Spire's beam: a white core in cyan light, with bright pulses running down it to the
// foe. Unshaded and laid over the ground rather than added to it, so it keeps its colour on
// grass. The pulses and the width (which throbs as a whole: the tube has rings only at its two
// ends) step at 12 fps like the rest of the stop-motion; the tube is `ShotsView`'s beam mesh
// (UV.y along it, 0 at the tower).
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 core : source_color = vec3(0.97, 1.0, 1.0);
uniform vec3 light : source_color = vec3(0.0, 0.62, 1.0);
// How much of the thickness the core fills, and how solid the light round it is.
uniform float core_share : hint_range(0.1, 0.9) = 0.5;
// How far past white it burns: the game's glow spreads what is over 1.25.
uniform float burn : hint_range(1.0, 6.0) = 2.4;
uniform float light_alpha : hint_range(0.0, 1.0) = 0.95;

varying float length_m;
varying vec3 axis;

void vertex() {
	float stepped = floor(TIME * 12.0) / 12.0;
	// the node is stretched along its length, so its z basis is the beam's length
	length_m = length(MODEL_MATRIX[2].xyz);
	axis = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	VERTEX.xy *= 1.0 + 0.1 * sin(stepped * 31.0);
}

void fragment() {
	float stepped = floor(TIME * 12.0) / 12.0;
	// how far across the beam this is, from its middle (0) to its edge (1)
	// seen square on, whichever way the beam slants
	vec3 square_on = normalize(VIEW - axis * dot(VIEW, axis));
	float facing = clamp(dot(normalize(NORMAL), square_on), 0.0, 1.0);
	float across = sqrt(1.0 - facing * facing);
	float inner = 1.0 - smoothstep(core_share - 0.08, core_share + 0.08, across);
	// pulses travelling to the foe, about two a metre
	float pulse = smoothstep(0.6, 1.0, fract(UV.y * length_m * 2.0 - stepped * 9.0));
	ALBEDO = mix(light * (1.0 + 0.5 * pulse), core * burn, inner);
	ALPHA = mix(light_alpha, 1.0, inner);
}
