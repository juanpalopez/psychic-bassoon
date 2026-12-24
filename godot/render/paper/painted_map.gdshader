// A model with its colours in one painted map (the Knight, the foes with no clips yet): the matte painted paper of
// painted.gdshaderinc, so it takes the sun and the cool fill like the rest of the valley.
shader_type spatial;

// it walks: the fibre stays on the model
#define PAINTED_OBJECT_SPACE
#include "res://render/paper/painted.gdshaderinc"

uniform sampler2D colour_map : source_color, filter_linear_mipmap;
// The map is darker than the valley's palette: how much it is lifted, and how much of it shows
// where no light reaches, so the knight reads at gameplay distance.
uniform float lift : hint_range(0.5, 2.0) = 1.3;
uniform float glow : hint_range(0.0, 1.0) = 0.12;

void vertex() {
	PAINTED_VERTEX
}

void fragment() {
	// the instance colour darkens a hurt foe
	vec3 paint = texture(colour_map, UV).rgb * lift * COLOR.rgb;
	PAINTED_PAPER(paint, 1.0, 0.0)
	// a model marks what glows in its vertex alpha: 1 is card, less shines more
	EMISSION = paint * (glow + 1.0 - COLOR.a);
}
