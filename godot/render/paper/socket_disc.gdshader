// A socket: a round disc of thick card with a stitched edge, on which a tower is built.
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"

uniform vec3 card : source_color = vec3(0.690, 0.555, 0.420);
uniform vec3 card_edge : source_color = vec3(0.420, 0.270, 0.150);
uniform vec3 thread : source_color = vec3(0.960, 0.900, 0.760);
// The disc's radius and where the stitches run (metres), and how many there are.
uniform float radius = 0.88;
uniform float stitch_at = 0.74;
uniform float stitches = 26.0;

varying vec3 place;

void vertex() {
	PAINTED_VERTEX
	place = VERTEX;
}

void fragment() {
	float out_from = length(place.xz);
	float turn = atan(place.z, place.x) / TAU * stitches;
	float soft = fwidth(out_from);
	float dash = smoothstep(0.2, 0.24, abs(fract(turn) - 0.5));
	float line = 1.0 - smoothstep(0.016, 0.016 + soft, abs(out_from - stitch_at));
	float dent = 1.0 - smoothstep(0.02, 0.06 + soft, abs(out_from - stitch_at));
	vec3 colour = card * (1.0 - 0.15 * dent);
	colour = mix(colour, thread, line * dash);
	colour = mix(colour, card * 1.12, smoothstep(radius - 0.035, radius - 0.02, out_from));
	// the side of the card shows its layers
	float upright = step(0.0001, 0.05 - place.y);
	colour = mix(colour, card_edge * (1.0 + 0.5 * step(0.5, fract(place.y * 45.0))), upright);
	PAINTED_PAPER(colour, 1.0, 0.0)
}
