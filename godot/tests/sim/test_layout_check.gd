## The layout validator (#570): it reports a malformed layout file as a list of problems (and
## `valid` logs them with `push_error`, since asserts are stripped from a release build). Each
## test names the message it expects, not a part of it.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _data() -> Dictionary:
	return VALLEY.DATA.duplicate(true)


func _says(data: Dictionary, message: String, why: String = "") -> void:
	var found := LayoutCheck.problems(data)
	assert_true(found.has(message), "%s: wanted '%s', got %s" % [why, message, found])


func test_the_valley_layout_has_no_problems() -> void:
	assert_eq(LayoutCheck.problems(VALLEY.DATA), [] as Array[String])
	assert_true(LayoutCheck.valid(VALLEY.DATA))


func test_zone_names_must_be_unique() -> void:
	var data := _data()
	data["zones"][1]["name"] = "outer_march"
	_says(data, "zone name outer_march is used twice")


func test_draw_must_name_every_draw_once() -> void:
	var data := _data()
	data["draw"].erase("river")
	_says(data, "draw names river 0 times, not once", "a missing draw")
	data = _data()
	data["draw"].append("left")
	_says(data, "draw names left 2 times, not once", "a draw named twice")
	data = _data()
	data["draw"].append("moat")
	_says(
		data,
		"draw names moat, which is no cut, gate, river, spawn or heartstone",
		"a draw that is nothing"
	)


func test_the_cuts_come_first_in_the_draw_order() -> void:
	var data := _data()
	data["draw"] = (
		["spawn", "left", "right", "march_meadow", "ridge_crossing", "fold_heartkeep"]
		+ data["draw"].slice(6)
	)
	_says(data, "draw lists the cuts first, but spawn comes before them")


func test_a_gate_without_a_range_follows_the_river() -> void:
	var data := _data()
	data["draw"].erase("crossing_gate")
	data["draw"].insert(data["draw"].find("river"), "crossing_gate")
	_says(
		data,
		"draw: crossing_gate has no range, so it follows the river, but comes before it",
		"the Crossing's row needs the river"
	)


func test_the_river_reads_the_gate_that_leaves_the_zone_the_crossing_enters() -> void:
	var data := _data()
	data["draw"].erase("ridge_gate")
	data["draw"].insert(data["draw"].find("river") + 1, "ridge_gate")
	_says(
		data,
		"draw: ridge_gate leaves the zone crossing_gate enters, so the river reads it first",
		"the river reads the ridge gate's column"
	)


func test_a_jittered_cut_must_stay_strictly_inside_its_rectangle() -> void:
	var data := _data()
	data["cuts"]["jitter"] = 12
	_says(data, "cut left can leave its rectangle (jitter 12 at 12)", "reaches the board's edge")
	data = _data()
	data["cuts"]["jitter"] = -1
	_says(data, "cut left can leave its rectangle (jitter -1 at 12)", "a negative jitter")
	data = _data()
	data["cuts"]["high"]["at"] = 41
	_says(data, "cut right can leave its rectangle (jitter 1 at 41)", "off the board")


func test_every_ranged_gate_needs_a_border_its_zones_share() -> void:
	# The March and the Crossing only touch at a corner.
	var data := _data()
	data["road"][1] = "bluewater_crossing"
	data["road"][2] = "sunken_meadow"
	data["gates"][0]["to"] = "bluewater_crossing"
	_says(data, "gate march_gate: its zones share no border", "zones that touch at a corner")


func test_a_gate_range_must_fit_its_border() -> void:
	var data := _data()
	data["gates"][0]["range"] = Vector2i(5, 40)
	_says(
		data,
		"gate march_gate: the range (5, 40) does not fit its border of 12 cells",
		"off the border"
	)
	data = _data()
	data["gates"][0]["range"] = Vector2i(6, 5)
	_says(
		data, "gate march_gate: the range (6, 5) does not fit its border of 12 cells", "upside down"
	)


func test_gates_must_follow_the_road() -> void:
	var data := _data()
	data["gates"][0]["to"] = "ancient_fold"
	_says(data, "gate march_gate is not between outer_march and sunken_meadow")
	data = _data()
	data["gates"].remove_at(1)
	data["draw"].erase("crossing_gate")
	_says(data, "the road needs one gate between each pair of neighbours", "a missing gate")
	data = _data()
	data["road"][2] = "nowhere"
	_says(data, "the road visits nowhere, which is not a zone")


func test_spawn_and_heartstone_are_checked() -> void:
	var data := _data()
	data["spawn"]["edge"] = "up"
	_says(data, "spawn: up is not an edge")
	data = _data()
	data["heartstone"]["range"] = Vector2i(19, 30)
	_says(data, "heartstone: the range (19, 30) does not fit its edge")
	data = _data()
	data["heartstone"]["zone"] = "outer_march"
	_says(data, "heartstone: (39, 19) is not on the edge of outer_march")


func test_a_layout_has_exactly_one_river_for_now() -> void:
	var data := _data()
	var second: Dictionary = data["rivers"][0].duplicate(true)
	second["id"] = "second_river"
	data["rivers"].append(second)
	data["draw"].append("second_river")
	_says(data, "river: a layout has exactly one river for now, not 2")


func test_the_river_runs_from_the_north_edge_to_the_south_edge() -> void:
	var data := _data()
	data["rivers"][0]["source"]["edge"] = "west"
	_says(
		data, "river river must have its source on the north edge and its mouth on the south edge"
	)
	data = _data()
	data["rivers"][0]["mouth"]["range"] = Vector2i(15, 45)
	_says(data, "river river: the range (15, 45) does not fit its edge")


func test_a_zone_needs_a_known_kit() -> void:
	var data := _data()
	data["zones"][0]["role"] = 9
	_says(data, "zone outer_march: 9 is not a kit")


func test_the_zones_list_follows_the_road() -> void:
	var data := _data()
	var zones: Array = data["zones"]
	var first: Dictionary = zones[0]
	zones[0] = zones[1]
	zones[1] = first
	_says(data, "zones: the list must follow the road order")


func test_exactly_one_heartkeep_approach_and_last_on_the_road() -> void:
	var data := _data()
	data["zones"][0]["role"] = ValleyPlan.Id.HEARTKEEP_APPROACH
	_says(data, "the road has 2 Heartkeep Approaches, not exactly one")
	data = _data()
	data["zones"][5]["role"] = ValleyPlan.Id.OUTER_MARCH
	_says(data, "the road has 0 Heartkeep Approaches, not exactly one")
	data = _data()
	data["zones"][4]["role"] = ValleyPlan.Id.HEARTKEEP_APPROACH
	data["zones"][5]["role"] = ValleyPlan.Id.ANCIENT_FOLD
	_says(data, "the Heartkeep Approach is not last on the road")


func test_a_river_needs_a_bluewater_crossing() -> void:
	var data := _data()
	data["zones"][2]["role"] = ValleyPlan.Id.OUTER_MARCH
	_says(data, "the layout has a river and no Bluewater Crossing zone")


func test_every_key_the_draw_reads_is_there_with_its_type() -> void:
	for key in ["board", "cuts", "draw", "zones", "road", "gates", "spawn", "heartstone", "rivers"]:
		var data := _data()
		data.erase(key)
		_says(data, "the layout has no %s" % key)
	var data := _data()
	data["road"] = "outer_march"
	_says(data, "road is not a Array")
	data = _data()
	data["zones"][0].erase("role")
	_says(data, "zones: each zone needs a name (a String) and a role (an int)")
