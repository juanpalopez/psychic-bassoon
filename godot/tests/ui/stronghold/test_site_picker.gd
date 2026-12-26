extends GutTest

var _state := Stronghold.create(1)


func test_a_tap_on_any_cell_of_a_site_picks_it() -> void:
	for site in _state.sites:
		for index in site.cells:
			var middle := Vector2(_state.map.cell_at(index)) + Vector2.ONE * 0.5
			assert_eq(SitePicker.at(_state, middle), site)


func test_a_tap_on_the_castle_picks_the_castle() -> void:
	assert_eq(SitePicker.at(_state, Vector2(34.5, 21.5)), _state.castle)


func test_open_ground_picks_nothing_and_a_near_miss_still_counts() -> void:
	assert_null(SitePicker.at(_state, Vector2(34.5, 25.0)))
	var near := Vector2(28.0 - SitePicker.ROOM * 0.5, 18.0)
	assert_eq(SitePicker.at(_state, near), _state.sites[0])
	assert_null(SitePicker.at(_state, Vector2(28.0 - SitePicker.ROOM * 1.5, 18.0)))
