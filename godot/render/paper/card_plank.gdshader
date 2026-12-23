// The bridges' card (#622): the painted paper with a tiled grain over the palette colour in the
// vertex colours. The mesh's UVs are in cells, u along each part's grain (`FacetMesh.grain`), so
// the grain runs along every plank, rail and post. Closed or one-sided facets, back faces culled.
shader_type spatial;

#include "res://render/paper/painted.gdshaderinc"
#include "res://render/paper/tile_tone.gdshaderinc"

uniform sampler2D plank_tile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// How many cells a tile covers, and how deep its shading is.
uniform float tile_size = 1.3;
uniform float grain_depth = 1.8;

void vertex() {
	PAINTED_VERTEX
}

void fragment() {
	// the smallest mip is the tile's mean, so the palette's tone does not shift
	vec3 mean = textureLod(plank_tile, vec2(0.5), 16.0).rgb;
	vec3 tone = tile_tone(texture(plank_tile, UV / tile_size).rgb, mean);
	PAINTED_PAPER(COLOR.rgb * pow(tone, vec3(grain_depth)), 1.0, 0.0)
}
