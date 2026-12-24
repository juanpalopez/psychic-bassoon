## The road bed's shape (#622): every line of road and the yard as one region, so lanes that
## split, merge or join are one surface with curbs only round its outside. Plain geometry in sim
## cells. A region is a list of loops, outer edges with a positive signed area and holes with a
## negative one, so the road is on the same side of both.
class_name RoadUnion
extends RefCounted

## The region is grown by this much (cells) and shrunk again, which rounds the nose where two
## lanes part and closes slivers between them.
const NOSE := 0.3
## A loop's points stray no further than this from the line they are thinned from (cells).
const SIMPLIFY := 0.012
const YARD_SEGMENTS := 24
## Offsetting rounds its arcs to a fixed length, far too coarse in cells, so the outline is
## worked out this many times larger.
const SCALE := 100.0
## A line is grown a piece at a time, each this long at most (cells): a band grown in one go can
## close on itself and come back with the ground it goes round filled in as road.
const PIECE := 2.5
## A gap smaller than this (square cells) is a seam between two pieces, not ground.
const CRUMB := 0.02


## The road within `half` of `lines` and `yard.z` of the yard's middle, less the `cuts`.
static func outline(
	lines: Array[PackedVector2Array], half: float, yard: Vector3, cuts: Array[Rect2]
) -> Array[PackedVector2Array]:
	var solids: Array[PackedVector2Array] = []
	var larger := Transform2D.IDENTITY.scaled(Vector2.ONE * SCALE)
	for line in lines:
		for piece in _pieces(line):
			var grown := Geometry2D.offset_polyline(
				larger * piece, (half + NOSE) * SCALE, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND
			)
			solids.append_array(grown)
	if yard.z > 0.0:
		var circle := PackedVector2Array()
		for s in YARD_SEGMENTS:
			var angle := TAU * float(s) / float(YARD_SEGMENTS)
			circle.append(Vector2(yard.x, yard.y) + Vector2.from_angle(angle) * (yard.z + NOSE))
		solids.append(larger * circle)
	var outers: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	for solid in solids:
		_add(outers, holes, solid)
	holes = _uncovered(holes, solids)
	# shrink back: the outer edges in, the holes out
	var region: Array[PackedVector2Array] = []
	for outer in outers:
		region.append_array(Geometry2D.offset_polygon(outer, -NOSE * SCALE, Geometry2D.JOIN_ROUND))
	for hole in holes:
		for grown in Geometry2D.offset_polygon(hole, NOSE * SCALE, Geometry2D.JOIN_ROUND):
			_subtract(region, grown)
	for cut in cuts:
		_subtract(region, larger * _corners(cut))
	var loops: Array[PackedVector2Array] = []
	for loop in region:
		var thin := larger.affine_inverse() * _simplified(loop)
		if thin.size() >= 3:
			loops.append(thin)
	return loops


## What is left of the `holes` once every solid over them is taken out: a hole made early may lie
## under a line added later.
static func _uncovered(
	holes: Array[PackedVector2Array], solids: Array[PackedVector2Array]
) -> Array[PackedVector2Array]:
	var again := true
	while again:
		again = false
		for solid in solids:
			var left: Array[PackedVector2Array] = []
			for hole in holes:
				var parts := Geometry2D.clip_polygons(hole, solid)
				var was := absf(_area(hole))
				# a solid strictly inside comes back as a clockwise part, and changes nothing until
				# the pass after its neighbour has opened the hole to it
				var now := 0.0
				for part in parts:
					if not Geometry2D.is_polygon_clockwise(part):
						now += absf(_area(part))
						left.append(part)
				again = again or was - now > CRUMB * SCALE * SCALE
			holes = left
	var crumb := CRUMB * SCALE * SCALE
	return holes.filter(func(hole: PackedVector2Array) -> bool: return absf(_area(hole)) > crumb)


## `line` cut into pieces of at most `PIECE`, each starting where the one before ends.
static func _pieces(line: PackedVector2Array) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	if line.size() < 2:
		return pieces
	var piece := PackedVector2Array([line[0]])
	var room := PIECE
	for k in range(1, line.size()):
		var from := line[k - 1]
		while from.distance_to(line[k]) > room:
			from = from.move_toward(line[k], room)
			piece.append(from)
			pieces.append(piece)
			piece = PackedVector2Array([from])
			room = PIECE
		room -= from.distance_to(line[k])
		piece.append(line[k])
	if piece.size() > 1:
		pieces.append(piece)
	return pieces


## Adds `solid` to the union, merging every outer it touches into one.
static func _add(
	outers: Array[PackedVector2Array], holes: Array[PackedVector2Array], solid: PackedVector2Array
) -> void:
	var grown := solid
	var k := 0
	while k < outers.size():
		var merged := Geometry2D.merge_polygons(outers[k], grown)
		var solids: Array[PackedVector2Array] = []
		var gaps: Array[PackedVector2Array] = []
		for part in merged:
			if Geometry2D.is_polygon_clockwise(part):
				gaps.append(part)
			else:
				solids.append(part)
		if solids.size() == 1:
			grown = solids[0]
			holes.append_array(gaps)
			outers.remove_at(k)
			k = 0
		else:
			k += 1
	outers.append(grown)


## Takes `shape` out of `region` (outers and holes together): the holes it touches join it, and
## what it leaves wholly inside an outer becomes a new hole.
static func _subtract(region: Array[PackedVector2Array], shape: PackedVector2Array) -> void:
	var taken := shape
	var k := 0
	while k < region.size():
		if Geometry2D.is_polygon_clockwise(region[k]):
			var solid := region[k].duplicate()
			solid.reverse()
			if not Geometry2D.intersect_polygons(solid, taken).is_empty():
				for part in Geometry2D.merge_polygons(solid, taken):
					if not Geometry2D.is_polygon_clockwise(part):
						taken = part
				region.remove_at(k)
				continue
		k += 1
	var result: Array[PackedVector2Array] = []
	for loop in region:
		if Geometry2D.is_polygon_clockwise(loop):
			result.append(loop)
		else:
			result.append_array(Geometry2D.clip_polygons(loop, taken))
	region.assign(result)


static func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array(
		[
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
		]
	)


static func _area(loop: PackedVector2Array) -> float:
	var sum := 0.0
	for i in loop.size():
		sum += loop[i].cross(loop[(i + 1) % loop.size()])
	return sum / 2.0


## Ramer-Douglas-Peucker on a closed loop, split at its first point and the one furthest from it.
static func _simplified(loop: PackedVector2Array) -> PackedVector2Array:
	var far := 0
	for i in loop.size():
		if loop[i].distance_squared_to(loop[0]) > loop[far].distance_squared_to(loop[0]):
			far = i
	var closed := loop.duplicate()
	closed.append(loop[0])
	var kept: Array[Vector2] = []
	_keep(closed, 0, far, kept)
	_keep(closed, far, closed.size() - 1, kept)
	return PackedVector2Array(kept)


## Appends to `kept` the points to keep from `from` up to (not including) `to`.
static func _keep(line: PackedVector2Array, from: int, to: int, kept: Array[Vector2]) -> void:
	var worst := 0.0
	var at := -1
	for i in range(from + 1, to):
		var near := Geometry2D.get_closest_point_to_segment(line[i], line[from], line[to])
		if line[i].distance_to(near) > worst:
			worst = line[i].distance_to(near)
			at = i
	if worst > SIMPLIFY * SCALE:
		_keep(line, from, at, kept)
		_keep(line, at, to, kept)
	else:
		kept.append(line[from])
