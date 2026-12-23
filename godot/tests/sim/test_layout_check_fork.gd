## The fork and the river's gate in a layout file (#571): what `LayoutCheck` says when they are
## wrong.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _data() -> Dictionary:
	return VALLEY.DATA.duplicate(true)


func _says(data: Dictionary, message: String) -> void:
	var found := LayoutCheck.problems(data)
	assert_true(found.has(message), "wanted '%s', got %s" % [message, found])


func test_the_fork_names_two_gates() -> void:
	var data := _data()
	data["fork"]["split"] = "moat"
	_says(data, "fork: split gate moat is not a gate")


func test_the_fork_runs_from_the_gate_before_the_river_to_the_gate_after_it() -> void:
	var data := _data()
	data["fork"]["split"] = "heartkeep_gate"
	_says(data, "fork: the split gate heartkeep_gate must lead into the zone before the river")
	data = _data()
	data["fork"]["merge"] = "march_gate"
	_says(data, "fork: the merge gate march_gate must leave the zone after the river")


func test_the_valley_has_a_fork_and_a_layout_without_one_is_valid() -> void:
	assert_true(VALLEY.DATA.has("fork"))
	var data := _data()
	data.erase("fork")
	assert_eq(LayoutCheck.problems(data), [] as Array[String])


func test_every_gate_without_a_range_is_a_river_gate() -> void:
	var data := _data()
	data["gates"][0].erase("range")
	data["draw"].erase("march_gate")
	data["draw"].insert(data["draw"].find("river") + 1, "march_gate")
	_says(data, "gate march_gate: needs the river it crosses, one the layout has")
	_says(data, "gate march_gate: leads into sunken_meadow, which is not a Bluewater Crossing")


func test_a_river_needs_its_gate_and_every_layout_needs_a_river() -> void:
	var data := _data()
	data["gates"][1]["range"] = Vector2i(1, 2)
	_says(data, "gates: the river has no gate without a range")
	assert_null(ValleyLayout._draw(7, Rng.derive(7, Streams.VALLEY_LAYOUT), null, data))
	assert_push_error("gates: the river has no gate without a range")
	data = _data()
	data["rivers"] = []
	data["draw"].erase("river")
	_says(data, "rivers: a layout needs a river, none is listed")


func test_the_fork_and_the_gates_are_well_formed() -> void:
	var data := _data()
	data["fork"] = "march_gate"
	_says(data, "fork: needs a split gate and a merge gate (Strings)")
	data = _data()
	data["fork"].erase("merge")
	_says(data, "fork: needs a split gate and a merge gate (Strings)")
	data = _data()
	data["gates"][0].erase("from")
	_says(data, "gates: each gate needs an id, a from and a to (Strings)")
	data = _data()
	data["gates"][0]["range"] = "wide"
	_says(data, "gates: gate march_gate has a range that is not a Vector2i")


func test_a_tuning_hero_start_that_is_no_zone_fails_the_draw() -> void:
	var data := _data()
	data["tuning"]["hero_start"] = "moat"
	assert_null(ValleyLayout._draw(7, Rng.derive(7, Streams.VALLEY_LAYOUT), null, data))
	assert_push_error("tuning: hero_start moat is not a zone")
