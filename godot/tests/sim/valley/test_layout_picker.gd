## The layout picker (#572): the pick comes from its own stream, is the same for a seed every time,
## and with one layout on the board the default board is the valley as it was.
extends GutTest

const LIBRARY := preload("res://content/valley/layout_library.gd")
const VALLEY := preload("res://content/valley/layouts/valley.gd")

const TWO := {&"valley": {"id": "valley"}, &"toy": {"id": "toy"}}


func test_the_library_holds_the_valley_and_the_board_picks_from_it_only() -> void:
	assert_eq(LIBRARY.ALL[&"valley"], VALLEY.DATA)
	assert_eq(LIBRARY.ON_BOARD, [&"valley"] as Array[StringName])
	for id in LIBRARY.ON_BOARD:
		assert_true(LIBRARY.ALL.has(id), "%s is in the library" % id)


func test_with_one_layout_every_seed_picks_the_valley() -> void:
	for seed in range(1, 40):
		var picked := LayoutPicker.pick(seed)
		assert_eq(picked["id"], &"valley")
		assert_eq(picked["data"], VALLEY.DATA)


func test_the_pick_is_the_same_for_a_seed_and_spreads_over_the_layouts() -> void:
	var seen := {}
	for seed in range(1, 60):
		var first := LayoutPicker.pick(seed, &"", [&"valley", &"toy"], TWO)
		var again := LayoutPicker.pick(seed, &"", [&"valley", &"toy"], TWO)
		assert_eq(first["id"], again["id"], "seed %d" % seed)
		seen[first["id"]] = true
	assert_eq(seen.size(), 2, "both layouts come up")


func test_a_layout_asked_for_wins_and_an_unknown_one_falls_back_to_the_pick() -> void:
	var board: Array = [&"valley"]
	assert_eq(LayoutPicker.pick(7, &"toy", board, TWO)["id"], &"toy")
	assert_eq(LayoutPicker.pick(7, &"nope", board, TWO)["id"], &"valley")
	assert_push_warning_count(1)


func test_the_pick_draws_from_its_own_stream() -> void:
	var streams := [
		Streams.MAP,
		Streams.WAVES,
		Streams.ROUTES,
		Streams.SOCKETS,
		Streams.SECOND_SOURCE,
		Streams.TERRAIN,
		Streams.VALLEY_PLAN,
		Streams.VALLEY_LAYOUT,
		Streams.VALLEY_FORK,
		Streams.VALLEY_PIECES,
		Streams.VALLEY_SECTION,
		Streams.VALLEY_LAYOUT_SECTION,
		Streams.SCENERY,
	]
	assert_false(streams.has(Streams.VALLEY_PICK), "no other stream is the pick's")
	var rng := Rng.derive(5, Streams.VALLEY_PICK)
	var again := Rng.derive(5, Streams.VALLEY_PICK)
	assert_eq(rng.next_int(1000), again.next_int(1000))


func test_the_valley_asked_for_by_id_is_the_default_board_map() -> void:
	for seed in [1, 2, 3, 17]:
		var plain := MapGen.generate_layout_valley(seed, true)
		var named := MapGen.generate_layout_valley(seed, true, &"valley")
		assert_not_null(plain)
		assert_eq(named.path, plain.path, "seed %d" % seed)
		assert_eq(named.sockets, plain.sockets, "seed %d" % seed)
		assert_eq(named.route_curves.size(), plain.route_curves.size())
		assert_eq(MapGen.game_map(seed, &"valley").sockets, plain.sockets)


func test_game_create_takes_a_layout_id_on_the_game_board_only() -> void:
	var plain := Game.create(3)
	var named := Game.create(3, 32, 20, false, 2, true, &"valley")
	assert_eq(named.map.sockets, plain.map.sockets)
	assert_eq(named.map.cols, plain.map.cols)
	# a mechanic board ignores the id: it is not the game board
	var small := Game.create(3, 16, 11, false, 2, true, &"valley")
	assert_eq(small.map.cols, 16)
