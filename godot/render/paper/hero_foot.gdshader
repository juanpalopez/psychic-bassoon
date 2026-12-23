// What lies on the ground under the hero: a soft contact shadow that ties the feet to
// the ground, always on, and a thin pencil ring round it while the hero is selected.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 ring_colour : source_color = vec4(1.0);
uniform vec4 shade_colour : source_color = vec4(0.0, 0.0, 0.0, 0.5);
uniform float ring_on : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// 0 in the middle, 1 at the edge of the plane
	float out_at = length(UV - 0.5) * 2.0;
	float shade = (1.0 - smoothstep(0.1, 0.62, out_at)) * shade_colour.a;
	float line = smoothstep(0.80, 0.84, out_at) * (1.0 - smoothstep(0.92, 0.96, out_at));
	float ring = line * ring_on * ring_colour.a;
	ALBEDO = mix(shade_colour.rgb, ring_colour.rgb, step(0.75, out_at));
	ALPHA = max(shade, ring);
}
