// The ring of energy round the Blot's door: a white-hot ragged rim, filaments of violet that
// stream outward from it and lick over the stones, and a few long sparks. One quad in front of
// the portal, laid over what is behind it, so it needs no particles. `motion` 0 holds it still.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled;

#include "res://render/paper/portal_noise.gdshaderinc"

uniform vec3 hot : source_color = vec3(1.0, 0.78, 0.98);
uniform vec3 violet : source_color = vec3(0.62, 0.22, 1.0);
uniform vec3 far_blue : source_color = vec3(0.20, 0.10, 0.75);
uniform vec3 glint : source_color = vec3(0.30, 0.85, 1.0);
uniform float energy = 1.45;
// The quad's size and the height of its middle, which `Landmarks` sets.
uniform float quad_size = 1.6;
uniform float middle_height = 0.42;
// The door's half width and half height as shares of the quad's half size.
uniform vec2 door = vec2(0.43, 0.56);
// How far the filaments reach past the rim (in door radii).
uniform float reach = 1.15;
uniform float motion : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float time = TIME * motion;
	vec2 at = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0 / door;
	float out_from = length(at);
	vec2 way = at / max(out_from, 0.001);
	// the rim wanders, slowly
	float edge = 0.92 + 0.22 * (portal_noise(vec3(way * 2.2, time * 0.5)) - 0.5);
	edge += 0.08 * (portal_noise(vec3(way * 7.0, time * 0.9)) - 0.5);
	float past = out_from - edge;
	// wisps: thin bright ridges, long outward, that curl round the ring in a slow wind
	float away = max(past, 0.0);
	float wind = 0.9 * away + (portal_noise(vec3(at * 2.0, time * 0.5)) - 0.5) * 3.2 * away;
	vec2 bent = mat2(vec2(cos(wind), sin(wind)), vec2(-sin(wind), cos(wind))) * way;
	float hair = portal_noise(vec3(bent * 9.0, away * 2.2 - time * 1.3));
	float ridge = 1.0 - smoothstep(0.0, 0.20, abs(hair - 0.5));
	float lock = portal_noise(vec3(bent * 3.6, away * 1.4 - time * 0.9));
	float length_here = reach * mix(0.25, 1.3, smoothstep(0.25, 0.8, lock));
	float fade = clamp(1.0 - away / length_here, 0.0, 1.0);
	float flame = fade * (0.2 * fade * lock + 0.95 * ridge * fade) * step(0.0, past);
	float rim = exp(-abs(past) * mix(34.0, 17.0, step(0.0, past)));
	vec3 colour = mix(far_blue, violet, smoothstep(0.1, 0.65, fade)) * flame * 1.5;
	colour += mix(violet, hot, rim) * rim * (0.5 + 0.8 * hair);
	// cool glints on the inner edge
	float cool = smoothstep(0.62, 0.8, portal_noise(vec3(way * 4.0 + 9.0, time * 0.7)));
	colour += glint * cool * exp(-abs(past + 0.05) * 30.0) * 1.2;
	// long sparks flying out, one to a slice of the circle
	float slice = atan(way.y, way.x) / TAU * 30.0;
	float own = portal_hash(vec3(floor(slice), 3.0, 7.0));
	float age = fract(time * (0.25 + 0.3 * own) + own * 5.0);
	float along = past - age * reach * 1.25;
	float spark = smoothstep(0.10, 0.0, abs(along)) * smoothstep(0.10, 0.0, abs(fract(slice) - 0.5));
	colour += mix(violet, hot, 0.6) * spark * (1.0 - age) * step(0.45, own) * 1.6;
	// it dies down where it meets the ground, not in a cut line
	float height = middle_height + (0.5 - UV.y) * quad_size;
	float grounded = smoothstep(0.0, 0.2, height);
	ALBEDO = colour * energy * grounded;
	ALPHA = clamp(flame * 1.1 + rim, 0.0, 0.85) * grounded;
}
