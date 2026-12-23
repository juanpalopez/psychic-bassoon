// The tufts of cut-paper grass: painted paper in the vertex colours that bends with the breeze,
// the tip most and the root not at all, each tuft a little out of step with the next.
shader_type spatial;
// a blade is one triangle, seen from both sides
render_mode cull_disabled;

#include "res://render/paper/painted.gdshaderinc"
#include "res://render/paper/breeze.gdshaderinc"

// How far a tip leans (metres): always a little, and more in a gust.
uniform float idle = 0.02;
uniform float lean = 0.11;
// A blade's height (metres) at scale 1.
uniform float blade = 0.3;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float time = breeze_time();
	float bend = pow(clamp(VERTEX.y / blade, 0.0, 1.5), 1.5);
	float flutter = sin(time * 4.3 + root.x * 5.1 + root.z * 3.7);
	float far = (idle * flutter * breeze + lean * gust_at(root.xz, time) * (0.85 + 0.15 * flutter)) * bend;
	PAINTED_VERTEX
	// in the world, so every tuft leans the same way however it is turned
	vec3 leaned = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + vec3(0.86, -0.25, 0.5) * far;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(leaned, 1.0)).xyz;
}

void fragment() {
	PAINTED_PAPER(COLOR.rgb, COLOR.a, 0.0)
}
