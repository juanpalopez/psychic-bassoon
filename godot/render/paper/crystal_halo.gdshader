// The light round the Prism Spire's crystal while it feeds its beam: a soft round glow and a few
// rays that turn, on a square that faces the camera and stands behind the crystal's middle, added to
// what is there.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 light : source_color = vec3(0.0, 0.75, 1.0);
uniform float strength : hint_range(0.0, 2.0) = 0.9;
// How far behind the crystal's middle it stands, in metres, so that it does not veil the tower.
uniform float behind = 0.9;
// How bright it is: 0 asleep, 1 at work (TowerView sets it).
instance uniform float lit : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	vec3 middle = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	middle += normalize(middle) * behind;
	POSITION = PROJECTION_MATRIX * vec4(middle + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0), 1.0);
}

void fragment() {
	float stepped = floor(TIME * 12.0) / 12.0;
	vec2 at = UV * 2.0 - 1.0;
	float out_from = length(at);
	float soft = pow(clamp(1.0 - out_from, 0.0, 1.0), 2.0);
	float rays = 0.5 + 0.5 * cos(atan(at.y, at.x) * 6.0 + stepped * 1.5);
	float throb = 0.9 + 0.1 * sin(stepped * 9.0);
	ALBEDO = light * soft * (0.75 + 0.5 * rays) * throb * strength * lit;
}
