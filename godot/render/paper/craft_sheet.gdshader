// A tower covered from the sheet of painted materials (assets-src/papercraft/craft_sheet.py:
// wood, thread, card, parchment and paint cut from the owner's art), with the tone of each face
// in its vertex colour: the matte painted paper of painted.gdshaderinc. Every part of every
// such tower shares this one material and its one map.
shader_type spatial;
render_mode cull_disabled;

// the towers move their parts: the fibre stays on the model
#define PAINTED_OBJECT_SPACE
#include "res://render/paper/painted.gdshaderinc"

uniform sampler2D sheet : source_color, filter_linear_mipmap, hint_default_white;
// How much the art's colours are lifted to sit with the valley's palette.
uniform float lift : hint_range(0.5, 2.0) = 1.4;

void vertex() {
	PAINTED_VERTEX
}

void fragment() {
	PAINTED_PAPER(texture(sheet, UV).rgb * COLOR.rgb * lift, 1.0, 0.0)
}
