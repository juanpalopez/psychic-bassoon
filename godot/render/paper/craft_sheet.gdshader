// A tower covered from the sheet of painted materials (assets-src/papercraft/craft_sheet.py:
// wood, thread, card, parchment and paint cut from the owner's art), with the tone of each face
// in its vertex colour: the matte painted paper of painted.gdshaderinc. Every part of every
// such tower shares this one material and its one map.
//
// What a level adds to a tower is in the same mesh, so it costs no draw call: UV2.x holds a code
// (0 always, 1 from level II, 2 from level III, 3 only at level II, 4 the paper puff at a barrel's
// mouth, 5 only at level I, 6 a ball that grows with the level) and the instance's `tier` says
// which of them show. A hidden part folds up in one point.
// A model without a UV2 shows everything.
// UV2.y holds what a Prism Spire does at work: 2 its crystal, 3 to 7 the steps of a yarn from the
// bobbin up, along which bright bands run, 8 a bobbin, which turns on its peg, 9 what the crystal
// shines on.
shader_type spatial;
render_mode cull_disabled;

// the towers move their parts: the fibre stays on the model
#define PAINTED_OBJECT_SPACE
#include "res://render/paper/painted.gdshaderinc"

uniform sampler2D sheet : source_color, filter_linear_mipmap, hint_default_white;
// How much the art's colours are lifted to sit with the valley's palette.
uniform float lift : hint_range(0.5, 2.0) = 1.4;

// The tower's level, from 0 (TowerView sets it).
instance uniform int tier : hint_range(0, 2) = 0;
// How far the puff has spread from the barrel's axis: 0 is folded away.
instance uniform float puff : hint_range(0.0, 1.0) = 0.0;

// How bright a Prism Spire's crystal and threads are, and the count of its poses.
instance uniform float lit : hint_range(0.0, 1.0) = 1.0;
instance uniform int beat = 0;
// How far a bobbin has turned on its peg, in radians.
instance uniform float reel = 0.0;

group_uniforms prism_spire;
uniform vec3 crystal : source_color = vec3(0.0, 0.72, 0.92);
uniform vec3 crystal_asleep : source_color = vec3(0.12, 0.42, 0.50);
uniform float crystal_glow : hint_range(0.0, 4.0) = 0.7;
// How grey a thread is asleep, and how bright the band on it at work.
uniform float thread_dull : hint_range(0.0, 1.0) = 0.8;
uniform float thread_glow : hint_range(0.0, 2.0) = 0.55;
uniform float shine : hint_range(0.0, 2.0) = 0.7;
group_uniforms;

// How far from the middle a bobbin's peg stands (PS_RIM in tower_prism_spire.py).
const float PEG = 0.41;

varying flat int lights;

// How big a tower's paper ball is at each level (TM_BALLS in tower_thimble_mortar.py).
const float BALL_SIZE[3] = {1.0, 1.16, 1.32};

void vertex() {
	int part = int(UV2.x + 0.5);
	lights = int(UV2.y + 0.5);
	if ((part == 1 && tier < 1) || (part == 2 && tier < 2) || (part == 3 && tier != 1)
			|| (part == 5 && tier != 0)) {
		VERTEX = vec3(0.0);
	} else if (part == 4) {
		VERTEX = puff > 0.0 ? VERTEX * vec3(puff, 1.0, puff) : vec3(0.0);
	} else if (part == 6) {
		VERTEX *= BALL_SIZE[tier];
	}
	if (lights == 8) {
		// each bobbin stands on one of the four half axes
		vec2 peg = abs(VERTEX.x) > abs(VERTEX.z) ? vec2(sign(VERTEX.x), 0.0) : vec2(0.0, sign(VERTEX.z));
		mat2 turned = mat2(vec2(cos(reel), sin(reel)), vec2(-sin(reel), cos(reel)));
		VERTEX.xz = turned * (VERTEX.xz - peg * PEG) + peg * PEG;
		NORMAL.xz = turned * NORMAL.xz;
	}
	PAINTED_VERTEX
}

void fragment() {
	vec3 paint = texture(sheet, UV).rgb * COLOR.rgb * lift;
	vec3 glow = vec3(0.0);
	if (lights == 2) {
		// the facets' own tones are in the vertex colour's green, the paper's grain in the sheet
		paint = mix(crystal_asleep, crystal, lit) * COLOR.g * texture(sheet, UV).g * 1.3;
		glow = paint * crystal_glow * lit;
	} else if (lights == 9) {
		glow = crystal * shine * lit * (0.4 + 0.6 * paint);
	} else if (lights > 2 && lights < 8) {
		float grey = dot(paint, vec3(0.3, 0.5, 0.2)) * 0.6;
		paint = mix(paint, mix(vec3(grey), paint, 1.0 - thread_dull), 1.0 - lit);
		// two steps of the five are lit, and near the crystal the light takes its colour
		int step_on = (beat - (lights - 3) + 5) % 5;
		vec3 bright = mix(paint * 1.5 + 0.04, crystal, pow(float(lights - 3) / 4.0, 2.0) * 0.8);
		float on = step_on < 2 ? lit : 0.0;
		paint = mix(paint, bright, on * 0.5);
		glow = bright * thread_glow * on;
	}
	PAINTED_PAPER(paint, 1.0, 0.0)
	EMISSION = glow;
}
