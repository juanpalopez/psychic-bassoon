## The layout validator (#570): it reports a malformed layout file as a list of problems (and
## `valid` logs them with `push_error`, since asserts are stripped from a release build).
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _data() -> Dictionary:
	return VALLEY.DATA.duplicate(true)


func _has(problems: Array[String], part: String) -> bool:
	return problems.any(func(text: String) -> bool: return text.contains(part))


func test_the_valley_layout_has_no_problems() -> void:
	assert_eq(LayoutCheck.problems(VALLEY.DATA), [] as Array[String])
	assert_true(LayoutCheck.valid(VALLEY.DATA))


func test_zone_names_must_be_unique() -> void:
	var data := _data()
	data["zones"][1]["name"] = "outer_march"
	assert_true(_has(LayoutCheck.problems(data), "zone name"), "a duplicate zone name")


func test_draw_must_name_every_draw_once() -> void:
	var data := _data()
	data["draw"] = data["draw"].duplicate()
	data["draw"].erase("river")
	assert_true(_has(LayoutCheck.problems(data), "river"), "a missing draw")
	data = _data()
	data["draw"].append("left")
	assert_true(_has(LayoutCheck.problems(data), "left"), "a draw named twice")
	data = _data()
	data["draw"].append("moat")
	assert_true(_has(LayoutCheck.problems(data), "moat"), "a draw that is nothing")


func test_the_cuts_come_first_in_the_draw_order() -> void:
	var data := _data()
	data["draw"] = (
		["spawn", "left", "right", "march_meadow", "ridge_crossing", "fold_heartkeep"]
		+ data["draw"].slice(6)
	)
	assert_true(_has(LayoutCheck.problems(data), "cuts first"))


func test_a_jittered_cut_must_stay_strictly_inside_its_rectangle() -> void:
	var data := _data()
	data["cuts"]["jitter"] = 12
	assert_true(_has(LayoutCheck.problems(data), "left"), "the cut can reach the board's edge")
	data = _data()
	data["cuts"]["jitter"] = -1
	assert_true(_has(LayoutCheck.problems(data), "left"), "a negative jitter")
	data = _data()
	data["cuts"]["high"]["at"] = 41
	assert_true(_has(LayoutCheck.problems(data), "right"), "the cut is off the board")


func test_a_gate_must_lie_on_a_border_its_zones_share() -> void:
	var data := _data()
	data["gates"][0]["to"] = "ancient_fold"
	assert_true(_has(LayoutCheck.problems(data), "march_gate"), "zones that do not touch")
	data = _data()
	data["gates"][0]["range"] = Vector2i(5, 40)
	assert_true(_has(LayoutCheck.problems(data), "march_gate"), "a range off the border")
	data = _data()
	data["gates"][0]["range"] = Vector2i(6, 5)
	assert_true(_has(LayoutCheck.problems(data), "march_gate"), "a range upside down")


func test_gates_must_follow_the_road() -> void:
	var data := _data()
	data["gates"].remove_at(1)
	assert_true(_has(LayoutCheck.problems(data), "gate"), "a missing gate")
	data = _data()
	data["road"][2] = "nowhere"
	assert_true(_has(LayoutCheck.problems(data), "nowhere"), "a road zone that does not exist")


func test_spawn_heartstone_and_rivers_are_checked() -> void:
	var data := _data()
	data["spawn"]["edge"] = "up"
	assert_true(_has(LayoutCheck.problems(data), "spawn"), "an edge that is not one")
	data = _data()
	data["heartstone"]["range"] = Vector2i(19, 30)
	assert_true(_has(LayoutCheck.problems(data), "heartstone"), "a range off the edge")
	data = _data()
	data["heartstone"]["zone"] = "outer_march"
	assert_true(_has(LayoutCheck.problems(data), "heartstone"), "not on the zone's edge")
	data = _data()
	data["rivers"].append(data["rivers"][0].duplicate())
	assert_true(_has(LayoutCheck.problems(data), "river"), "one river for now")
