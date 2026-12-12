## The layout's tuning (#571): what `LayoutCheck` says when it is missing or wrong.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _data() -> Dictionary:
	return VALLEY.DATA.duplicate(true)


func _says(data: Dictionary, message: String) -> void:
	var found := LayoutCheck.problems(data)
	assert_true(found.has(message), "wanted '%s', got %s" % [message, found])


func test_the_hero_starts_in_a_zone() -> void:
	var data := _data()
	data["tuning"]["hero_start"] = "moat"
	_says(data, "tuning: hero_start moat is not a zone")


func test_the_hero_caps_name_kits_the_layout_has() -> void:
	var data := _data()
	data["tuning"]["hero_caps"] = [Vector2i(1, 37), Vector2i(2, 25)]
	data["zones"][3]["role"] = ValleyPlan.Id.OUTER_MARCH
	_says(data, "tuning: hero_caps names kit 1, which no zone has")


func test_the_tuning_is_there_and_well_formed() -> void:
	var data := _data()
	data.erase("tuning")
	_says(data, "the layout has no tuning")
	data = _data()
	data["tuning"].erase("hero_start")
	_says(data, "tuning: hero_start must be a zone name (a String)")
	data = _data()
	data["tuning"]["hero_start"] = 3
	_says(data, "tuning: hero_start must be a zone name (a String)")
	data = _data()
	data["tuning"].erase("hero_caps")
	_says(data, "tuning: hero_caps must be an Array of Vector2i")
	data = _data()
	data["tuning"]["hero_caps"] = "none"
	_says(data, "tuning: hero_caps must be an Array of Vector2i")
	data = _data()
	data["tuning"]["hero_caps"] = [Vector2i(1, 37), 5]
	_says(data, "tuning: hero_caps must be an Array of Vector2i")
