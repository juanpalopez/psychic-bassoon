// A socket: a round disc of pressed cork on layered card, stitched round its edge, with the
// crown pressed into its middle (paper/socket.webp), on which a tower is built. The crown stands
// upright on the screen, whichever way the camera turns the board.
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"

uniform sampler2D disc_top : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// The torn edge of the card, and how many times it goes round the disc.
uniform sampler2D edge_strip : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float edge_turns = 3.0;
uniform float side_light = 1.7;
// The disc's radius and height (metres), which the board sets, and how bright the cork is.
uniform float radius = 0.88;
uniform float height = 0.1;
uniform float brightness = 0.86;
uniform float fade : hint_range(0.0, 1.0) = 0.3;
uniform float depth = 1.3;

const float CORK_LIGHT = 0.42;

varying vec3 place;

void vertex() {
	PAINTED_VERTEX
	place = VERTEX;
}

void fragment() {
	// across the screen and toward the camera, on the ground
	vec2 right = normalize(INV_VIEW_MATRIX[0].xz);
	vec2 at = vec2(dot(place.xz, right), dot(place.xz, vec2(-right.y, right.x))) / radius;
	vec3 top = texture(disc_top, at * 0.496 + 0.5).rgb;
	// the pressed lines deeper and the cork paler than painted, so the crown reads from afar
	float light = dot(top, vec3(0.2126, 0.7152, 0.0722));
	top = mix(top, vec3(light), fade) * pow(light / CORK_LIGHT, depth) * brightness;
	// the side of the disc shows the card's torn layers, darkest at its foot
	float turn = atan(place.z, place.x) / TAU * edge_turns;
	float down = clamp(1.0 - place.y / height, 0.0, 1.0);
	vec3 side = textureLod(edge_strip, vec2(turn, mix(0.12, 0.74, down)), 1.0).rgb * side_light;
	vec3 colour = mix(top, side, step(0.002, height - place.y));
	PAINTED_PAPER(colour, 1.0, 0.0)
}
