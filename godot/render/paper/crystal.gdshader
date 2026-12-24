// The Blot's crystals: painted card that glows from inside, most toward the tips, each cluster
// breathing in its own time. The stone at the foot, which has no purple in it, stays plain.
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"

uniform vec3 glow : source_color = vec3(0.62, 0.22, 1.0);
uniform float energy = 1.1;
uniform float motion : hint_range(0.0, 1.0) = 1.0;

varying float tip;
varying float beat;

void vertex() {
	PAINTED_VERTEX
	tip = VERTEX.y;
	beat = 0.8 + 0.2 * motion * sin(TIME * 1.4 + float(INSTANCE_ID) * 2.3);
}

void fragment() {
	vec3 base = COLOR.rgb;
	PAINTED_PAPER(base, COLOR.a, 0.0)
	float purple = smoothstep(1.4, 2.4, base.b / max(base.g, 0.001));
	EMISSION += (base * 1.5 + glow * 0.08) * purple * energy * beat * mix(0.2, 1.0, smoothstep(0.1, 1.0, tip));
}
