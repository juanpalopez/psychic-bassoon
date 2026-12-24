// The river in its gorge (#324): light to deep blue with a soft moving sheen, and white foam
// where it meets the banks (the vertex alpha, broken up by the paper noise). The one surface
// allowed to shine (STYLE.md). The Environment's depth haze (DioramaLens) fades it like the
// ground.
shader_type spatial;

// Sheets of torn blue paper laid over each other like waves (tileable).
uniform sampler2D river_tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_size = 4.2;
uniform sampler2D paper_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
// STYLE.md: water light #6bb0d6 and deep #21598f.
uniform vec3 water_light : source_color = vec3(0.420, 0.690, 0.840);
uniform vec3 water_deep : source_color = vec3(0.130, 0.350, 0.560);
uniform vec3 foam_colour : source_color = vec3(0.933, 0.965, 0.984);
// Metres a second the ripples drift downstream (+z), and how glossy the open water is.
uniform float flow = 0.35;
// 0 holds the water still.
uniform float motion : hint_range(0.0, 1.0) = 1.0;
uniform float lift = 1.25;
uniform float gloss : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world_position.xz;
	vec2 drift = vec2(0.0, -TIME * motion * flow);
	// two layers of the same sheets slide downstream, the upper one faster, bent a little by the
	// paper noise so the pattern never reads as a tile
	float bend = texture(paper_noise, at * 0.07 + drift * 0.05).g - 0.5;
	vec2 lower = at / tile_size + vec2(bend * 0.35, 0.0) + drift / tile_size;
	vec2 upper = at / (tile_size * 0.62) + vec2(0.41, bend * 0.3) + drift * 1.8 / tile_size;
	vec3 deep_sheet = texture(river_tile, lower).rgb;
	vec3 top_sheet = texture(river_tile, upper).rgb;
	float shows = smoothstep(0.45, 0.55, texture(paper_noise, at * 0.16 + drift * 0.09).b);
	vec3 water = mix(deep_sheet, top_sheet, shows * 0.6);
	float bright = dot(water, vec3(0.3, 0.6, 0.1));
	water = mix(water, mix(water_deep, water_light, smoothstep(0.02, 0.5, bright)), 0.45) * lift;
	// torn white paper at the banks: a thin ragged sheet that breathes, broken into scraps, with
	// a second one of pale blue under it
	float torn = texture(paper_noise, at * 0.33 + drift * 0.12).g - 0.5;
	float tear = texture(paper_noise, at * 1.1 + drift * 0.2).r - 0.5;
	float swell = 0.03 * sin(floor(TIME * motion * 12.0) / 12.0 * 1.3 + at.x * 1.7 + at.y * 2.0);
	float reach = COLOR.a + 0.55 * torn + 0.18 * tear + swell;
	float edge = fwidth(reach);
	water *= 1.0 - 0.3 * smoothstep(0.22, 0.36, reach);
	water = mix(water, mix(water_light, foam_colour, 0.35), smoothstep(0.36, 0.36 + edge, reach));
	float foam = smoothstep(0.48, 0.48 + edge, reach);
	ALBEDO = mix(water, foam_colour, foam);
	ROUGHNESS = mix(1.0 - gloss, 1.0, foam);
	SPECULAR = mix(0.3, 0.0, foam);
	METALLIC = 0.0;
}
