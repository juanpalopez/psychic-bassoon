extends GutTest

var _state: StrongholdState
var _view: StrongholdUnitsView


func before_each() -> void:
	_state = StrongholdKit.quiet_night()
	BoardSpace.use_map(_state.map.cols, _state.map.rows)
	_view = add_child_autofree(StrongholdUnitsView.new())


func after_each() -> void:
	BoardSpace.reset()


func test_the_knight_stands_where_the_game_has_them_from_the_first_frame() -> void:
	_view.update(_state, 0.0, 0.0)
	var at := BoardSpace.point_to_world(_state.knight.x, _state.knight.y)
	assert_almost_eq(_view.hero.position, at, Vector3.ONE * 0.05)


func test_every_foe_is_drawn_until_it_falls() -> void:
	var goblin := StrongholdKit.foe_at(_state, &"scrapGoblin", 40.5, 27.5)
	StrongholdKit.foe_at(_state, &"corrugatedOrc", 28.5, 27.5)
	_state.castle.cooldown = 99.0
	Stronghold.tick(_state)
	_view.update(_state, 1.0, Stronghold.TICK_SECONDS)
	assert_true(_view.foes.hit_at(goblin.id).is_finite())
	var ids: Array = _view._puppet.foes.map(func(foe: Foe) -> int: return foe.id)
	assert_eq(ids, _state.foes.map(func(foe: StrongholdFoe) -> int: return foe.id))
	goblin.hp = 0.0
	Stronghold.tick(_state)
	_view.update(_state, 1.0, Stronghold.TICK_SECONDS)
	assert_eq(_view._puppet.foes.size(), 1)


func test_a_foe_that_strikes_the_knight_faces_them_and_one_at_a_wall_does_not() -> void:
	var foe := StrongholdKit.foe_at(_state, &"scrapGoblin", 40.5, 27.5)
	foe.striking = true
	foe.strikes_at = Vector2(_state.knight.x, _state.knight.y)
	_view.update(_state, 0.0, 0.0)
	assert_eq(_view._puppet.foes[0].engaged_guard_id, StrongholdUnitsView.HERO_ID)
	foe.strikes_at = Vector2(1.0, 1.0)
	_state.tick_count += 1
	_view.update(_state, 0.0, 0.0)
	assert_eq(_view._puppet.foes[0].engaged_guard_id, StrongholdUnitsView.AT_A_BUILDING)
