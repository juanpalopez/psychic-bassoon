// A health bar quad that always faces the camera. Each bar is two instances of one quad
// (a dark track and a coloured fill); the instance colour is the bar's colour.
// INSTANCE_CUSTOM.x shifts the quad sideways on the screen (so the fill stays on the
// bar's left edge) and .y moves it towards the camera (so the fill is not hidden by the track).
// The track (.y is 0) also draws its own thin outline, .z and .w wide as shares of the quad.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled;

uniform vec3 outline_colour : source_color = vec3(0.07, 0.05, 0.04);
varying flat vec4 custom;

// instance colours arrive as sRGB
vec3 linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	custom = INSTANCE_CUSTOM;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	MODELVIEW_MATRIX[0] *= size.x;
	MODELVIEW_MATRIX[1] *= size.y;
	MODELVIEW_MATRIX[3].x += INSTANCE_CUSTOM.x;
	MODELVIEW_MATRIX[3].z += INSTANCE_CUSTOM.y;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	bool outline = custom.y == 0.0 && (edge.x < custom.z || edge.y < custom.w);
	ALBEDO = outline ? outline_colour : linear(COLOR.rgb);
}
