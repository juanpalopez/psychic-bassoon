// The Blot's door in the stone portal: a hole of nearly black ink, with faint violet currents
// sinking into it near the stones. The ring of energy (portal_ring.gdshader) burns round it.
shader_type spatial;
render_mode unshaded;

#include "res://render/paper/portal_noise.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.045, 0.015, 0.09);
uniform vec3 ink : source_color = vec3(0.32, 0.10, 0.62);
uniform float motion : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float out_from = length(at);
	float turn = out_from * 2.5 - TIME * motion * 0.35;
	vec2 wound = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * at;
	float current = portal_noise(vec3(wound * 3.5, out_from * 3.0 + TIME * motion * 0.8));
	ALBEDO = mix(deep, ink, smoothstep(0.45, 0.8, current) * smoothstep(0.25, 1.0, out_from));
}
