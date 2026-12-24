// The waterfall where the river comes in: long strips of cut paper sliding down, white where
// they fold over the lip and where they tear into foam at the foot. The vertex alpha is how far
// down the sheet a point is (0 the lip, 1 the water below).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D fall_tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paper_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 foam_colour : source_color = vec3(0.933, 0.965, 0.984);
uniform float tile_size = 2.6;
// Metres a second the strips fall.
uniform float speed = 1.7;
// 0 holds the water still.
uniform float motion : hint_range(0.0, 1.0) = 1.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// the paper moves in poses, like everything folded here
	float time = floor(TIME * motion * 12.0) / 12.0;
	float across = world_position.x + world_position.z;
	float down = -world_position.y - time * speed;
	vec3 strips = texture(fall_tile, vec2(across / tile_size, down / (tile_size * 2.0))).rgb;
	vec3 faster = texture(fall_tile, vec2(across / tile_size + 0.37, down * 1.5 / tile_size)).rgb;
	vec3 water = mix(strips, faster, 0.35);
	float torn = texture(paper_noise, vec2(across * 0.6, time * 0.35)).g - 0.5;
	float foam = smoothstep(0.80, 0.84, COLOR.a + torn * 0.5);
	foam = max(foam, 1.0 - smoothstep(0.02, 0.05, COLOR.a + torn * 0.06));
	ALBEDO = mix(water, foam_colour, foam);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	EMISSION = ALBEDO * 0.12;
}
