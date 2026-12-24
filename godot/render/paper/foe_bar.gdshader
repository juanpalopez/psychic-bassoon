// A health bar quad that always faces the camera: one instance is one bar. It draws a thin
// outline, the dark track inside it and the fill from the left. The instance colour is the
// fill's; INSTANCE_CUSTOM.x is the share filled, .y and .z the outline as shares of the quad.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, fog_disabled;

uniform vec3 track_colour : source_color;
uniform vec3 outline_colour : source_color;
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
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	bool outline = edge.x < custom.y || edge.y < custom.z;
	bool filled = UV.x < custom.y + custom.x * (1.0 - 2.0 * custom.y);
	ALBEDO = outline ? outline_colour : (filled ? linear(COLOR.rgb) : track_colour);
}
