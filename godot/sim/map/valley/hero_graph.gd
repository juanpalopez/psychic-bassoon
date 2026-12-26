## The hero's walkable graph over the merged valley (#385, feeds #335 and #329): a 4-neighbour
## flood fill over the sections' walkable cells. Reads `SectionResult`s only.
class_name HeroGraph
extends RefCounted

const HERO := preload("res://content/valley/hero_rules.gd")
const RULES := preload("res://content/map_rules.gd")

const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## Board size in cells and one flag per cell (1: the hero can stand there).
var cols := 0
var rows := 0
var open := PackedByteArray()


## The graph of the merged results. A bridge cell stays open even when the river under it is
## not walkable ground.
static func create(results: Array[SectionResult]) -> HeroGraph:
	var graph := HeroGraph.new()
	for result in results:
		graph.cols = maxi(graph.cols, result.rect.end.x)
		graph.rows = maxi(graph.rows, result.rect.end.y)
	graph.open.resize(graph.cols * graph.rows)
	for result in results:
		for y in range(result.rect.position.y, result.rect.end.y):
			for x in range(result.rect.position.x, result.rect.end.x):
				var cell := Vector2i(x, y)
				graph.open[y * graph.cols + x] = 1 if result.is_walkable(cell) else 0
		for bridge in result.bridges:
			graph.open[bridge.cell.y * graph.cols + bridge.cell.x] = 1
		for cell in result.hero_bridges:
			graph.open[cell.y * graph.cols + cell.x] = 1
	return graph


## The graph of a finished board (#449): its walkable cells and both kinds of bridge. A board with
## no walkable layer (the boards before the sectioned valley) is open everywhere.
static func from_map(map: GameMap) -> HeroGraph:
	var graph := HeroGraph.new()
	graph.cols = map.cols
	graph.rows = map.rows
	graph.open.resize(graph.cols * graph.rows)
	for y in graph.rows:
		for x in graph.cols:
			graph.open[y * graph.cols + x] = 1 if map.is_walkable(Vector2i(x, y)) else 0
	for bridge in map.bridges:
		graph.open[bridge.cell.y * graph.cols + bridge.cell.x] = 1
	for cell in map.hero_bridges:
		graph.open[cell.y * graph.cols + cell.x] = 1
	return graph


## Steps of the shortest walk between two cells, or -1 when either is closed or they are cut off.
static func travel_steps(results: Array[SectionResult], from: Vector2i, to: Vector2i) -> int:
	return create(results).steps(from, to)


## The problems of a whole valley's walkable graph: the Heartstone approach reachable, no walled-off
## pocket beside a socket block, the walk from the start within `caps`. `start` is the slot id the
## walk is measured from (-1: the section of the Sunken Meadow's kind). Each names the section.
## Any number of sections is judged; a cap names every section of its kind.
static func problems(
	results: Array[SectionResult], caps: Array[Vector2i] = HERO.CAPS, start: int = -1
) -> Array[ValleyChecks.Problem]:
	var found: Array[ValleyChecks.Problem] = []
	var graph := create(results)
	var spawn := results[0].road[0]
	var distance := graph._distances(spawn)
	var ring := graph._socket_ring(results)
	var seen := {}
	for x in graph.cols:
		for y in graph.rows:
			var cell := Vector2i(x, y)
			if not graph._is_open(cell) or distance[y * graph.cols + x] >= 0 or seen.has(cell):
				continue
			var pocket := graph._component(cell)
			for member in pocket:
				seen[member] = true
			var section := graph._section_at(results, cell)
			if pocket.has(results[results.size() - 1].road.back()):
				found.append(
					ValleyChecks.Problem.make(section, "the hero cannot walk to %s" % cell)
				)
			elif (
				pocket.size() > HERO.ISLAND_MAX_CELLS
				and pocket.any(func(member: Vector2i) -> bool: return ring.has(member))
			):
				found.append(
					ValleyChecks.Problem.make(
						section, "walled-off ground at %s holds a socket" % cell
					)
				)
	if not found.is_empty():
		return found
	var starts := [results[start]] if start >= 0 else _of_role(results, ValleyPlan.Id.SUNKEN_MEADOW)
	if starts.is_empty():
		return found
	# one fill from the start answers every cap
	var walks := graph._distances(graph._anchor(starts[0].rect))
	for target in caps:
		for section in _of_role(results, target.x):
			var to := graph._anchor(section.rect)
			var steps := walks[to.y * graph.cols + to.x] if graph._is_open(to) else -1
			if steps < 0 or steps > target.y:
				found.append(
					ValleyChecks.Problem.make(
						section.id,
						"the hero needs %d steps from the start, cap %d" % [steps, target.y]
					)
				)
	return found


## The steps from `from` to `to` on this graph (-1 when cut off).
func steps(from: Vector2i, to: Vector2i) -> int:
	if not _is_open(from) or not _is_open(to):
		return -1
	return _distances(from)[to.y * cols + to.x]


## The shortest walk from `from` to `to`, both ends included, or an empty one when either end is
## closed or they are cut off. Of equally short walks it takes, at every cell, the first step in
## `NEIGHBOURS` order that gets closer, so the same ends always give the same walk.
func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not _is_open(from) or not _is_open(to):
		return cells
	var distance := _distances(to)
	if distance[from.y * cols + from.x] < 0:
		return cells
	var cell := from
	cells.append(cell)
	while cell != to:
		var closer := distance[cell.y * cols + cell.x] - 1
		for step in NEIGHBOURS:
			var next := cell + step
			if _is_open(next) and distance[next.y * cols + next.x] == closer:
				cell = next
				break
		cells.append(cell)
	return cells


## The hero's walk from `from` to `to` at any angle: the shortest 4-neighbour path pulled tight
## by line of sight, so only the cells where it must bend are kept (both ends included; empty
## when either end is closed or they are cut off). A tight chain of clear lines between the path's
## own cells, never longer than `path` (each line extends from a cell while the next one stays
## clear, and the shortest such chain is kept; it is not promised to be the shortest of all).
func walk(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cells := path(from, to)
	if cells.size() < 3:
		return cells
	var best: Array[float] = []
	var before: Array[int] = []
	best.resize(cells.size())
	before.resize(cells.size())
	best.fill(INF)
	before.fill(-1)
	best[0] = 0.0
	for i in cells.size() - 1:
		var reach := i + 1
		while reach < cells.size():
			# the next cell on the path is always clear (two open cells side by side: the line
			# runs 0.5 from the edge of any cell beside it, past the clearance); a farther one
			# needs a clear line
			if reach > i + 1 and not clear_line(cells[i], cells[reach]):
				break
			var length: float = best[i] + Vector2(cells[reach] - cells[i]).length()
			if length < best[reach]:
				best[reach] = length
				before[reach] = i
			reach += 1
	var waypoints: Array[Vector2i] = []
	var at := cells.size() - 1
	while at >= 0:
		waypoints.push_front(cells[at])
		at = before[at]
	return waypoints


## Whether the hero can walk the straight line between the centres of two cells: the line, with the
## walk clearance either side, touches no closed cell (so it cannot clip a corner either).
func clear_line(a: Vector2i, b: Vector2i) -> bool:
	return clear_segment(
		Vector2(float(a.x) + 0.5, float(a.y) + 0.5), Vector2(float(b.x) + 0.5, float(b.y) + 0.5)
	)


## The same for any two points (cells, a cell's centre is its column and row plus a half).
func clear_segment(from: Vector2, to: Vector2) -> bool:
	var pad: float = HERO.WALK_CLEARANCE
	var first := Vector2i(
		int(floor(minf(from.x, to.x) - pad)), int(floor(minf(from.y, to.y) - pad))
	)
	var last := Vector2i(int(floor(maxf(from.x, to.x) + pad)), int(floor(maxf(from.y, to.y) + pad)))
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			if _is_open(Vector2i(x, y)):
				continue
			var low := Vector2(float(x) - pad, float(y) - pad)
			var high := Vector2(float(x + 1) + pad, float(y + 1) + pad)
			if _meets(from, to, low, high):
				return false
	return true


## Whether the segment crosses the box (the slab test on each axis).
static func _meets(from: Vector2, to: Vector2, low: Vector2, high: Vector2) -> bool:
	var enter := 0.0
	var leave := 1.0
	var delta := to - from
	for axis in 2:
		var start := from.x if axis == 0 else from.y
		var step := delta.x if axis == 0 else delta.y
		var near := low.x if axis == 0 else low.y
		var far := high.x if axis == 0 else high.y
		if step == 0.0:
			if start < near or start > far:
				return false
			continue
		var t_near := (near - start) / step
		var t_far := (far - start) / step
		enter = maxf(enter, minf(t_near, t_far))
		leave = minf(leave, maxf(t_near, t_far))
		if enter > leave:
			return false
	return true


## The results of the sections of this kind (`ValleyPlan.Id`), in order; the result at that index
## when none has the kind (stand-in results made without roles).
static func _of_role(results: Array[SectionResult], role: int) -> Array[SectionResult]:
	var found: Array[SectionResult] = []
	for result in results:
		if result.role == role:
			found.append(result)
	if found.is_empty() and role < results.size():
		found.append(results[role])
	return found


## True when the hero can stand on the cell (false off the board).
func is_open(cell: Vector2i) -> bool:
	return _is_open(cell)


func _is_open(cell: Vector2i) -> bool:
	return (
		cell.x >= 0
		and cell.y >= 0
		and cell.x < cols
		and cell.y < rows
		and open[cell.y * cols + cell.x] == 1
	)


## Breadth-first distances from `start`, -1 where not reached. On cell indices with the bounds
## and open tests written out: the layout checks run it often enough that calls and `Vector2i`s
## cost most of it.
func _distances(start: Vector2i) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(cols * rows)
	dist.fill(-1)
	if not _is_open(start):
		return dist
	var cells := open
	var width := cols
	var size := cols * rows
	var queue := PackedInt32Array()
	queue.resize(size)
	queue[0] = start.y * width + start.x
	dist[queue[0]] = 0
	var head := 0
	var tail := 1
	while head < tail:
		var at := queue[head]
		head += 1
		var next_steps := dist[at] + 1
		var x := at % width
		if x > 0 and cells[at - 1] == 1 and dist[at - 1] < 0:
			dist[at - 1] = next_steps
			queue[tail] = at - 1
			tail += 1
		if x < width - 1 and cells[at + 1] == 1 and dist[at + 1] < 0:
			dist[at + 1] = next_steps
			queue[tail] = at + 1
			tail += 1
		if at >= width and cells[at - width] == 1 and dist[at - width] < 0:
			dist[at - width] = next_steps
			queue[tail] = at - width
			tail += 1
		if at + width < size and cells[at + width] == 1 and dist[at + width] < 0:
			dist[at + width] = next_steps
			queue[tail] = at + width
			tail += 1
	return dist


func _component(start: Vector2i) -> Array[Vector2i]:
	var distance := _distances(start)
	var cells: Array[Vector2i] = []
	for index in distance.size():
		if distance[index] >= 0:
			cells.append(Vector2i(index % cols, index / cols))
	return cells


## The open cell of the strip nearest its middle (the middle itself may be water or rock).
func _anchor(rect: Rect2i) -> Vector2i:
	var middle := rect.position + rect.size / 2
	var best := Vector2i(-1, -1)
	var best_gap := 1 << 30
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var gap := absi(x - middle.x) + absi(y - middle.y)
			if _is_open(Vector2i(x, y)) and gap < best_gap:
				best = Vector2i(x, y)
				best_gap = gap
	return best


func _socket_ring(results: Array[SectionResult]) -> Dictionary:
	var ring := {}
	var size: int = RULES.GAME_SOCKET_FOOTPRINT
	for result in results:
		for anchor in result.sockets:
			for y in range(anchor.y - HERO.SOCKET_RING, anchor.y + size + HERO.SOCKET_RING):
				for x in range(anchor.x - HERO.SOCKET_RING, anchor.x + size + HERO.SOCKET_RING):
					ring[Vector2i(x, y)] = true
	return ring


func _section_at(results: Array[SectionResult], cell: Vector2i) -> int:
	for result in results:
		if result.rect.has_point(cell):
			return result.id
	return ValleyPlan.Id.SUNKEN_MEADOW
