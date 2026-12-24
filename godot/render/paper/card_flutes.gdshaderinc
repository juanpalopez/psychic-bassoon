// The cut edge of corrugated card with real depth: two liners with a wavy web between them and
// hollow flutes behind. The eye's ray is followed into the hollow for a few steps, so the web's
// inner walls shift with the view and sink into shade. No geometry, nothing read from the screen.

// How wide one wave of the web is and how deep the hollows are drawn, in card thicknesses, and the
// card's tones.
uniform float flute_width = 1.25;
uniform float flute_depth = 1.25;
uniform vec3 liner_colour : source_color = vec3(0.900, 0.690, 0.440);
uniform vec3 web_colour : source_color = vec3(0.840, 0.600, 0.360);
uniform vec3 hollow_colour : source_color = vec3(0.130, 0.065, 0.040);

const int FLUTE_STEPS = 6;
const float LINER_TOP = 0.17;
const float LINER_LOW = 0.87;

// Whether the card fills the point `at` (along and down, in card thicknesses).
float card_there(vec2 at, float soft) {
	float wave = at.x / flute_width * TAU;
	float middle = 0.53 + 0.3 * sin(wave);
	float lean = 0.3 * cos(wave) * 1.9;
	float web = 1.0 - smoothstep(0.075, 0.075 + soft, abs(at.y - middle) / sqrt(1.0 + lean * lean));
	float liners = max(1.0 - smoothstep(LINER_TOP - soft, LINER_TOP, at.y),
			smoothstep(LINER_LOW, LINER_LOW + soft, at.y));
	return max(web, liners);
}

// The edge's colour at `along` metres and `down` (0 to 1 of a card `thick` metres thick).
// `ray` is the way the eye looks there: along the edge, down, and into the card. `widths` are
// the pixel's `fwidth` of `down` and of `along / thick`, taken where every pixel runs.
vec3 card_flutes(float along, float down, float thick, vec3 ray, vec2 widths) {
	float soft = clamp(widths.x * 1.2, 0.03, 0.5);
	float fine = widths.y / flute_width;
	vec2 at = vec2(along / thick, down);
	float front = card_there(at, soft);
	vec3 face = down < LINER_TOP ? liner_colour * 1.08 : (down > LINER_LOW ? liner_colour * 0.72 : web_colour);
	// into the hollow: the first wall the ray meets, darker the deeper it lies
	vec2 slip = ray.xy / max(ray.z, 0.35);
	vec3 inside = hollow_colour;
	float open = 1.0;
	for (int i = 1; i <= FLUTE_STEPS; i++) {
		float deep = float(i) / float(FLUTE_STEPS);
		vec2 there = at + slip * deep * flute_depth;
		float hit = card_there(vec2(there.x, clamp(there.y, 0.0, 1.0)), 0.06) * open;
		inside = mix(inside, mix(web_colour * 0.62, hollow_colour, sqrt(deep)), hit);
		open -= hit;
	}
	// the top liner overhangs the hollow and shades it
	inside *= mix(0.45, 1.0, smoothstep(LINER_TOP, LINER_TOP + 0.35, down));
	vec3 near = mix(inside, face, front);
	// too small to tell one flute from the next: the edge's three tones, so nothing shimmers
	vec3 far = down < LINER_TOP ? liner_colour : (down > LINER_LOW ? liner_colour * 0.7 : mix(web_colour, hollow_colour, 0.55));
	return mix(near, far, smoothstep(0.28, 0.7, fine));
}

// The eye's ray at a wall that faces `out_way`: along it (the way `along_axis` runs), down, in.
vec3 edge_ray(vec3 look, vec3 out_way, vec3 along_axis) {
	return vec3(dot(look, along_axis), -look.y, max(-dot(look, normalize(out_way)), 0.0));
}
