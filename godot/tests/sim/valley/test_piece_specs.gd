## What the generator does with a `pieces` list that `LayoutCheck` would have refused (#574):
## it skips the entry and never crashes.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _specs(pieces: Variant) -> Array[Dictionary]:
	var data := VALLEY.DATA.duplicate(true)
	data["pieces"] = pieces
	return ValleyLayout.piece_specs(data)


func test_a_layout_without_pieces_has_no_specs() -> void:
	assert_true(ValleyLayout.piece_specs(VALLEY.DATA).is_empty())


func test_zones_become_slot_ids() -> void:
	var specs := _specs(
		[{"piece": "watchtowerKnoll", "zones": ["sunken_meadow", "outer_march"], "chance": 50}]
	)
	assert_eq(specs.size(), 1)
	assert_eq(specs[0]["slots"], [1, 0] as Array[int])
	assert_eq(specs[0]["chance"], 50)


func test_bad_pieces_are_skipped_not_crashed_on() -> void:
	assert_true(_specs("x").is_empty())
	assert_true(_specs({"a": 1}).is_empty())
	assert_true(_specs([5, "x", {"piece": "watchtowerKnoll"}]).is_empty())
	assert_true(_specs([{"zones": "outer_march"}]).is_empty())


func test_a_zone_that_is_not_a_zone_of_the_layout_is_dropped() -> void:
	var specs := _specs([{"piece": "watchtowerKnoll", "zones": [5, "nowhere", "outer_march"]}])
	assert_eq(specs[0]["slots"], [0] as Array[int])


func test_a_spec_without_slots_or_with_a_bad_slot_places_nothing() -> void:
	var layout := ValleyLayout.generate(1, 40, 24, true, true)
	var sections := ValleyLayout.sections()
	var plain := ValleyStitcher.build(1, 40, 24, sections, layout, true)
	for spec in [
		{"piece": "watchtowerKnoll", "chance": 100},
		{"piece": "watchtowerKnoll", "chance": 100, "slots": "x"},
		{"piece": "watchtowerKnoll", "chance": 100, "slots": [-1, 99]},
		{"piece": "nothing", "chance": 100, "slots": [0]},
		{},
	]:
		layout.pieces = [spec] as Array[Dictionary]
		var map := ValleyStitcher.build(1, 40, 24, sections, layout, true)
		assert_eq(map.sockets, plain.sockets, str(spec))
