// The terraces as cut paper (owner's target, 2026-12-23): each top is one crumpled sheet of green
// paper on corrugated card, torn along its edge, over cliffs of tall folded slabs of brown paper.
// UV says what a face is part of (TerraceBuilder.PART_*).
// The builder's vertex colour still tints it (terrace, dry and shaded grass, the depth of a
// wall) and its alpha is the baked contact. Nothing reads the screen; the light is the painted
// paper's (painted.gdshaderinc).
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"
#include "res://render/paper/breeze.gdshaderinc"

group_uniforms sheet;
// The sheet's greens, from its lit parts to its shaded ones, and the pale card in a torn edge.
uniform vec3 sheet_a : source_color = vec3(0.345, 0.447, 0.184);
uniform vec3 sheet_b : source_color = vec3(0.384, 0.478, 0.196);
uniform vec3 sheet_c : source_color = vec3(0.427, 0.502, 0.212);
uniform vec3 sheet_d : source_color = vec3(0.314, 0.420, 0.180);
uniform vec3 torn : source_color = vec3(0.780, 0.690, 0.330);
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

group_uniforms cliff;
uniform vec3 card_light : source_color = vec3(0.780, 0.560, 0.330);
uniform vec3 card_dark : source_color = vec3(0.200, 0.110, 0.070);
uniform vec3 rock_light : source_color = vec3(0.700, 0.500, 0.345);
uniform vec3 rock_dark : source_color = vec3(0.480, 0.330, 0.235);
// A flute's and a slab's width and how thick the card is (metres), and how far slabs turn.
uniform float flute_width = 0.2;
uniform float slab_width = 0.75;
uniform float cap_deep = 0.15;
uniform float slab_lean : hint_range(0.0, 1.0) = 0.45;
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

// Metres along a wall, on the axis it mostly runs along.
float along_wall(vec3 p, vec3 up) {
	return abs(up.x) > abs(up.z) ? p.z : p.x;
}

// The torn rim, `out_by` 0 at the grass and 1 at its edge: green paper torn back to pale card.
vec3 torn_rim(vec2 p, float out_by, vec3 green) {
	float tear = 0.35 + 0.5 * (smooth_noise(p * 7.0) - 0.5) + 0.3 * (smooth_noise(p * 23.0) - 0.5);
	return mix(green, torn, smoothstep(tear, tear + 0.12, out_by));
}

// The thickness of the card, `down` 0 to 1: a zigzag web between two liners.
vec3 card_edge(float along, float down) {
	float zigzag = abs(fract(along / flute_width) * 2.0 - 1.0);
	float web = abs((down - 0.14) / 0.72 - zigzag);
	float fine = fwidth(along) / flute_width;
	float hole = smoothstep(0.2, 0.36, web) * step(0.14, down) * step(down, 0.86);
	hole = mix(hole, 0.4, smoothstep(0.3, 0.9, fine));
	return mix(card_light, card_dark, hole * 0.88) * (down < 0.14 ? 1.18 : 1.0);
}

// The rock: tall slabs of folded brown paper, each its own tone, a pale crease between two.
// `lean` is how far this slab turns to one side.
vec3 rock(float along, float down, vec3 tint, out float lean) {
	float bent = along + (smooth_noise(vec2(along * 0.9, down * 0.8)) - 0.5) * 0.7;
	float slab = floor(bent / slab_width);
	float within = fract(bent / slab_width);
	float cut = 0.3 + 0.4 * hash(vec2(slab, 5.1));
	// a slanted fold splits a slab in two
	float side = step(cut + (hash(vec2(slab, 8.3)) - 0.5) * 0.5 * down, within);
	float own = hash(vec2(slab * 2.0 + side, 2.7));
	lean = own * 2.0 - 1.0;
	float soft = fwidth(bent) / slab_width;
	float crease = 1.0 - smoothstep(0.012, 0.03 + soft, min(within, 1.0 - within));
	vec3 colour = mix(rock_dark, rock_light, 0.25 + 0.6 * own);
	colour = mix(colour, rock_light * 1.2, crease * 0.35 * (1.0 - smoothstep(0.1, 0.4, soft)));
	// in the shade of the card above, and darker toward the foot, as the builder's kraft says
	colour *= mix(0.55, 1.0, smoothstep(cap_deep * 0.8, cap_deep * 3.0, down));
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
		}
	} else if (part == 2) {
		colour = card_edge(along_wall(at_world, up_world), UV.y);
	} else {
		float lean;
		colour = rock(along_wall(at_world, up_world), UV.y, COLOR.rgb, lean);
		vec3 side = normalize(vec3(-up_world.z, 0.35 * lean, up_world.x));
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(side * lean * slab_lean, 0.0)).xyz);
	}
	PAINTED_PAPER(colour, COLOR.a, 0.0)
}
