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

// How big a tower's paper ball is at each level (TM_BALLS in tower_thimble_mortar.py).
const float BALL_SIZE[3] = {1.0, 1.16, 1.32};

void vertex() {
	int part = int(UV2.x + 0.5);
	if ((part == 1 && tier < 1) || (part == 2 && tier < 2) || (part == 3 && tier != 1)
			|| (part == 5 && tier != 0)) {
		VERTEX = vec3(0.0);
	} else if (part == 4) {
		VERTEX = puff > 0.0 ? VERTEX * vec3(puff, 1.0, puff) : vec3(0.0);
	} else if (part == 6) {
		VERTEX *= BALL_SIZE[tier];
	}
	PAINTED_VERTEX
}

void fragment() {
	PAINTED_PAPER(texture(sheet, UV).rgb * COLOR.rgb * lift, 1.0, 0.0)
}
