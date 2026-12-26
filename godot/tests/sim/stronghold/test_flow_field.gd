## Foes find their own way over open ground, round a wall or through it.
extends GutTest

const VALLEY := preload("res://content/stronghold/valley_map.gd")
const PASS_ROWS: Array[String] = [
	"0000000",
	"0##0##0",
	"0##0##0",
	"0000000",
]


func _walk(field: FlowField, from: Vector2i) -> Array[Vector2i]:
	var steps: Array[Vector2i] = []
	var cell := from
	while field.next_cell(cell) != cell and steps.size() < 200:
		cell = field.next_cell(cell)
		steps.append(cell)
	return steps


func _field(map: StrongholdMap, goal: Vector2i, walls: Dictionary[int, int] = {}) -> FlowField:
	return FlowField.toward(map, PackedInt32Array([map.index(goal)]), walls)


func test_it_takes_the_short_way() -> void:
	var map := StrongholdMap.from_rows(PASS_ROWS)
	var steps := _walk(_field(map, Vector2i(3, 3)), Vector2i(3, 0))
	assert_eq(steps, [Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3)] as Array[Vector2i])


func test_it_goes_round_a_strong_wall() -> void:
	var map := StrongholdMap.from_rows(PASS_ROWS)
	var wall := Vector2i(3, 1)
	var steps := _walk(_field(map, Vector2i(3, 3), {map.index(wall): 90}), Vector2i(3, 0))
	assert_eq(steps.back(), Vector2i(3, 3))
	assert_false(steps.has(wall))


func test_it_goes_through_a_weak_wall() -> void:
	var map := StrongholdMap.from_rows(PASS_ROWS)
	var wall := Vector2i(3, 1)
	var steps := _walk(_field(map, Vector2i(3, 3), {map.index(wall): 20}), Vector2i(3, 0))
	assert_true(steps.has(wall))


func test_it_never_cuts_a_corner() -> void:
	var map := StrongholdMap.from_rows(["0#", "00"])
	var steps := _walk(_field(map, Vector2i(1, 1)), Vector2i(0, 0))
	assert_eq(steps, [Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i])
	map = StrongholdMap.from_rows(["00", "#0"])
	steps = _walk(_field(map, Vector2i(1, 1)), Vector2i(0, 0))
	assert_eq(steps, [Vector2i(1, 0), Vector2i(1, 1)] as Array[Vector2i])


func test_a_goal_nobody_can_stand_on_is_no_goal() -> void:
	var map := StrongholdMap.from_rows(["0#0"])
	assert_false(_field(map, Vector2i(1, 0)).is_reached(Vector2i(0, 0)))


func test_each_step_costs_what_it_brings_nearer() -> void:
	var rows: Array[String] = []
	rows.resize(12)
	rows.fill("000000000000")
	var map := StrongholdMap.from_rows(rows)
	var walls: Dictionary[int, int] = {}
	for index in range(0, map.ground.size(), 3):
		walls[index] = index % 7
	var field := _field(map, Vector2i(6, 6), walls)
	for index in map.ground.size():
		var cell := map.cell_at(index)
		var next := field.next_cell(cell)
		if next == cell:
			continue
		var straight := next.x == cell.x or next.y == cell.y
		var step := FlowField.STRAIGHT if straight else FlowField.DIAGONAL
		step += walls.get(index, 0)
		assert_eq(field.costs[index] - field.costs[map.index(next)], step, "at %s" % cell)


func test_it_walks_to_the_nearest_of_two_goals() -> void:
	var map := StrongholdMap.from_rows(["0000000"])
	var field := FlowField.toward(map, PackedInt32Array([0, 6]))
	assert_eq(field.next_cell(Vector2i(2, 0)), Vector2i(1, 0))
	assert_eq(field.next_cell(Vector2i(4, 0)), Vector2i(5, 0))


func test_a_place_without_a_way_stays_where_it_is() -> void:
	var map := StrongholdMap.from_rows(["0#0"])
	var field := _field(map, Vector2i(2, 0))
	assert_false(field.is_reached(Vector2i(0, 0)))
	assert_eq(field.next_cell(Vector2i(0, 0)), Vector2i(0, 0))


func test_every_cave_walks_to_the_castle_in_the_valley() -> void:
	var map := StrongholdMap.valley()
	var middle: Vector2i = VALLEY.CASTLE.get_center()
	var field := _field(map, middle)
	for cave in VALLEY.CAVES:
		assert_eq(_walk(field, cave.cell).back(), middle, "cave %s" % cave.cell)


func test_no_way_slips_between_walls_that_touch_at_a_corner() -> void:
	var map := StrongholdMap.from_rows(["000", "000", "000"])
	var slant: Dictionary[int, int] = {}
	for i in 3:
		slant[map.index(Vector2i(i, 2 - i))] = 90
	var field := _field(map, Vector2i(2, 2), slant)
	assert_eq(field.costs[map.index(Vector2i.ZERO)], 2 * FlowField.DIAGONAL + 90)
	var steps := _walk(field, Vector2i.ZERO)
	assert_true(steps.any(func(cell: Vector2i) -> bool: return slant.has(map.index(cell))))
