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


func test_the_knight_is_drawn_between_two_ticks_and_jumps_home() -> void:
	StrongholdKit.do(_state, StrongholdCommand.steer(Vector2.LEFT))
	_view.update(_state, 1.0, 0.0)
	var before := _state.knight.x
	Stronghold.tick(_state)
	_view.update(_state, 0.5, 0.0)
	var middle := BoardSpace.point_to_world((before + _state.knight.x) / 2.0, _state.knight.y)
	assert_almost_eq(_view.knight_at(), middle, Vector3.ONE * 0.001)
	_state.knight.x += 10.0
	_state.tick_count += 1
	_view.update(_state, 0.0, 0.0)
	var home := BoardSpace.point_to_world(_state.knight.x, _state.knight.y)
	assert_almost_eq(_view.knight_at(), home, Vector3.ONE * 0.001)


func test_the_knight_wears_a_health_bar_while_alive() -> void:
	_state.knight.hp = _state.knight.max_hp / 4.0
	_view.update(_state, 0.0, 0.0)
	assert_eq(_view._bars.bar_count(), 1)
	assert_almost_eq(_view._bars.drawn_share(0), 0.25, 0.01)
	StrongholdKnight.hurt(_state, 1e6)
	_state.tick_count += 1
	_view.update(_state, 0.0, 0.0)
	assert_eq(_view._bars.bar_count(), 0)


func test_a_foe_takes_one_round_of_its_walk_for_its_gait() -> void:
	for type: StringName in StrongholdUnitsView.GAIT:
		var foe := StrongholdKit.foe_at(_state, type, 40.5, 27.5)
		foe.walked = StrongholdUnitsView.GAIT[type]
		_state.tick_count += 1
		_view.update(_state, 0.0, 0.0)
		var stride: float = FoesView.MODELS[String(type)].stride
		assert_almost_eq(_view._puppet.foes.back().distance / stride, 1.0, 0.001)


func test_a_shoved_foe_turns_little_by_little() -> void:
	var foe := StrongholdKit.foe_at(_state, &"scrapGoblin", 40.5, 27.5)
	_view.update(_state, 1.0, 0.0)
	for step: Vector2 in [Vector2(0.1, 0.0), Vector2(0.0, 0.1)]:
		foe.x += step.x
		foe.y += step.y
		_state.tick_count += 1
		_view.update(_state, 1.0, 1.0 / 60.0)
	assert_between(float(_view.foes._yaws[foe.id]), 0.1, PI / 2.0 - 0.1)


func test_two_ticks_in_a_frame_still_draw_one_tick_of_the_way() -> void:
	StrongholdKit.do(_state, StrongholdCommand.steer(Vector2.LEFT))
	_view.update(_state, 0.0, 0.0)
	Stronghold.tick(_state)
	_view.take(_state)
	var before := BoardSpace.point_to_world(_state.knight.x, _state.knight.y)
	Stronghold.tick(_state)
	_view.take(_state)
	_view.update(_state, 0.0, 0.0)
	assert_almost_eq(_view.knight_at(), before, Vector3.ONE * 0.001)


func test_a_tap_means_whom_it_passes_closer() -> void:
	var foe := StrongholdKit.foe_at(_state, &"corrugatedOrc", _state.knight.x, _state.knight.y)
	foe.y -= 0.9
	_view.update(_state, 0.0, 0.0)
	var normal := Vector3(0.0, -1.0, -1.0).normalized()
	var at_foe := _view.foes.hit_at(foe.id) - normal * 20.0
	assert_eq(_view.foe_under(at_foe, normal), foe.id)
	assert_false(_view.knight_under(at_foe, normal, foe.id))
	var at_knight := _view.hero.position + Vector3.UP * 0.8 - normal * 20.0
	assert_true(_view.knight_under(at_knight, normal, foe.id))


func test_a_blow_that_fells_a_goblin_is_shown_also_on_the_run() -> void:
	var goblin := StrongholdKit.foe_at(
		_state, &"scrapGoblin", _state.knight.x + 1.2, _state.knight.y
	)
	_state.castle.cooldown = 99.0
	_state.knight.cooldown = 0.01
	_view.update(_state, 1.0, 0.0)
	StrongholdKit.do(_state, StrongholdCommand.steer(Vector2.RIGHT))
	assert_lte(goblin.hp, 0.0)
	var tick := Stronghold.TICK_SECONDS
	_view.update(_state, 1.0, tick)
	assert_eq(_view.hero._knight.clip, "attack")
	for i in 5:
		Stronghold.tick(_state)
		_view.update(_state, 1.0, tick)
	assert_eq(_view.hero._knight.clip, "attack")
	for i in StrongholdUnitsView.SWING_TICKS:
		Stronghold.tick(_state)
		_view.update(_state, 1.0, tick)
	assert_eq(_view.hero._knight.clip, "run")


func test_the_knight_draws_back_for_the_next_goblin_in_reach() -> void:
	var knight := _state.knight
	StrongholdKit.foe_at(_state, &"scrapGoblin", knight.x + 1.2, knight.y).hp = 1e6
	_state.castle.cooldown = 99.0
	knight.cooldown = 0.5
	Stronghold.tick(_state)
	_view.update(_state, 1.0, Stronghold.TICK_SECONDS)
	assert_eq(knight.foe_id, -1)
	assert_eq(_view.hero._knight.clip, "attack")
