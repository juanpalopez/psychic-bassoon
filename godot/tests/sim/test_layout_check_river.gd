## The river items of the layout validator (#588): a river the data cannot draw is refused before
## any draw, with a message that names the river. Each test names the message it expects.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _data() -> Dictionary:
	return VALLEY.DATA.duplicate(true)


func _says(data: Dictionary, message: String, why: String = "") -> void:
	var found := LayoutCheck.problems(data)
	assert_true(found.has(message), "%s: wanted '%s', got %s" % [why, message, found])


func test_a_river_may_run_between_any_two_edges() -> void:
	var data := _data()
	data["rivers"][0]["source"] = {"edge": "west", "range": Vector2i(5, 8)}
	data["rivers"][0]["mouth"] = {"edge": "east", "range": Vector2i(2, 4)}
	assert_eq(LayoutCheck.problems(data), [] as Array[String])


func test_a_range_fits_the_edge_it_is_on() -> void:
	var data := _data()
	data["rivers"][0]["source"] = {"edge": "west", "range": Vector2i(20, 30)}
	_says(data, "river river: the range (20, 30) does not fit its edge", "rows, not columns")
	data = _data()
	data["rivers"][0]["source"]["edge"] = "up"
	_says(data, "river river: up is not an edge")


func test_a_river_is_whole() -> void:
	var data := _data()
	data["rivers"][0].erase("width")
	_says(data, "river river: width must be a whole number")
	data = _data()
	data["rivers"][0]["source"] = {"edge": "north"}
	_says(data, "river river: its source needs an edge (a String) and a range (a Vector2i)")
	data = _data()
	data["rivers"][0]["width"] = 0
	_says(data, "river river: mids and wobble are at least 0 and width at least 1")
	data = _data()
	data["rivers"][0]["through"] = [Vector2i(50, 3)]
	_says(data, "river river: through must be an Array of cells on the board")
	data = _data()
	data["rivers"][0]["through"] = "here"
	_says(data, "river river: through must be an Array of cells on the board")


func test_a_river_is_a_dictionary_with_an_id() -> void:
	var data := _data()
	data["rivers"] = ["river"]
	_says(data, "rivers: each river needs an id (a String)")


func test_a_layout_needs_a_river() -> void:
	var data := _data()
	data["rivers"] = []
	data["draw"].erase("river")
	_says(data, "rivers: a layout needs a river, none is listed")


func test_a_rivers_id_is_its_own() -> void:
	var data := _data()
	data["rivers"][0]["id"] = "left"
	_says(data, "river left: the id is already a cut")
	data = _data()
	data["rivers"][0]["id"] = "march_gate"
	_says(data, "river march_gate: the id is already a gate")


func test_a_river_needs_a_leg_between_its_ends() -> void:
	var data := _data()
	data["rivers"][0]["mouth"] = {"edge": "north", "range": Vector2i(20, 25)}
	_says(data, "river river: source and mouth are on the same edge, with no through cell")
	data["rivers"][0]["through"] = [Vector2i(12, 9), Vector2i(12, 9)]
	_says(data, "river river: the through cell (12, 9) repeats, a leg of no length")


func test_a_wobbled_point_may_not_leave_the_board() -> void:
	var data := _data()
	data["rivers"][0]["source"] = {"edge": "west", "range": Vector2i(0, 2)}
	data["rivers"][0]["mouth"] = {"edge": "east", "range": Vector2i(0, 2)}
	data["rivers"][0]["wobble"] = 3
	_says(data, "river river: a wobbled point can leave the board")
	data["rivers"][0]["wobble"] = 0
	assert_eq(LayoutCheck.problems(data), [] as Array[String])
