## The tie of a river to its Crossing (#588): what `LayoutCheck` says when a river gate does not
## name a river, a Crossing has no river gate or no exit, or a river is crossed by no gate.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _data() -> Dictionary:
	return VALLEY.DATA.duplicate(true)


func _says(data: Dictionary, message: String) -> void:
	var found := LayoutCheck.problems(data)
	assert_true(found.has(message), "wanted '%s', got %s" % [message, found])


func test_the_valley_names_its_river_on_the_crossing_gate() -> void:
	assert_eq(VALLEY.DATA["gates"][1]["river"], "river")
	assert_eq(LayoutCheck.problems(VALLEY.DATA), [] as Array[String])


func test_a_river_gate_names_a_river_the_layout_has() -> void:
	var data := _data()
	data["gates"][1].erase("river")
	_says(data, "gate crossing_gate: needs the river it crosses, one the layout has")
	data = _data()
	data["gates"][1]["river"] = "moat"
	_says(data, "gate crossing_gate: needs the river it crosses, one the layout has")


func test_a_river_is_crossed_by_a_gate() -> void:
	var data := _data()
	var second: Dictionary = data["rivers"][0].duplicate(true)
	second["id"] = "brook"
	data["rivers"].append(second)
	data["draw"].append("brook")
	_says(data, "river brook: no gate crosses it")


func test_a_river_gate_leads_into_a_crossing() -> void:
	var data := _data()
	data["zones"][2]["role"] = ValleyPlan.Id.BROKEN_RIDGE
	data["zones"][3]["role"] = ValleyPlan.Id.BLUEWATER_CROSSING
	_says(
		data, "gate crossing_gate: leads into bluewater_crossing, which is not a Bluewater Crossing"
	)


func test_a_crossing_is_entered_by_one_river_gate() -> void:
	var data := _data()
	data["gates"][1]["range"] = Vector2i(1, 2)
	_says(data, "zone bluewater_crossing: is entered by 0 river gates, not one")


func test_a_crossing_leaves_by_a_gate_with_a_range() -> void:
	var data := _data()
	data["gates"][2].erase("range")
	var found: Array[String] = []
	var base := {"left": 12, "right": 30}
	for id in ["march_meadow", "ridge_crossing", "fold_heartkeep"]:
		base[id] = 11
	LayoutCheck._tie_problems(data, LayoutCuts.zones_at(data, base), found)
	assert_has(found, "zone bluewater_crossing: needs an exit gate with a range")
