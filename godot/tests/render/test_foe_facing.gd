## A held foe turns to the guard or hero holding it, and they turn to it, where each is drawn.
extends GutTest

const FOES := preload("res://content/foes.gd")
const TYPE := "corrugatedOrc"


func _game() -> GameState:
	var game := GuardKit.game_with_tent()
	Heroes.place(game, "knightOfCardboard")
	return game


## An orc standing on the road before the tent's post, not yet held, and drawn.
func _orc(game: GameState, view: FoesView) -> Foe:
	var foe := GuardKit.foe_before_post(game, TYPE, 1.0)
	_frame(game, view)
	return foe


## One tick and one drawn frame; the sim's own tick is not run, so nothing moves by itself.
func _frame(game: GameState, view: FoesView, count: int = 1) -> void:
	for i in count:
		game.tick_count += 1
		view.update(game, 1.0)


func _view() -> FoesView:
	return add_child_autofree(FoesView.new())


func _walk_yaw(view: FoesView) -> float:
	return view.drawn_yaw(TYPE, 0)


## The yaw that looks from the foe as drawn to a world point.
func _towards(view: FoesView, foe: Foe, to: Vector3) -> float:
	var at := view.drawn_at(foe.id)
	return atan2(to.x - at.x, to.z - at.z)


func _assert_yaw(got: float, want: float, why: String) -> void:
	assert_almost_eq(angle_difference(got, want), 0.0, 0.02, why)


func _hold_by_guard(game: GameState, foe: Foe) -> Vector3:
	var guard: Guard = game.guards[0]
	Melee.hold(guard, foe)
	var at := game.routes[guard.route].position_at(guard.post)
	return BoardSpace.point_to_world(at.x, at.y)


func test_a_held_foe_turns_to_its_guard() -> void:
	var game := _game()
	var view := _view()
	var foe := _orc(game, view)
	var road := _walk_yaw(view)
	var guard_at := _hold_by_guard(game, foe)
	var want := _towards(view, foe, guard_at)
	assert_gt(absf(angle_difference(road, want)), 0.1, "the guard is off the way it walks")
	_frame(game, view)
	assert_gt(absf(angle_difference(_walk_yaw(view), want)), 0.01, "it eases, not snaps")
	_frame(game, view, 30)
	_assert_yaw(_walk_yaw(view), want, "facing the guard")


func test_a_held_foe_turns_to_the_hero_where_it_is_drawn() -> void:
	var game := _game()
	var view := _view()
	var foe := _orc(game, view)
	game.hero.x = foe.x + 1.0
	game.hero.y = foe.y + 1.0
	Melee.hold(game.hero, foe)
	view.hero_offset = Vector2(0.0, -2.0)
	var drawn := BoardSpace.point_to_world(game.hero.x, game.hero.y) + Vector3(0.0, 0.0, -2.0)
	_frame(game, view, 30)
	_assert_yaw(_walk_yaw(view), _towards(view, foe, drawn), "facing the knight")


func test_the_turn_takes_the_short_way_round() -> void:
	var from := Vector2.ZERO
	var to := Vector2(-0.1, -1.0)  # just past -PI
	var yaw := FoeFacing.next_yaw(PI - 0.1, 0.0, true, from, to, 0.5)
	assert_lt(absf(angle_difference(yaw, PI)), 0.1, "through the back, not through the front")


func test_a_released_foe_turns_back_to_the_road() -> void:
	var game := _game()
	var view := _view()
	var foe := _orc(game, view)
	var road := _walk_yaw(view)
	_hold_by_guard(game, foe)
	_frame(game, view, 30)
	Melee.release(foe, game.guards[0])
	_frame(game, view)
	assert_gt(absf(angle_difference(_walk_yaw(view), road)), 0.01, "it eases back")
	_frame(game, view, 30)
	_assert_yaw(_walk_yaw(view), road, "down the road again")


func test_a_foe_whose_holder_is_gone_keeps_its_heading() -> void:
	var game := _game()
	var view := _view()
	var foe := _orc(game, view)
	_hold_by_guard(game, foe)
	_frame(game, view, 3)
	var yaw := _walk_yaw(view)
	foe.engaged_guard_id = 999
	_frame(game, view, 10)
	assert_almost_eq(_walk_yaw(view), yaw, 1e-6)


func test_turning_does_not_move_the_foe() -> void:
	var game := _game()
	var view := _view()
	var foe := _orc(game, view)
	var at := view.drawn_at(foe.id)
	_hold_by_guard(game, foe)
	_frame(game, view, 30)
	assert_almost_eq(view.drawn_at(foe.id), at, Vector3.ONE * 1e-6)


func test_a_dying_foe_keeps_the_yaw_it_had() -> void:
	var game := Game.create(42, 16, 11)
	Heroes.place(game, "knightOfCardboard")
	var view := _view()
	var foe := FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	foe.distance = 2.0
	_frame(game, view)
	game.hero.x = foe.x
	game.hero.y = foe.y + 2.0
	Melee.hold(game.hero, foe)
	_frame(game, view, 30)
	var yaw := view.drawn_yaw("scrapGoblin", 0)
	game.foes.clear()
	_frame(game, view, 3)
	assert_eq(view.dying_count(), 1)
	assert_almost_eq(view._dying[0].yaw, yaw, 1e-6)


func test_a_guard_turns_to_its_foe_where_it_is_drawn_and_back() -> void:
	var game := _game()
	var guards: GuardsView = add_child_autofree(GuardsView.new())
	var guard: Guard = game.guards[0]
	guards.update(game)
	var model := guards.get_child(0).get_node("Model") as Node3D
	var road := model.rotation.y
	var spot := guards.position_of(guard.id) + Vector3(1.0, 0.0, 0.2)
	var foe_at := func(_id: int) -> Vector3: return spot
	guard.foe_id = 5
	for i in 30:
		game.tick_count += 1
		guards.update(game, Vector3.INF, foe_at)
	_assert_yaw(model.rotation.y, atan2(1.0, 0.2), "facing the foe")
	guard.foe_id = -1
	for i in 30:
		game.tick_count += 1
		guards.update(game, Vector3.INF, foe_at)
	_assert_yaw(model.rotation.y, road, "up the road again")


func test_the_knight_faces_the_foe_where_it_is_drawn() -> void:
	var knight: KnightModel = add_child_autofree(KnightModel.new())
	var hero := Hero.new()
	hero.interval = 1.0
	var foe := Foe.new()
	foe.x = 1.0
	knight.show_hero(hero, null, 0.0)
	knight.show_hero(hero, foe, 1.0, Vector2(0.0, 1.0))
	var looks := Basis(Vector3.UP, knight.facing) * Vector3.RIGHT
	assert_almost_eq(looks.z, 1.0, 1e-4, "where it is drawn, not where the sim has it")
