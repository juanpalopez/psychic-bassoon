// The star where the Prism Spire's beam hits: four points, turned by an eighth of a round at each
// pose, on a square that faces the camera and stands a little before the foe.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 core : source_color = vec3(0.97, 1.0, 1.0);
uniform vec3 light : source_color = vec3(0.373, 0.94, 1.0);
// How far it stands before the foe, in metres.
uniform float before = 0.45;

void vertex() {
	float turn = mod(floor(TIME * 12.0), 2.0) * PI / 4.0;
	vec2 at = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	vec3 middle = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// the square is one wide and the star reaches out to its edges
	float size = length(MODEL_MATRIX[0].xyz) * 2.0;
	vec3 seen = middle - normalize(middle) * before + vec3(at * size, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
}

void fragment() {
	vec2 at = abs(UV * 2.0 - 1.0);
	// a four-pointed star: near the axes it reaches far, between them it does not
	float star = pow(at.x, 0.6) + pow(at.y, 0.6);
	ALBEDO = mix(light, core, 1.0 - smoothstep(0.7, 0.85, star));
	ALPHA = 1.0 - smoothstep(0.94, 1.0, star);
}
