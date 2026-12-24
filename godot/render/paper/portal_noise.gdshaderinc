// The moving noise of the Blot's portal, shared by its door and the ring of energy round it:
// smooth value noise in three axes, so it wraps round a circle without a seam.

float portal_hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float portal_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(portal_hash(cell), portal_hash(cell + vec3(1.0, 0.0, 0.0)),
			portal_hash(cell + vec3(0.0, 1.0, 0.0)), portal_hash(cell + vec3(1.0, 1.0, 0.0)));
	vec4 high = vec4(portal_hash(cell + vec3(0.0, 0.0, 1.0)), portal_hash(cell + vec3(1.0, 0.0, 1.0)),
			portal_hash(cell + vec3(0.0, 1.0, 1.0)), portal_hash(cell + vec3(1.0, 1.0, 1.0)));
	vec4 mid = mix(low, high, f.z);
	vec2 row = mix(mid.xz, mid.yw, f.x);
	return mix(row.x, row.y, f.y);
}
