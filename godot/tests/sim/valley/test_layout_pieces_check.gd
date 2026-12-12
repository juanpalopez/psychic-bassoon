## The `pieces` key of a layout file (#574, `docs/rfcs/2026-12-10-layout-library.md`, section 5):
## it is optional, and when it is there each entry is checked before a draw reads it.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


func _with(pieces: Variant) -> Dictionary:
	var data := VALLEY.DATA.duplicate(true)
	data["pieces"] = pieces
	return data


func _entry() -> Dictionary:
	return {"piece": "watchtowerKnoll", "zones": ["outer_march"], "chance": 100}


func _problems(pieces: Variant) -> Array[String]:
	return LayoutCheck.problems(_with(pieces))


func test_the_valley_lists_no_pieces_and_is_valid() -> void:
	assert_false(VALLEY.DATA.has("pieces"), "the game board's layout places nothing")
	assert_eq(LayoutCheck.problems(VALLEY.DATA), [] as Array[String])


func test_a_known_piece_in_a_known_zone_is_valid() -> void:
	assert_eq(_problems([_entry()]), [] as Array[String])
	assert_eq(_problems([]), [] as Array[String])


func test_pieces_must_be_an_array() -> void:
	assert_eq(_problems({}), ["pieces is not a Array"] as Array[String])
	assert_eq(_problems("x"), ["pieces is not a Array"] as Array[String])


func test_a_chance_of_0_and_of_100_is_accepted() -> void:
	for chance in [0, 100]:
		var entry := _entry()
		entry["chance"] = chance
		assert_eq(_problems([entry]), [] as Array[String])


func test_zones_are_a_list_of_strings_and_a_string_name_is_not_one() -> void:
	var want: Array[String] = [
		"pieces: each piece needs a piece id, zones (Strings) and a chance (an int)"
	]
	for zones in [[5], "outer_march", [&"outer_march"], ["outer_march", 5]]:
		var entry := _entry()
		entry["zones"] = zones
		assert_eq(_problems([entry]), want, str(zones))


func test_a_zone_whose_kit_refuses_the_piece_is_reported() -> void:
	var entry := _entry()
	entry["zones"] = ["outer_march", "broken_ridge"]
	var want: Array[String] = [
		"pieces: watchtowerKnoll cannot sit in the zone broken_ridge, whose kit refuses it"
	]
	assert_eq(_problems([entry]), want)


func test_a_zone_listed_twice_in_one_piece_is_reported() -> void:
	var entry := _entry()
	entry["zones"] = ["outer_march", "outer_march"]
	var want: Array[String] = ["pieces: watchtowerKnoll lists the zone outer_march twice"]
	assert_eq(_problems([entry]), want)


func test_an_entry_needs_its_keys_with_their_types() -> void:
	var want: Array[String] = [
		"pieces: each piece needs a piece id, zones (Strings) and a chance (an int)"
	]
	for bad in [
		5,
		{"zones": ["outer_march"], "chance": 100},
		{"piece": "watchtowerKnoll", "chance": 100},
		{"piece": "watchtowerKnoll", "zones": ["outer_march"]},
		{"piece": 3, "zones": ["outer_march"], "chance": 100},
		{"piece": "watchtowerKnoll", "zones": ["outer_march"], "chance": 1.5},
	]:
		assert_eq(_problems([bad]), want, str(bad))


func test_an_unknown_piece_is_reported() -> void:
	var entry := _entry()
	entry["piece"] = "ruinedKeep"
	assert_eq(_problems([entry]), ["pieces: ruinedKeep is not a piece"] as Array[String])


func test_an_unknown_zone_is_reported() -> void:
	var entry := _entry()
	entry["zones"] = ["outer_march", "nowhere"]
	var want: Array[String] = [
		"pieces: watchtowerKnoll names the zone nowhere, which the layout does not have"
	]
	assert_eq(_problems([entry]), want)


func test_a_piece_needs_a_zone() -> void:
	var entry := _entry()
	entry["zones"] = []
	assert_eq(_problems([entry]), ["pieces: watchtowerKnoll lists no zone"] as Array[String])


func test_a_chance_is_a_whole_percent() -> void:
	for chance in [-1, 101]:
		var entry := _entry()
		entry["chance"] = chance
		var want: Array[String] = [
			"pieces: watchtowerKnoll has a chance of %d, want 0 to 100" % chance
		]
		assert_eq(_problems([entry]), want)


func test_a_piece_is_listed_once() -> void:
	var want: Array[String] = ["pieces: watchtowerKnoll is listed twice, at most one per map"]
	assert_eq(_problems([_entry(), _entry()]), want)
