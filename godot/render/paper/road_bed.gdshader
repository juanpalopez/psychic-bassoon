// The road bed (#325, docs/art/STYLE.md): packed earth in warm sand with a hint of flagstones,
// a darker worn edge and a paper lip along each side. The mesh gives UV.y across the bed, from
// -1 at one outer edge through 0 in the middle to 1 at the other (the Heartstone's yard gives the
// distance out from its middle, 0 to 1). The flagstones are laid in world space, so the bed and
// the yard share one paving. Nothing reads the screen, so Compatibility, Mobile and Forward+ draw
// it the same; a few mixes and one noise read a pixel. It is lit as the painted paper every lit
// surface shares (painted.gdshaderinc); the haze is the Environment's fog, as on the terrain.
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"

group_uniforms road;
// The sand, its worn edge, the joints between flagstones and the lip's outer face, where the bed
// meets the grass. The palette is TerrainPalette (ROAD, ROAD_EDGE, ROAD_JOINT, ROAD_LIP), which
// RoadBedBuilder sets here; nothing is written twice.
uniform vec3 road_light : source_color;
uniform vec3 road_edge : source_color;
uniform vec3 joint_colour : source_color;
uniform vec3 lip_colour : source_color;
// Where across the bed (share of the half width) the wear starts and where it is full.
uniform float wear_from : hint_range(0.0, 1.0) = 0.7;
uniform float wear_to : hint_range(0.0, 1.0) = 0.86;
// Flagstones: their size in cells, how much the joints show, and how much each stone's tone strays.
uniform float stone_size = 0.85;
uniform float joints : hint_range(0.0, 1.0) = 0.6;
// Where the curb's outer face starts across the bed (the builder sets it), and a flute's width.
uniform float face_from : hint_range(0.0, 1.0) = 0.98;
uniform float flute_width = 0.2;
uniform float stone_tone : hint_range(0.0, 0.3) = 0.09;
group_uniforms;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	PAINTED_VERTEX
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float smooth_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(cell).x, hash2(cell + vec2(1.0, 0.0)).x, f.x),
			mix(hash2(cell + vec2(0.0, 1.0)).x, hash2(cell + vec2(1.0, 1.0)).x, f.x), f.y);
}

void fragment() {
	float across = abs(UV.y);
	vec2 at = world_pos.xz;
	// how far cuts and tears stray: a slow wander and a finer raggedness
	vec2 wander = vec2(smooth_noise(at * 2.3), smooth_noise(at * 2.3 + 40.0)) - 0.5;
	vec2 ragged = vec2(smooth_noise(at * 11.0), smooth_noise(at * 11.0 + 80.0)) - 0.5;
	// the torn border: a crisp ragged step from the bed to darker card
	float reach = across + wander.x * 0.05 + ragged.x * 0.045;
	float soft = fwidth(reach);
	float border = smoothstep(wear_to, wear_to + soft, reach);
	vec3 colour = mix(mix(road_light, joint_colour, 0.45), road_edge * 0.85, border);
	colour *= 1.0 - 0.22 * smoothstep(wear_to - 0.1, wear_to, reach) * (1.0 - border);
	// cut-paper cobbles, each a cell of a jittered grid drawn in from its neighbours
	vec2 p = at / stone_size + wander * 0.3 + ragged * 0.1;
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	float near = 8.0;
	vec2 to_near = vec2(0.0);
	vec2 stone = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 step_to = vec2(float(i), float(j));
			vec2 to = step_to + 0.15 + 0.7 * hash2(cell + step_to) - inside;
			float d = dot(to, to);
			if (d < near) {
				near = d;
				to_near = to;
				stone = cell + step_to;
			}
		}
	}
	float gap = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 step_to = vec2(float(i), float(j));
			vec2 to = step_to + 0.15 + 0.7 * hash2(cell + step_to) - inside;
			if (dot(to - to_near, to - to_near) > 1e-5) {
				gap = min(gap, dot(0.5 * (to_near + to), normalize(to - to_near)));
			}
		}
	}
	vec2 own = hash2(stone + 41.0);
	float width = fwidth(p.x) + fwidth(p.y);
	float fade = (1.0 - smoothstep(0.3, 0.9, width)) * (1.0 - smoothstep(wear_from, wear_to, reach));
	float cut = 0.06 + 0.17 * own.x * own.x;
	float on_stone = smoothstep(cut, cut + 0.02 + width * 0.6, gap);
	// its shadow on the bed, then the stone with a pale cut edge
	colour = mix(colour, joint_colour, joints * 0.55 * smoothstep(cut - 0.09, cut, gap) * fade);
	vec3 face = road_light * (1.06 + (own.y - 0.5) * 2.0 * stone_tone);
	face = mix(face * 1.14, face, smoothstep(cut, cut + 0.08 + width, gap));
	colour = mix(colour, face, on_stone * fade);
	// the curb's outer face, past its crest: the corrugated edge of the card the road is cut from
	float down = clamp((across - face_from) / (1.0 - face_from), 0.0, 1.0);
	float zigzag = abs(fract(UV.x / flute_width) * 2.0 - 1.0);
	float hole = smoothstep(0.2, 0.36, abs(down - zigzag)) * step(0.12, down);
	hole = mix(hole, 0.4, smoothstep(0.3, 0.9, fwidth(UV.x) / flute_width));
	vec3 face_colour = mix(road_edge, lip_colour * 0.45, hole);
	colour = mix(colour, face_colour, step(0.001, down));
	// a pale torn line along the crest
	colour = mix(colour, road_light * 1.15, border * (1.0 - step(0.001, down)) * smoothstep(face_from - 0.022, face_from, reach));
	PAINTED_PAPER(colour, 1.0, 0.0)
}
