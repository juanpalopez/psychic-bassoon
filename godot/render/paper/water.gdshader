// The river in its gorge (#324): light to deep blue with a soft moving sheen, and white foam
// where it meets the banks (the vertex alpha, broken up by the paper noise). The one surface
// allowed to shine (STYLE.md). The Environment's depth haze (DioramaLens) fades it like the
// ground.
shader_type spatial;

uniform sampler2D paper_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
// STYLE.md: water light #6bb0d6 and deep #21598f.
uniform vec3 water_light : source_color = vec3(0.420, 0.690, 0.840);
uniform vec3 water_deep : source_color = vec3(0.130, 0.350, 0.560);
uniform vec3 foam_colour : source_color = vec3(0.933, 0.965, 0.984);
// Metres a second the ripples drift downstream (+z), and how glossy the open water is.
uniform float flow = 0.35;
uniform float gloss : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_position.xz;
	vec2 drift = vec2(0.0, -TIME * flow);
	float fast = texture(paper_noise, at * 0.55 + vec2(0.37, 0.0) + drift * 0.55).g;
	// strips of blue paper, one over the other, sliding downstream
	float slow = texture(paper_noise, at * vec2(0.11, 0.2) + drift * 0.1).g * 9.0 + fast * 0.5;
	float strip = floor(slow);
	float inside = fract(slow);
	float soft = fwidth(slow);
	vec3 water = mix(water_deep, water_light, 0.12 + 0.13 * mod(strip, 4.0));
	water *= 1.0 - 0.28 * smoothstep(0.7, 1.0, inside);
	water = mix(water, water_light, 0.45 * (1.0 - smoothstep(0.06, 0.06 + soft, inside)));
	// torn white paper at the banks: a crisp ragged edge over a softer second sheet
	float ragged = sin(at.y * 5.1 + 2.0 * sin(at.x * 3.0)) + 0.6 * sin(at.y * 12.7 + at.x * 9.0);
	float reach = COLOR.a + 0.05 * ragged + 0.03 * sin(floor(TIME * 12.0) / 12.0 * 1.3 + at.y * 2.0);
	float edge = fwidth(reach);
	water *= 1.0 - 0.3 * smoothstep(0.02, 0.14, reach);
	water = mix(water, foam_colour * 0.82, smoothstep(0.2, 0.2 + edge, reach));
	float foam = smoothstep(0.3, 0.3 + edge, reach);
	ALBEDO = mix(water, foam_colour, foam);
	ROUGHNESS = mix(1.0 - gloss, 1.0, foam);
	SPECULAR = mix(0.3, 0.0, foam);
	METALLIC = 0.0;
}
