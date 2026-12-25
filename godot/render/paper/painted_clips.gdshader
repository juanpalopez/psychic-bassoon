// A foe with its colours in one painted map, posed from a texture of baked poses (`FoeClips`):
// a MultiMesh cannot skin, so each instance names its pose, a row, in INSTANCE_CUSTOM.x.
shader_type spatial;

// it walks: the fibre stays on the model
#define PAINTED_OBJECT_SPACE
#include "res://render/paper/painted.gdshaderinc"

uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D poses : filter_nearest, repeat_disable;
uniform float lift : hint_range(0.5, 2.0) = 0.9;
uniform float glow : hint_range(0.0, 1.0) = 0.1;
// more than 1 parts the darks and lights of the paint, round a middle grey (linear light)
uniform float contrast : hint_range(0.5, 2.0) = 1.0;

mat4 pose_of(int bone, int row) {
	vec4 x = texelFetch(poses, ivec2(bone * 3, row), 0);
	vec4 y = texelFetch(poses, ivec2(bone * 3 + 1, row), 0);
	vec4 z = texelFetch(poses, ivec2(bone * 3 + 2, row), 0);
	return transpose(mat4(x, y, z, vec4(0.0, 0.0, 0.0, 1.0)));
}

void vertex() {
	int row = int(INSTANCE_CUSTOM.x + 0.5);
	mat4 moved = pose_of(int(CUSTOM0.x + 0.5), row) * CUSTOM0.z
			+ pose_of(int(CUSTOM0.y + 0.5), row) * (1.0 - CUSTOM0.z);
	VERTEX = (moved * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(moved) * NORMAL);
	PAINTED_VERTEX
}

void fragment() {
	// the instance colour darkens a hurt foe
	vec3 paint = texture(colour_map, UV).rgb * lift * COLOR.rgb;
	paint = max((paint - 0.22) * contrast + 0.22, vec3(0.0));
	PAINTED_PAPER(paint, 1.0, 0.0)
	// a model marks what glows in its vertex alpha, as in painted_map; one without colours reads 1
	EMISSION = paint * (glow + 1.0 - COLOR.a);
}
