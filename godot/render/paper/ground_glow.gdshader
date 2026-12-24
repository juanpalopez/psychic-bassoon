// The light a glowing thing throws on the ground round it: a soft round patch, added to what is
// there, so it needs no lamp.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform vec3 glow : source_color = vec3(0.45, 0.14, 0.85);
uniform float energy = 0.45;

void fragment() {
	float fade = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = glow * energy * fade * fade;
}
