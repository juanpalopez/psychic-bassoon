// The road bed (#325, docs/art/STYLE.md): painted flagstones of card on warm sand, between two
// raised curbs of corrugated card. The mesh gives UV.y across the bed, from
// -1 at one outer edge through 0 in the middle to 1 at the other (the Heartstone's yard gives the
// distance out from its middle, 0 to 1). The flagstones are laid in world space, so the bed and
// the yard share one paving. Nothing reads the screen, so Compatibility, Mobile and Forward+ draw
// it the same; a few mixes and texture reads a pixel. It is lit as the painted paper every lit
// surface shares (painted.gdshaderinc); the haze is the Environment's fog, as on the terrain.
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"
#include "res://render/paper/tile_tone.gdshaderinc"
#include "res://render/paper/card_flutes.gdshaderinc"

group_uniforms road;
// The sand, its worn edge, the joints between flagstones and the lip's outer face, where the bed
// meets the grass. The palette is TerrainPalette (ROAD, ROAD_EDGE, ROAD_JOINT, ROAD_LIP), which
// RoadBedBuilder sets here; nothing is written twice.
uniform vec3 road_light : source_color;
uniform vec3 road_edge : source_color;
uniform vec3 joint_colour : source_color;
uniform vec3 lip_colour : source_color;
// Where across the bed (share of the half width) the curb starts.
uniform float wear_to : hint_range(0.0, 1.0) = 0.86;
// The painted road (paper/road.webp), how many metres a tile covers, how deep its shading is and
// how dark the bed is under the curb.
uniform sampler2D road_tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float road_size = 3.4;
uniform float stone_depth = 1.25;
uniform float curb_shade : hint_range(0.0, 1.0) = 0.45;
// Where the curb's outer face starts across the bed (the builder sets it), and the card's torn
// edge (paper/card_edge.webp) with how many metres of it a strip covers.
uniform float face_from : hint_range(0.0, 1.0) = 0.98;
uniform sampler2D edge_strip : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float edge_length = 1.7;
// How thick the card of the curb is drawn (metres).
uniform float curb_thick = 0.16;
uniform float side_light = 2.2;
group_uniforms;

const vec3 ROAD_MEAN = vec3(0.790, 0.426, 0.146);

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
	// the painted flagstones, with their own cut edges and contact shadows
	vec3 stones = tile_tone(texture(road_tile, at / road_size).rgb, ROAD_MEAN);
	colour = mix(colour, road_light * 0.82 * pow(stones, vec3(stone_depth)), 1.0 - border);
	// the shade the raised curb keeps on the bed beside it
	colour *= 1.0 - curb_shade * smoothstep(wear_to - 0.13, wear_to, reach) * (1.0 - border);
	// the curb's outer face, past its crest: the corrugated edge of the card the road is cut from
	float down = clamp((across - face_from) / (1.0 - face_from), 0.0, 1.0);
	float crest = clamp((reach - wear_to) / (face_from - wear_to), 0.0, 1.0);
	float strip = mix(0.02 + crest * 0.09, mix(0.13, 0.74, down), step(0.001, down));
	vec3 torn = textureGrad(edge_strip, vec2(UV.x / edge_length, strip),
			vec2(dFdx(UV.x) / edge_length, 0.0), vec2(dFdy(UV.x) / edge_length, 0.0)).rgb;
	// a little paler than the strip, as the sun-bleached road is
	torn = mix(torn, vec3(dot(torn, vec3(0.2126, 0.7152, 0.0722))), 0.2);
	// the side turns from the sun: lift it, or it draws as a dark line round the road
	torn *= mix(1.0, side_light, step(0.001, down));
	// the face itself is the card cut through: hollow flutes, as on the cliffs
	vec3 out_way = normalize(vec3(painted_up.x, 0.0, painted_up.z) + vec3(1e-4, 0.0, 0.0));
	vec3 axis = vec3(-out_way.z, 0.0, out_way.x);
	axis *= sign(dot(dFdx(world_pos), axis) * dFdx(UV.x) + dot(dFdy(world_pos), axis) * dFdy(UV.x) + 1e-9);
	vec3 ray = edge_ray(normalize(world_pos - CAMERA_POSITION_WORLD), out_way, axis);
	vec3 flutes = card_flutes(UV.x, down, curb_thick, ray) * side_light;
	torn = mix(torn, flutes, smoothstep(0.0, 0.02, down));
	colour = mix(colour, torn, border);
	PAINTED_PAPER(colour, 1.0, 0.0)
}
