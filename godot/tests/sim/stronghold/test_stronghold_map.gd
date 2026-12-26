## The hand-made valley is whole: every cave, area and wall-to-wall pass can be walked.
extends GutTest

const VALLEY := preload("res://content/stronghold/valley_map.gd")


func test_the_valley_is_68_by_44() -> void:
	var map := StrongholdMap.valley()
	assert_eq(Vector2i(map.cols, map.rows), Vector2i(68, 44))


func test_every_open_cell_can_reach_the_castle() -> void:
	var map := StrongholdMap.valley()
	var field := FlowField.toward(map, PackedInt32Array([map.index(VALLEY.CASTLE.get_center())]))
	var lost: Array[Vector2i] = []
	for i in map.ground.size():
		if map.is_open(map.cell_at(i)) and field.costs[i] >= FlowField.UNREACHED:
			lost.append(map.cell_at(i))
	assert_eq(lost, [] as Array[Vector2i])


func test_every_cave_is_on_open_ground_in_its_own_area() -> void:
	var map := StrongholdMap.valley()
	for cave in VALLEY.CAVES:
		assert_true(map.is_open(cave.cell), "cave %s is open" % cave.cell)
		assert_eq(map.area_of(cave.cell), cave.area, "cave %s" % cave.cell)


func test_the_castle_stands_on_open_ground_in_the_heartkeep() -> void:
	var map := StrongholdMap.valley()
	for y in range(VALLEY.CASTLE.position.y, VALLEY.CASTLE.end.y):
		for x in range(VALLEY.CASTLE.position.x, VALLEY.CASTLE.end.x):
			assert_eq(map.area_of(Vector2i(x, y)), 0)


func test_every_area_has_ground() -> void:
	var map := StrongholdMap.valley()
	for area in VALLEY.AREAS.size():
		assert_true(map.areas.has(area), "area %d" % area)


func test_nobody_stands_on_cliffs_in_the_river_or_off_the_map() -> void:
	var map := StrongholdMap.from_rows(["0~=#"])
	assert_true(map.is_open(Vector2i(0, 0)))
	assert_false(map.is_open(Vector2i(1, 0)))
	assert_true(map.is_open(Vector2i(2, 0)))
	assert_false(map.is_open(Vector2i(3, 0)))
	assert_false(map.is_open(Vector2i(4, 0)))
	assert_false(map.is_open(Vector2i(0, -1)))
