// A painted tile used as light and shade over a palette colour: how much lighter or darker than
// its own mean colour a point of the tile is, with a little of its change of hue. Multiply by it.
vec3 tile_tone(vec3 tile, vec3 mean) {
	const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
	return mix(vec3(dot(tile, LUMA) / dot(mean, LUMA)), tile / mean, 0.3);
}
