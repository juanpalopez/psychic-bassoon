// Scraps of glowing paper that drift up and out of the Blot's door. Each quad of the MultiMesh
// is one scrap: its place in the drift comes from its number and the time, so nothing is
// simulated. The mesh is the portal's own size, its door looking along x.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

uniform vec3 glow : source_color = vec3(0.80, 0.45, 1.0);
uniform float energy = 1.8;
uniform float life = 2.8;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	float time = floor(TIME * 12.0) / 12.0;
	float age = fract(time / life + hash(id));
	vec3 at = vec3(0.04 + age * (0.15 + 0.5 * hash(id + 7.0)),
			0.15 + 0.5 * hash(id + 3.0) + age * age * 0.5,
			(hash(id + 5.0) - 0.5) * 0.55 + 0.05 * sin(time * 2.0 + id));
	// it grows, then shrinks away, always facing the camera
	float size = 0.022 * (0.6 + 0.8 * hash(id + 9.0)) * sin(age * PI);
	vec4 middle = MODELVIEW_MATRIX * vec4(at, 1.0);
	middle.xy += VERTEX.xy * size * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * middle;
}

void fragment() {
	ALBEDO = glow * energy;
}
