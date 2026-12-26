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


func test_a_built_tower_uses_todays_model_and_shoots_from_above_the_ground() -> void:
	var site := StrongholdKit.site_for(_state, &"spoolGuard")
	StrongholdKit.do(_state, StrongholdCommand.build(site.id, &"spoolGuard"))
	_view.sync(_state)
	assert_not_null(_view.find_child("Tower", true, false) as TowerView)
	assert_gt(_view.muzzle(site).y, 0.3)
	assert_gt(_view.muzzle(_state.castle).y, 1.0)


func test_a_fallen_building_lies_flat() -> void:
	var site := StrongholdKit.site_for(_state, &"house")
	StrongholdKit.do(_state, StrongholdCommand.build(site.id, &"house"))
	_view.sync(_state)
	StrongholdBuildings.hurt(_state, site, 1e6)
	_view.sync(_state)
	var last := _view.get_child(_view.get_child_count() - 1) as Node3D
	assert_almost_eq(last.scale.y, BuildingsView.FOLDED, 0.001)
