extends GutTest

var _state: StrongholdState
var _view: BuildingsView


func before_each() -> void:
	_state = Stronghold.create(1)
	BoardSpace.use_map(_state.map.cols, _state.map.rows)
	_view = add_child_autofree(BuildingsView.new())


func after_each() -> void:
	BoardSpace.reset()


func test_the_castle_and_every_site_are_drawn_once() -> void:
	_view.sync(_state)
	var nodes := _view.get_children()
	assert_eq(nodes.size(), _state.sites.size() + 1)
	_view.sync(_state)
	assert_eq(_view.get_children(), nodes)


func _build(type: StringName, area: int = 0) -> StrongholdBuilding:
	_state.buttons = 1000
	var site := StrongholdKit.site_for(_state, type, area)
	StrongholdKit.do(_state, StrongholdCommand.build(site.id, type))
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


func test_a_wall_has_no_gaps_whichever_way_it_runs() -> void:
	_state.buttons = 10000
	for site in _state.sites:
		if site.types.has(&"wall"):
			StrongholdKit.do(_state, StrongholdCommand.build(site.id, &"wall"))
	_view.sync(_state)
	var ways := {}
	for site in _state.sites:
		if site.type != &"wall":
			continue
		var size := _box(site).size
		assert_almost_eq(maxf(size.x, size.z), float(site.cells.size()), 0.001)
		assert_almost_eq(minf(size.x, size.z), BuildingsView.WALL_THICK, 0.001)
		ways[size.x > size.z] = true
	assert_eq(ways.size(), 2)


func test_an_upgrade_is_drawn_taller() -> void:
	_state.buttons = 1000
	_view.sync(_state)
	var before := _box(_state.castle)
	assert_almost_eq(before.end.y, BuildingsView.height_of(_state.castle), 0.001)
	StrongholdKit.do(_state, StrongholdCommand.build(_state.castle.id))
	_view.sync(_state)
	assert_gt(_box(_state.castle).end.y, before.end.y)
	assert_almost_eq(_box(_state.castle).end.y, BuildingsView.height_of(_state.castle), 0.001)


func test_the_chosen_site_is_marked() -> void:
	var site := _state.sites[0]
	for chosen: int in [site.id, -1]:
		_view.sync(_state, chosen)
		var mat: MeshInstance3D = _view._nodes[site.id].get_child(1)
		var colour := GreyboxPalette.CHOSEN if chosen >= 0 else GreyboxPalette.SITE
		assert_eq((mat.material_override as StandardMaterial3D).albedo_color, colour)


func test_a_fallen_building_lies_flat_even_while_it_is_chosen() -> void:
	var site := _build(&"house")
	StrongholdBuildings.hurt(_state, site, 1e6)
	for chosen: int in [-1, site.id]:
		_view.sync(_state, chosen)
		assert_almost_eq(_built(site).scale.y, BuildingsView.FOLDED, 0.001)
