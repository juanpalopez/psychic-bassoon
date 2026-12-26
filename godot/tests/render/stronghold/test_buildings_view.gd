extends GutTest

var _state: StrongholdState
var _view: BuildingsView


func before_each() -> void:
	_state = Stronghold.create(1)
	BoardSpace.use_map(_state.map.cols, _state.map.rows)
	_view = add_child_autofree(BuildingsView.new())


func after_each() -> void:
	BoardSpace.reset()


func test_what_stands_is_drawn_once_and_goes_when_it_is_removed() -> void:
	var site := _build(&"house")
	var nodes := _view.get_children()
	assert_eq(_view._nodes.keys(), [_state.castle.id, site.id])
	_view.sync(_state)
	assert_eq(_view.get_children(), nodes)
	StrongholdBuildings.remove(_state, site.id)
	_view.sync(_state)
	assert_eq(_view._nodes.keys(), [_state.castle.id])


func _build(type: StringName) -> StrongholdBuilding:
	var site := StrongholdKit.put(_state, type)
	_view.sync(_state)
	return site


func _built(site: StrongholdBuilding) -> Node3D:
	return _view._nodes[site.id].get_node("Built")


## The room the blocks of a building take, in the world.
func _box(site: StrongholdBuilding) -> AABB:
	var box := AABB()
	for part: MeshInstance3D in _built(site).find_children("*", "MeshInstance3D", true, false):
		var room := part.transform * part.get_aabb()
		box = room if box.size == Vector3.ZERO else box.merge(room)
	return box


func test_a_built_tower_uses_todays_model_and_shoots_from_above_the_ground() -> void:
	var site := _build(&"spoolGuard")
	var tower: TowerView = _built(site).get_node("Tower")
	var at := BoardSpace.point_to_world(site.x, site.y)
	assert_almost_eq(
		Vector2(tower.position.x, tower.position.z), Vector2(at.x, at.z), Vector2.ONE * 0.001
	)
	assert_gt(_view.muzzle(site).y, 0.3)
	assert_gt(_view.muzzle(_state.castle).y, 1.0)


func test_a_line_of_wall_has_no_gaps_and_a_fallen_piece_lies_flat() -> void:
	var line := StrongholdKit.wall_line(_state, Rect2i(30, 25, 4, 1))
	_view.sync(_state)
	var rooms := _view._walls._rooms
	assert_eq(rooms.size(), 4)
	for i in range(1, 4):
		assert_almost_eq(rooms[i - 1].end.x, rooms[i].position.x, 0.001)
	assert_almost_eq(rooms[0].size.y, WallsView.HEIGHT, 0.001)
	StrongholdBuildings.hurt(_state, line[0], 1e6)
	_view.sync(_state)
	assert_almost_eq(rooms[0].size.y, WallsView.HEIGHT * BuildingsView.FOLDED, 0.001)


func test_a_hurt_building_wears_a_bar() -> void:
	var site := _build(&"house")
	assert_eq(_view._bars.bar_count(), 0)
	StrongholdBuildings.hurt(_state, site, site.max_hp / 2.0)
	_view.sync(_state)
	assert_eq(_view._bars.bar_count(), 1)
	assert_almost_eq(_view._bars.drawn_share(0), 0.5, 0.01)


func test_an_upgrade_is_drawn_taller() -> void:
	_state.buttons = 1000
	_view.sync(_state)
	var before := _box(_state.castle)
	assert_almost_eq(before.end.y, BuildingsView.height_of(_state.castle), 0.001)
	StrongholdKit.do(_state, StrongholdCommand.upgrade(_state.castle.id))
	_view.sync(_state)
	assert_gt(_box(_state.castle).end.y, before.end.y)
	assert_almost_eq(_box(_state.castle).end.y, BuildingsView.height_of(_state.castle), 0.001)


func test_the_chosen_building_is_marked() -> void:
	var site := _build(&"house")
	_view.sync(_state, site)
	assert_eq(_view._nodes[site.id].get_child_count(), 1 + site.cells.size())
	var mat: MeshInstance3D = _view._nodes[site.id].get_child(1)
	assert_eq((mat.material_override as StandardMaterial3D).albedo_color, GreyboxPalette.CHOSEN)
	_view.sync(_state)
	assert_eq(_view._nodes[site.id].get_child_count(), 1)


func test_a_fallen_building_lies_flat_even_while_it_is_chosen() -> void:
	var site := _build(&"house")
	StrongholdBuildings.hurt(_state, site, 1e6)
	for chosen: StrongholdBuilding in [null, site]:
		_view.sync(_state, chosen)
		assert_almost_eq(_built(site).scale.y, BuildingsView.FOLDED, 0.001)


func test_every_building_is_drawn_and_a_spire_wakes_while_it_shoots() -> void:
	var cell := Vector2i(28, 24)
	for type in StrongholdHud.buildings():
		var site := StrongholdKit.put(_state, type, cell)
		assert_not_null(site, type)
		_view.sync(_state)
		assert_gt(BuildingsView.height_of(site), 0.0)
		if type == &"wall":
			assert_eq(_view._walls._rooms.size(), 1)
		else:
			assert_gt(_box(site).size.y + float(_built(site).has_node("Tower")), 0.1, type)
		if type == &"prismSpire":
			var tower: TowerView = _built(site).get_node("Tower")
			site.cooldown = 1.0
			_view.sync(_state)
			assert_true(tower.locked)
			site.cooldown = 0.0
			_view.sync(_state)
			assert_false(tower.locked)
		StrongholdBuildings.remove(_state, site.id)


func test_a_tower_that_shoots_in_the_tick_it_goes_up_in_is_no_error() -> void:
	var site := StrongholdKit.put(_state, &"spoolGuard")
	_view.fire(site.id, Vector3.ZERO)
	assert_engine_error_count(0)
	_view.sync(_state)
	assert_true(_view._nodes.has(site.id))
