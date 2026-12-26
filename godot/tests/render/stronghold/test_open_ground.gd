extends GutTest

var _map := StrongholdMap.valley()


func after_each() -> void:
	BoardSpace.reset()


func test_cliffs_stand_up_and_the_river_lies_low() -> void:
	assert_gt(OpenGround.height_of(StrongholdMap.Ground.CLIFF), 0.0)
	assert_lt(OpenGround.height_of(StrongholdMap.Ground.RIVER), 0.0)
	assert_eq(OpenGround.height_of(StrongholdMap.Ground.BRIDGE), 0.0)


func test_every_cell_has_the_colour_of_its_ground_or_area() -> void:
	for i in _map.ground.size():
		var cell := _map.cell_at(i)
		var colour := OpenGround.colour_of(_map, cell)
		if _map.ground[i] == StrongholdMap.Ground.CLIFF:
			assert_eq(colour, GreyboxPalette.CLIFF)
		elif _map.ground[i] == StrongholdMap.Ground.RIVER:
			assert_eq(colour, GreyboxPalette.RIVER)
		elif _map.ground[i] != StrongholdMap.Ground.BRIDGE:
			assert_has(GreyboxPalette.AREAS, colour)


func test_the_mesh_covers_the_map_and_the_forest_round_it() -> void:
	BoardSpace.use_map(_map.cols, _map.rows)
	var ground: OpenGround = add_child_autofree(OpenGround.new())
	ground.show_map(_map)
	var box := ground.mesh.get_aabb()
	assert_almost_eq(box.size.x, _map.cols + 2.0 * OpenGround.MARGIN, 0.01)
	assert_almost_eq(box.size.z, _map.rows + 2.0 * OpenGround.MARGIN, 0.01)
	assert_almost_eq(box.end.y, OpenGround.CLIFF_HEIGHT, 0.001)
