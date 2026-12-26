## Where the Camp Cook's thrown stew lands (#631): three pools centred on the spot the throw
## lands on, spread along the road there. Geometry only, in world units (one is a sim cell).
class_name CookLanding
extends RefCounted

## Where each bowl lands, cells along the road from the middle of the throw, and across it.
const ALONG: Array[float] = [-0.55, 0.0, 0.55]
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


## The three pools of a throw from `from` that lands at `target` (the sim says where), spread
## along the road whose middle line is `line`, which gives their direction and bends but does
## not move them: +X points on the way of the throw, +Z across it.
static func spots(line: PackedVector3Array, target: Vector3, from: Vector3) -> Array[Transform3D]:
	var made: Array[Transform3D] = []
	if line.size() < 2:
		return made
	var middle := along_of(line, target)
	var off := target - point_at(line, middle)
	off.y = 0.0
	var forward := 1.0 if _heading(line, middle).dot(target - from) >= 0.0 else -1.0
	for i in ALONG.size():
		var at := middle + forward * ALONG[i]
		# past an end of the road the pools run straight on, so the three stay apart
		var on := clampf(at, END, length_of(line) - END)
		var tangent := _heading(line, on)
		var across := tangent.cross(Vector3.UP)
		var basis := Basis(tangent * forward, Vector3.UP, across * forward)
		var origin := point_at(line, on) + tangent * (at - on) + off + across * ASIDE[i]
		made.append(Transform3D(basis, origin))
	return made


static func _heading(line: PackedVector3Array, along: float) -> Vector3:
	var at := clampf(along, END, length_of(line) - END)
	return (point_at(line, at + END) - point_at(line, at - END)).normalized()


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
