## The way to a goal from everywhere at once: for each cell, what it costs to walk to the nearest
## goal. Every foe with the same goal reads one field, so a crowd costs no more than one foe.
## A wall can be walked "through" at a price, which is the time to break it: foes go round a wall
## when the way round is short and attack it when it is not.
class_name FlowField
extends RefCounted

## The cost of one straight and one diagonal step (10 times 1 and 1.4), whole numbers so that the
## same map always gives the same field.
const STRAIGHT := 10
const DIAGONAL := 14
## The cost of a cell no goal can be reached from.
const UNREACHED := 1 << 30

var map: StrongholdMap = null
## The cost from each cell to the nearest goal, or `UNREACHED`.
var costs := PackedInt32Array()
## The extra price of each cell.
var _walls := PackedInt32Array()


## The field for `goals` (cell indices). `walls` holds the extra price of each walled cell by its
## index; cells that are not in it are free. No way slips between two walls that touch at a corner.
static func toward(
	on_map: StrongholdMap, goals: PackedInt32Array, walls: Dictionary[int, int] = {}
) -> FlowField:
	var field := FlowField.new()
	field.map = on_map
	field.costs.resize(on_map.ground.size())
	field.costs.fill(UNREACHED)
	field._walls.resize(on_map.ground.size())
	for index in walls:
		field._walls[index] = walls[index]
	field._spread(goals)
	return field


func is_reached(cell: Vector2i) -> bool:
	return map.contains(cell) and costs[map.index(cell)] < UNREACHED


## The next cell on the cheapest way to the goal, or the cell itself at the goal and where there
## is no way. A straight step wins a tie, because it comes first in `StrongholdMap.STEPS`.
func next_cell(cell: Vector2i) -> Vector2i:
	if not map.contains(cell):
		return cell
	var from := map.index(cell)
	if costs[from] == 0 or costs[from] == UNREACHED:
		return cell
	var best := from
	var best_cost := UNREACHED
	for i in StrongholdMap.STEPS.size():
		var to := map.links[from * StrongholdMap.STEPS.size() + i]
		if to == StrongholdMap.NO_CELL or _cuts_wall(from, i):
			continue
		var cost := costs[to] + (STRAIGHT if i < StrongholdMap.STRAIGHT_STEPS else DIAGONAL)
		if cost < best_cost:
			best = to
			best_cost = cost
	return map.cell_at(best)


## Whether a diagonal step passes the corner of a wall beside it.
func _cuts_wall(from: int, step: int) -> bool:
	if step < StrongholdMap.STRAIGHT_STEPS:
		return false
	var way := StrongholdMap.STEPS[step]
	return _walls[from + way.x] > 0 or _walls[from + way.y * map.cols] > 0


## Dijkstra with one bucket a cost: costs are small whole numbers, so no sorted queue is needed.
func _spread(goals: PackedInt32Array) -> void:
	var width := StrongholdMap.STEPS.size()
	var links := map.links
	var buckets: Dictionary[int, PackedInt32Array] = {0: PackedInt32Array()}
	for goal in goals:
		if map.is_open(map.cell_at(goal)) and costs[goal] != 0:
			costs[goal] = 0
			buckets[0].append(goal)
	var cost := 0
	while not buckets.is_empty():
		if not buckets.has(cost):
			cost += 1
			continue
		var bucket := buckets[cost]
		buckets.erase(cost)
		for from in bucket:
			if costs[from] != cost:
				continue
			for i in width:
				var to := links[from * width + i]
				if to == StrongholdMap.NO_CELL or _cuts_wall(from, i):
					continue
				var price := cost + (STRAIGHT if i < StrongholdMap.STRAIGHT_STEPS else DIAGONAL)
				price += _walls[to]
				if price < costs[to]:
					costs[to] = price
					if not buckets.has(price):
						buckets[price] = PackedInt32Array()
					buckets[price].append(to)
		cost += 1
