extends GutTest


func after_each() -> void:
	BoardSpace.reset()


func test_the_pointer_is_in_the_middle_of_what_it_carries() -> void:
	assert_eq(PlacingView.cell_for(&"wall", Vector2(30.9, 25.1)), Vector2i(30, 25))
	assert_eq(PlacingView.cell_for(&"house", Vector2(30.9, 25.1)), Vector2i(30, 24))
	assert_eq(PlacingView.cell_for(&"house", Vector2(31.0, 25.6)), Vector2i(30, 25))


func test_it_shows_whether_it_fits_and_how_far_it_shoots() -> void:
	var state := Stronghold.create(1)
	BoardSpace.use_map(state.map.cols, state.map.rows)
	var view: PlacingView = add_child_autofree(PlacingView.new())
	assert_false(view.visible)
	view.show_at(state, &"spoolGuard", Vector2i(28, 17))
	assert_true(view.visible)
	assert_eq(view._paint.albedo_color, GreyboxPalette.FITS)
	assert_true(view._ring.visible)
	view.show_at(state, &"house", Vector2i(33, 20))
	assert_eq(view._paint.albedo_color, GreyboxPalette.BLOCKED)
	assert_false(view._ring.visible)
