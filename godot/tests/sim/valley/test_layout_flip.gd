## The flips of a layout's data (#572): the cuts still tile the board, a flip twice is no flip,
## and the places that name an edge or a range move to the other side.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _rects(data: Dictionary) -> Dictionary:
	var base := {}
	LayoutFlip._bases(data["cuts"], base)
	return LayoutCuts.zones_at(data, base)


func test_no_flip_and_an_unknown_flip_leave_the_data_alone() -> void:
	assert_eq(LayoutFlip.apply(VALLEY.DATA, &""), VALLEY.DATA)
	assert_eq(LayoutFlip.apply(VALLEY.DATA, &"z"), VALLEY.DATA)


func test_a_flip_twice_is_the_layout_as_it_was() -> void:
	for flip in LayoutFlip.ALL:
		var twice := LayoutFlip.apply(LayoutFlip.apply(VALLEY.DATA, flip), flip)
		assert_eq(twice["gates"], VALLEY.DATA["gates"], "%s gates" % flip)
		assert_eq(twice["spawn"], VALLEY.DATA["spawn"], "%s spawn" % flip)
		assert_eq(twice["heartstone"], VALLEY.DATA["heartstone"], "%s heartstone" % flip)
		assert_eq(twice["rivers"], VALLEY.DATA["rivers"], "%s rivers" % flip)
		assert_eq(_rects(twice), _rects(VALLEY.DATA), "%s zones" % flip)


func test_the_source_data_is_not_changed() -> void:
	var before := VALLEY.DATA.duplicate(true)
	LayoutFlip.apply(VALLEY.DATA, &"xy")
	assert_eq(VALLEY.DATA, before)


func test_zones_are_mirrored_and_still_tile_the_board() -> void:
	var plain := _rects(VALLEY.DATA)
	var board: Vector2i = VALLEY.DATA["board"]
	for flip in LayoutFlip.ALL:
		var rects := _rects(LayoutFlip.apply(VALLEY.DATA, flip))
		var area := 0
		for name in rects:
			var rect: Rect2i = rects[name]
			var old: Rect2i = plain[name]
			area += rect.get_area()
			if flip != &"y":
				assert_eq(rect.position.x, board.x - old.end.x, "%s %s x" % [flip, name])
			if flip != &"x":
				assert_eq(rect.position.y, board.y - old.end.y, "%s %s y" % [flip, name])
		assert_eq(area, board.x * board.y, "%s tiles the board" % flip)


func test_edges_ranges_and_rivers_move_to_the_other_side() -> void:
	var across := LayoutFlip.apply(VALLEY.DATA, &"x")
	assert_eq(across["spawn"], {"edge": "east", "range": Vector2i(1, 4)})
	assert_eq(across["heartstone"]["edge"], "west")
	assert_eq(across["rivers"][0]["source"]["range"], Vector2i(25, 28))
	var down := LayoutFlip.apply(VALLEY.DATA, &"y")
	assert_eq(down["spawn"], {"edge": "west", "range": Vector2i(19, 22)})
	assert_eq(down["rivers"][0]["source"]["range"], Vector2i(15, 18), "source and mouth swap")
	assert_eq(down["rivers"][0]["mouth"]["range"], Vector2i(11, 14))
	assert_eq(down["rivers"][0]["source"]["edge"], "north")


func test_a_gate_range_changes_its_anchor_when_its_border_runs_along_a_flipped_axis() -> void:
	# ridge_exit sits on a vertical border (it runs along y), the others on horizontal ones
	var down := _gates(LayoutFlip.apply(VALLEY.DATA, &"y"))
	assert_eq(down["ridge_exit"]["anchor"], "end", "a flip along y turns the anchor")
	assert_eq(down["ridge_exit"]["range"], Vector2i(3, 4))
	assert_eq(down["march_gate"]["range"], Vector2i(5, 6), "a horizontal border is not turned by y")
	var across := _gates(LayoutFlip.apply(VALLEY.DATA, &"x"))
	assert_eq(across["march_gate"]["range"], Vector2i(6, 7))
	assert_eq(across["march_gate"]["anchor"], "end")
	assert_eq(across["ridge_gate"]["range"], Vector2i(5, 5), "an end anchor counts from the start")
	assert_false(across["ridge_gate"].has("anchor"), "start is the default anchor")
	assert_eq(across["ridge_exit"]["range"], Vector2i(2, 3), "a vertical border is not turned by x")


func _gates(data: Dictionary) -> Dictionary:
	var found := {}
	for gate in data["gates"]:
		found[gate["id"]] = gate
	return found
