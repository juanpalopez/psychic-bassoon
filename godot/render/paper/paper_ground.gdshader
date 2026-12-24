// The terraces as cut paper (owner's target, 2026-12-23): each top is one sheet of green
// paper on corrugated card, torn along its edge, over cliffs of tall folded slabs of brown paper.
// UV says what a face is part of (TerraceBuilder.PART_*).
// The builder's vertex colour still tints it (terrace, dry and shaded grass, the depth of a
// wall) and its alpha is the baked contact. Nothing reads the screen; the light is the painted
// paper's (painted.gdshaderinc).
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"
#include "res://render/paper/breeze.gdshaderinc"
#include "res://render/paper/tile_tone.gdshaderinc"
#include "res://render/paper/card_flutes.gdshaderinc"

group_uniforms sheet;
// The sheet's greens, from its lit parts to its shaded ones, and the pale card in a torn edge.
uniform vec3 sheet_a : source_color = vec3(0.345, 0.447, 0.184);
uniform vec3 sheet_b : source_color = vec3(0.384, 0.478, 0.196);
uniform vec3 sheet_c : source_color = vec3(0.427, 0.502, 0.212);
uniform vec3 sheet_d : source_color = vec3(0.314, 0.420, 0.180);
uniform vec3 torn : source_color = vec3(0.780, 0.560, 0.330);
// How broad its shapes are (metres).
uniform float spread = 9.0;
// The painted grass (paper/grass.webp), how many metres a tile covers, and how much it shows.
uniform sampler2D grass_tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grass_size = 6.0;
uniform float grass_depth : hint_range(0.0, 1.0) = 0.9;
// How much of the vertex colour's own hue and light is kept, so a terrace, dirt and rocky ground
// stay apart, and the light (linear luminance) of the meadow's grass there.
uniform float keep_tint : hint_range(0.0, 1.0) = 0.4;
uniform float keep_light : hint_range(0.0, 1.0) = 0.8;
uniform float grass_light = 0.14;
group_uniforms;

group_uniforms cliff;
uniform vec3 rock_colour : source_color = vec3(0.600, 0.410, 0.285);
uniform sampler2D rock_tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// How many metres a tile of rock covers.
uniform float rock_size = 3.2;
// The shade of the road and the sockets on the grass (ContactShade): the picture, its corner and
// size in the world, and how dark the grass goes. The sun throws a second, longer shade.
uniform sampler2D contact_map : hint_default_black, filter_linear, repeat_disable;
uniform vec2 contact_corner = vec2(0.0);
uniform vec2 contact_size = vec2(1.0);
uniform vec3 contact_colour : source_color = vec3(0.56, 0.55, 0.50);
uniform vec2 contact_throw = vec2(0.17, 0.0);
// The card's torn edge, how many metres of it a strip covers, and how thick the card is.
uniform sampler2D edge_strip : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float edge_length = 1.7;
uniform float edge_light = 1.0;
uniform float cap_deep = 0.24;
group_uniforms;

// The painted strip's colour that leaves the liners as they are.
const vec3 STRIP_LIGHT = vec3(0.80, 0.36, 0.07);

// The tiles' mean colours (linear), so a tile only shades the colour it lies on.
const vec3 GRASS_MEAN = vec3(0.232, 0.277, 0.034);
const vec3 ROCK_MEAN = vec3(0.504, 0.192, 0.049);

varying vec3 at_world;
varying vec3 up_world;

void vertex() {
	PAINTED_VERTEX
	at_world = painted_world;
	up_world = painted_up;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float smooth_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 grass(vec2 p) {
	// one sheet: broad soft shapes of three greens, under painted blades
	float broad = smooth_noise(p / spread) * 0.65 + smooth_noise(p / spread * 2.9 + 17.0) * 0.35;
	vec3 colour = mix(sheet_d, sheet_a, smoothstep(0.2, 0.45, broad));
	colour = mix(colour, sheet_b, smoothstep(0.4, 0.62, broad));
	colour = mix(colour, sheet_c, smoothstep(0.6, 0.85, broad));
	float soft = fwidth(p.x) + fwidth(p.y);
	// the painted blades: their light and shade over the sheet's own green, read twice, turned
	// and at another size, so the tile's repeat does not show
	vec3 near_blades = texture(grass_tile, p / grass_size).rgb;
	vec3 far_blades = texture(grass_tile, mat2(vec2(0.6, 0.8), vec2(-0.8, 0.6)) * p / (grass_size * 1.7)).rgb;
	colour *= mix(vec3(1.0), tile_tone(mix(near_blades, far_blades, 0.35), GRASS_MEAN), grass_depth);
	// a gust passes over as light
	return colour * (1.0 + 0.09 * gust_at(p, breeze_time()));
}

// How deep in the shade of the road or a socket a point of the ground is, 0 to 1.
float resting_shade(vec2 p) {
	float close = texture(contact_map, (p - contact_corner) / contact_size).r;
	float thrown = texture(contact_map, (p - contact_throw - contact_corner) / contact_size).r;
	// a thin line all round, and a soft shadow only on the side away from the sun
	return max(0.45 * smoothstep(0.72, 1.0, close), 0.6 * smoothstep(0.7, 1.0, thrown));
}

// Metres along a wall, on the axis it mostly runs along.
float along_wall(vec3 p, vec3 up) {
	return abs(up.x) > abs(up.z) ? p.z : p.x;
}

// The torn rim, `out_by` 0 at the grass and 1 at its edge: green paper torn back to pale card.
vec3 torn_rim(vec2 p, float out_by, vec3 green) {
	float tear = 0.35 + 0.5 * (smooth_noise(p * 7.0) - 0.5) + 0.3 * (smooth_noise(p * 23.0) - 0.5);
	return mix(green, torn, smoothstep(tear, tear + 0.12, out_by));
}

// The thickness of the card, `down` 0 to 1: torn plies in their own shade (paper/card_edge.webp).
vec3 card_edge(float along, float down) {
	return texture(edge_strip, vec2(along / edge_length, mix(0.12, 0.97, down))).rgb * edge_light;
}

// The rock: tall slabs of folded brown paper (paper/rock.webp), `down` metres under the grass.
vec3 rock(float along, float down, vec3 tint) {
	vec3 colour = rock_colour * tile_tone(texture(rock_tile, vec2(along, down) / rock_size).rgb, ROCK_MEAN);
	// in the shade of the card above, and darker toward the foot, as the builder's kraft says
	colour *= mix(0.3, 1.0, smoothstep(cap_deep * 0.9, cap_deep * 3.4, down));
	return colour * clamp(0.75 + dot(tint, vec3(0.2126, 0.7152, 0.0722)) * 2.8, 0.7, 1.3);
}

void fragment() {
	int part = int(UV.x + 0.5);
	vec3 colour = COLOR.rgb;
	if (part <= 1) {
		colour = grass(at_world.xz);
		if (part == 1) {
			colour = torn_rim(at_world.xz, UV.y, colour);
		} else {
			float own = max(dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722)), 0.02);
			colour *= mix(1.0, clamp(own / grass_light, 0.6, 1.5), keep_light);
			float light = dot(colour, vec3(0.2126, 0.7152, 0.0722));
			colour = mix(colour, COLOR.rgb / own * light, keep_tint);
			colour *= mix(vec3(1.0), contact_colour, resting_shade(at_world.xz));
		}
	} else if (part == 2) {
		vec3 axis = abs(up_world.x) > abs(up_world.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		vec3 ray = edge_ray(normalize(at_world - CAMERA_POSITION_WORLD), up_world, axis);
		vec2 widths = vec2(fwidth(UV.y), fwidth(dot(at_world, axis) / cap_deep));
		colour = card_flutes(dot(at_world, axis), UV.y, cap_deep, ray, widths);
		// fibre and small tears from the painted strip, so the liners are not flat colour
		colour *= mix(vec3(1.0), card_edge(dot(at_world, axis), 0.02) / STRIP_LIGHT, 0.35);
	} else {
		colour = rock(along_wall(at_world, up_world), UV.y, COLOR.rgb);
	}
	PAINTED_PAPER(colour, COLOR.a, 0.0)
}
