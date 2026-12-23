// The terraces as cut paper (owner's target, 2026-12-23): each top is one crumpled sheet of green
// paper, the walls are stacked corrugated card, its flutes showing under each layer.
// The builder's vertex colour still tints it (terrace, dry and shaded grass, the depth of a
// wall) and its alpha is the baked contact. Nothing reads the screen; the light is the painted
// paper's (painted.gdshaderinc).
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"
#include "res://render/paper/breeze.gdshaderinc"

group_uniforms sheet;
// The sheet's greens, from its lit parts to its shaded ones.
uniform vec3 sheet_a : source_color = vec3(0.345, 0.447, 0.184);
uniform vec3 sheet_b : source_color = vec3(0.384, 0.478, 0.196);
uniform vec3 sheet_c : source_color = vec3(0.427, 0.502, 0.212);
uniform vec3 sheet_d : source_color = vec3(0.314, 0.420, 0.180);
// How broad its shapes are and how wide a crumpled facet is (metres), and how much one shows.
uniform float spread = 9.0;
uniform float crumple = 0.9;
uniform float crumple_tone : hint_range(0.0, 0.5) = 0.13;
// How much of the vertex colour's own hue and light is kept, so a terrace, dirt and rocky ground
// stay apart, and the light (linear luminance) of the meadow's grass there.
uniform float keep_tint : hint_range(0.0, 1.0) = 0.4;
uniform float keep_light : hint_range(0.0, 1.0) = 0.8;
uniform float grass_light = 0.14;
group_uniforms;

group_uniforms card;
uniform vec3 card_light : source_color = vec3(0.620, 0.430, 0.285);
uniform vec3 card_dark : source_color = vec3(0.230, 0.140, 0.095);
// One layer of card (metres), the share of it that shows its flutes, and a flute's width.
uniform float layer_height = 0.375;
uniform float flute_share : hint_range(0.0, 1.0) = 0.34;
uniform float flute_width = 0.15;
group_uniforms;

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
	// one sheet: broad soft shapes of three greens, and the creases of crumpled paper
	float broad = smooth_noise(p / spread) * 0.65 + smooth_noise(p / spread * 2.9 + 17.0) * 0.35;
	vec3 colour = mix(sheet_d, sheet_a, smoothstep(0.2, 0.45, broad));
	colour = mix(colour, sheet_b, smoothstep(0.4, 0.62, broad));
	colour = mix(colour, sheet_c, smoothstep(0.6, 0.85, broad));
	float soft = fwidth(p.x) + fwidth(p.y);
	// facets of the crumpled sheet: each cell of a skewed grid leans its own way
	vec2 skew = p / crumple + (vec2(smooth_noise(p * 1.7), smooth_noise(p * 1.7 + 31.0)) - 0.5) * 0.9;
	vec2 fold = fract(skew);
	vec2 facet = floor(skew) * 2.0 + vec2(step(fold.x, fold.y), 0.0);
	colour *= 1.0 + crumple_tone * (hash(facet + 4.4) - 0.5) * (1.0 - smoothstep(0.1, 0.5, soft));
	// little snips in the sheet, folded up like blades: a light side and a dark one
	vec2 snip = floor(p / 0.42);
	vec2 root = (snip + 0.25 + 0.5 * vec2(hash(snip + 2.2), hash(snip + 6.6))) * 0.42;
	vec2 from_root = (p - root) / 0.42;
	float tall = -from_root.y + 0.35 * abs(from_root.x);
	float half_width = 0.07 * (1.0 - clamp(tall / 0.4, 0.0, 1.0));
	float on_snip = step(hash(snip + 8.8), 0.55) * step(0.0, tall)
			* (1.0 - smoothstep(half_width, half_width + 0.03,
			abs(from_root.x + 0.3 * tall * (hash(snip) - 0.5))));
	on_snip *= 1.0 - smoothstep(0.03, 0.09, soft);
	colour *= 1.0 + on_snip * (from_root.x > 0.0 ? -0.2 : 0.2);
	// a gust passes over as light
	return colour * (1.0 + 0.09 * gust_at(p, breeze_time()));
}

vec3 wall(vec3 p, vec3 up, vec3 tint) {
	vec2 side = normalize(vec2(-up.z, up.x) + vec2(1e-5, 0.0));
	float along = dot(p.xz, side);
	float height = p.y / layer_height;
	float down = 1.0 - fract(height);
	float soft = fwidth(height) + 0.01;
	// the flutes: a zigzag web between two liners
	float in_flutes = 1.0 - smoothstep(flute_share, flute_share + soft, down);
	float zigzag = abs(fract(along / flute_width) * 2.0 - 1.0);
	float web = abs(down / flute_share - zigzag);
	float fine = fwidth(along) / flute_width;
	float hole = smoothstep(0.16, 0.34, web) * (1.0 - smoothstep(0.25, 0.8, fine));
	hole = mix(hole, 0.45, smoothstep(0.25, 0.8, fine));
	float liner = 1.0 - smoothstep(0.05, 0.05 + soft, min(down, abs(down - flute_share)));
	vec3 card = card_light * (0.92 + 0.12 * hash(vec2(floor(height), 2.0)));
	card = mix(card, card_dark, in_flutes * hole * 0.9);
	card = mix(card, card_light * 1.18, liner * 0.6);
	// deeper is darker, as the builder's kraft says
	float light = dot(tint, vec3(0.2126, 0.7152, 0.0722));
	card *= clamp(0.75 + light * 2.4, 0.6, 1.35);
	// the soil under the grass is darker than any kraft and keeps its own colour
	return mix(tint, card, smoothstep(0.03, 0.045, light));
}

void fragment() {
	bool top = up_world.y > 0.6;
	vec3 colour;
	if (top) {
		colour = grass(at_world.xz);
		float own = max(dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722)), 0.02);
		colour *= mix(1.0, clamp(own / grass_light, 0.6, 1.5), keep_light);
		float light = dot(colour, vec3(0.2126, 0.7152, 0.0722));
		colour = mix(colour, COLOR.rgb / own * light, keep_tint);
	} else {
		colour = wall(at_world, up_world, COLOR.rgb);
	}
	PAINTED_PAPER(colour, COLOR.a, 0.0)
}
