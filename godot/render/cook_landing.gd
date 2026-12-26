## Where the Camp Cook's thrown stew lands (#631): three pools on the road ahead of him, along
## its middle line. Geometry only, in world units (one is a sim cell).
class_name CookLanding
extends RefCounted

## Where the bowls land, cells along the road ahead of the Cook, and how far off its middle.
const AHEAD: Array[float] = [1.15, 1.7, 2.25]
const ASIDE: Array[float] = [0.03, -0.035, 0.04]
## The bowls hold unlike helpings, so the splashes run into one uneven spill.
const HELPING: Array[float] = [1.0, 1.2, 0.8]
## A pool's half size along and across the road, before its helping.
const PUDDLE_ALONG := 0.4
const PUDDLE_ACROSS := 0.28
## How far over the road's surface the stew lies.
const LIFT := 0.035
## How far inside the line's ends a pool's middle stays: there the road still has a direction.
const END := 0.3


## The three landings for a Cook at `from` who looks `facing` (a turn around the vertical axis)
## on the road whose middle line is `line`: the origin is the spot, +X points on down the road
## the way he throws, +Z across it. The throw goes the way of the road he looks more towards.
static func spots(line: PackedVector3Array, from: Vector3, facing: float) -> Array[Transform3D]:
	var made: Array[Transform3D] = []
	if line.size() < 2:
		return made
	var looks := Vector3(cos(facing), 0.0, -sin(facing))
	var start := along_of(line, from)
	var ahead := point_at(line, start + 0.5) - point_at(line, start - 0.5)
	var forward := 1.0 if ahead.dot(looks) >= 0.0 else -1.0
	# near an end of the road the three move back together, so they stay apart on it
	var near := start + forward * AHEAD[0]
	var far := start + forward * AHEAD[-1]
	var last := length_of(line) - END
	var shift := maxf(0.0, END - minf(near, far)) - maxf(0.0, maxf(near, far) - last)
	for i in AHEAD.size():
		var at := start + forward * AHEAD[i] + shift
		var tangent := (point_at(line, at + END) - point_at(line, at - END)).normalized()
		var across := tangent.cross(Vector3.UP)
		var basis := Basis(tangent * forward, Vector3.UP, across * forward)
		made.append(Transform3D(basis, point_at(line, at) + across * ASIDE[i]))
	return made


## The transform of pool `i` of radius one at `spot`, grown to `spread` of its size and standing
## `height` high.
static func pool(spot: Transform3D, i: int, spread: float, height: float) -> Transform3D:
	var wide := spread * HELPING[i]
	# each pool turns its own uneven edge, the middle one end for end (never mirrored: a mirrored
	# mesh shows its back and is culled)
	var turn := Basis(Vector3.UP, (i - 1) * 0.18 + (PI if i == 1 else 0.0))
	var size := Vector3(PUDDLE_ALONG * wide, height, PUDDLE_ACROSS * wide)
	var up := Vector3.UP * (LIFT + 0.002 * i)
	return Transform3D(turn * spot.basis * Basis.from_scale(size), spot.origin + up)


## A pool's rim at `angle`, for a radius of one: a few broad, rounded lobes and no points.
static func pool_reach(angle: float) -> float:
	return 1.0 + 0.09 * sin(3.0 * angle + 0.7) + 0.05 * sin(5.0 * angle + 2.1)


## The length of `line`, seen from above.
static func length_of(line: PackedVector3Array) -> float:
	var done := 0.0
	for i in line.size() - 1:
		done += Vector2(line[i].x, line[i].z).distance_to(Vector2(line[i + 1].x, line[i + 1].z))
	return done


## The distance along `line` of its point nearest to `at`, seen from above.
static func along_of(line: PackedVector3Array, at: Vector3) -> float:
	var best := INF
	var found := 0.0
	var done := 0.0
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z)
		var b := Vector2(line[i + 1].x, line[i + 1].z)
		var near := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), a, b)
		var off := near.distance_to(Vector2(at.x, at.z))
		if off < best:
			best = off
			found = done + a.distance_to(near)
		done += a.distance_to(b)
	return found


## The point `along` from the start of `line`, clamped to it.
static func point_at(line: PackedVector3Array, along: float) -> Vector3:
	var done := 0.0
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z)
		var length := a.distance_to(Vector2(line[i + 1].x, line[i + 1].z))
		if done + length >= along and length > 0.0:
			return line[i].lerp(line[i + 1], clampf((along - done) / length, 0.0, 1.0))
		done += length
	return line[line.size() - 1]
