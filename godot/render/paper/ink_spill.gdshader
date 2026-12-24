// The Blot's ink seeping out of its door onto the road: a wet, nearly black pool whose torn
// edge creeps, with violet light caught in slow veins and along the rim. A flat ribbon, its x
// running from the door (0) down the road (1). `motion` 0 holds it still.
shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;

#include "res://render/paper/portal_noise.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.10, 0.03, 0.17);
uniform vec3 vein : source_color = vec3(0.60, 0.20, 1.0);
uniform vec3 rim_light : source_color = vec3(0.85, 0.50, 1.0);
uniform float energy = 1.5;
// The ribbon's length and width (metres).
uniform vec2 size = vec2(4.0, 2.0);
uniform float motion : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float time = TIME * motion;
	vec2 at = vec2(UV.x, UV.y - 0.5) * size;
	// how deep in the pool: broad tongues that reach down the road, with a finer torn edge
	float broad = portal_noise(vec3(at * vec2(0.9, 2.1), time * 0.12));
	float fine = portal_noise(vec3(at * 5.0, time * 0.2 + 4.0));
	float side = abs(UV.y - 0.5) * 2.0;
	float pool = 0.80 - UV.x - 0.45 * side * side + (broad - 0.5) * 0.95 + (fine - 0.5) * 0.16;
	pool = min(pool, (1.0 - side) * 2.0);
	float cover = smoothstep(0.0, 0.03, pool);
	// currents flow out of the door
	float bend = portal_noise(vec3(at * 1.4 - vec2(time * 0.22, 0.0), time * 0.15));
	float flow = portal_noise(vec3(at.x * 1.7 - time * 0.4 + bend * 2.0, at.y * 3.4 + bend * 2.5, time * 0.2));
	float thread = 1.0 - smoothstep(0.0, 0.07, abs(flow - 0.5));
	float near_door = 1.0 - smoothstep(0.0, 0.75, UV.x);
	ALBEDO = mix(ink, ink * 2.2, flow);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	float rim = smoothstep(0.0, 0.03, pool) * (1.0 - smoothstep(0.03, 0.10, pool));
	EMISSION = vein * thread * mix(0.25, 1.0, near_door) * smoothstep(0.05, 0.25, pool) * energy;
	EMISSION += rim_light * rim * mix(0.12, 0.6, near_door) * energy;
	// the tongues can reach past the quad: thin the ink to nothing before its far end and sides,
	// so it never stops on a straight edge
	float ends = (1.0 - smoothstep(0.55, 0.95, UV.x)) * (1.0 - smoothstep(0.65, 0.95, side));
	ALPHA = cover * 0.94 * ends;
}
