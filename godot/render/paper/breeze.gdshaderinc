// The breeze over the valley: gusts, as soft bands that cross the board, stepped at 12 poses a
// second like everything made of paper. The grass bends with it and the sheets under it catch
// the light, so both must read the same wind.

uniform float breeze : hint_range(0.0, 1.0) = 1.0;

float breeze_time() {
	return floor(TIME * 12.0) / 12.0;
}

// 0 still air to 1 the middle of a gust, at a place on the ground.
float gust_at(vec2 place, float time) {
	float across = dot(place, vec2(0.86, 0.5));
	float along = dot(place, vec2(-0.5, 0.86));
	float wave = sin(across * 0.55 - time * 1.7 + 0.9 * sin(along * 0.35 + time * 0.2));
	return smoothstep(0.1, 1.0, wave) * breeze;
}
