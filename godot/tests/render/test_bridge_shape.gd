## The card bridge's shape (#622) at every crossing length and both road widths: a capped post at
## each corner outside the deck, and nothing over the deck's height inside its width, where the
## foes walk.
extends GutTest

const LOOKS := preload("res://render/diorama/diorama_looks.gd")
const WIDTHS: Array[float] = [0.9, 2.0]
const FIRST := Vector2i(10, 10)


## A map with one crossing of `length` bridge cells and nothing else.
func _crossing(length: int, road_width: float, horizontal: bool) -> GameMap:
	var map := GameMap.new()
	map.road_width = road_width
	for k in length:
		var bridge := GameMap.Bridge.new()
		bridge.cell = FIRST + (Vector2i(k, 0) if horizontal else Vector2i(0, k))
		bridge.horizontal = horizontal
		map.bridges.append(bridge)
	return map


func test_four_posts_stand_outside_the_deck_and_nothing_covers_it() -> void:
	for length in range(1, LOOKS.BRIDGE_MAX_CELLS + 1):
		for width: float in WIDTHS:
			for horizontal: bool in [true, false]:
				_check(length, width, horizontal)


func _check(length: int, road_width: float, horizontal: bool) -> void:
	var label := "length %d width %s horizontal %s" % [length, road_width, horizontal]
	var map := _crossing(length, road_width, horizontal)
	# level banks, and a gorge under the bridge cells, so the legs are drawn too
	var height := func(cell: Vector2i) -> float:
		for bridge in map.bridges:
			if bridge.cell == cell:
				return TerrainField.GORGE_FLOOR
		return 0.0
	var top := RoadBedBuilder.deck_top(map.bridges[0], height)
	var mesh := RoadBedBuilder.bridge_mesh(map, height)
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var origin := BoardSpace.point_to_world(0.0, 0.0)
	var along := 0 if horizontal else 1
	var middle := Vector2(FIRST) + Vector2(0.5, 0.5)
	middle[along] += float(length - 1) / 2.0
	var half := RoadDimensions.deck_width(road_width) / 2.0
	var tip := top + LOOKS.POST_RISE + LOOKS.CAP_HEIGHT
	var caps := {}
	var covering := 0
	for v in vertices:
		var off := Vector2(v.x - origin.x, v.z - origin.z) - middle
		if v.y > top + 1e-4 and absf(off[1 - along]) < half - 1e-4:
			covering += 1
		if absf(v.y - tip) < 1e-4:
			assert_gt(absf(off[1 - along]), half, "a post outside the deck, " + label)
			caps[Vector2i(signi(roundi(off.x * 100.0)), signi(roundi(off.y * 100.0)))] = true
	assert_eq(covering, 0, "nothing above the deck inside its width, " + label)
	assert_eq(caps.size(), 4, "a capped post at each corner, " + label)


## Wear is one plank of each kind, never an end plank, and the same every time.
func test_each_bridge_has_one_of_each_wear_between_its_end_planks() -> void:
	for planks in [RoadBedBuilder.LOOKS.PLANKS, RoadBedBuilder.LOOKS.PLANKS + 8]:
		for map_seed in range(1, 41):
			var worn := RoadBedBuilder.worn_planks(planks, FIRST, map_seed)
			assert_eq(worn, RoadBedBuilder.worn_planks(planks, FIRST, map_seed))
			var kinds := worn.values()
			kinds.sort()
			assert_eq(kinds, [1, 2, 3, 4], "planks %d seed %d" % [planks, map_seed])
			for index: int in worn:
				assert_between(index, 1, planks - 2)


func test_no_two_plank_tops_overlap() -> void:
	var closed := 0
	for map_seed in 300:
		for span: float in [1.7, 2.1, 2.7, 3.1, 5.1]:
			var planks := int(floor(float(LOOKS.PLANKS) * span / LOOKS.BRIDGE_SPAN + 0.5))
			var cell := Vector2i(map_seed % 40, map_seed % 24)
			# the longest and the shortest a plank can be
			var before := RoadBedBuilder.plank_corners(0, planks, span, 1.0, cell, map_seed)
			for k in range(1, planks):
				var after := RoadBedBuilder.plank_corners(k, planks, span, 0.95, cell, map_seed)
				if after[0].x <= before[1].x or after[3].x <= before[2].x:
					closed += 1
				before = after
	assert_eq(closed, 0, "plank ends that touch or cross")
