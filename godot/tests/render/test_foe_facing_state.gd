## What the facing keeps from frame to frame: game time, the chaser and the drawn spots.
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


func _hold_by_guard(game: GameState, foe: Foe) -> Vector3:
	var guard: Guard = game.guards[0]
	Melee.hold(guard, foe)
	var at := game.routes[guard.route].position_at(guard.post)
	return BoardSpace.point_to_world(at.x, at.y)


func test_a_guard_turns_by_game_time() -> void:
	var game := _game()
	var guard: Guard = game.guards[0]
	var once: GuardsView = add_child_autofree(GuardsView.new())
	var each: GuardsView = add_child_autofree(GuardsView.new())
	once.update(game)
	each.update(game)
	var spot := once.position_of(guard.id) + Vector3(1.0, 0.0, 0.2)
	var foe_at := func(_id: int) -> Vector3: return spot
	guard.foe_id = 5
	for i in 3:
		game.tick_count += 1
		each.update(game, Vector3.INF, foe_at)
	once.update(game, Vector3.INF, foe_at)
	var model := once.get_child(0).get_node("Model") as Node3D
	var other := each.get_child(0).get_node("Model") as Node3D
	assert_almost_eq(model.rotation.y, other.rotation.y, 1e-5, "3 ticks in one frame")


func test_a_held_foe_is_no_chaser() -> void:
	var game := _game()
	var view := _view()
	var foe := _orc(game, view)
	game.hero.x = foe.x
	game.hero.y = foe.y + 2.0
	game.hero.chaser_id = foe.id
	assert_true(FoeFacing.chases_hero(game, foe), "free")
	var guard_at := _hold_by_guard(game, foe)
	assert_false(FoeFacing.chases_hero(game, foe), "held by a guard")
	var at := FoeFacing.holder_point(game, foe, Vector2.ZERO)
	assert_almost_eq(at.distance_to(Vector2(guard_at.x, guard_at.z)), 0.0, 1e-4)


func test_a_foe_not_drawn_this_frame_has_no_spot() -> void:
	var game := _game()
	var view := _view()
	var foe := _orc(game, view)
	assert_ne(view.drawn_at(foe.id), Vector3.INF)
	game.foes.clear()
	view.update(game, 1.0)  # no tick between
	assert_eq(view.drawn_at(foe.id), Vector3.INF)
	_frame(game, view)
	assert_false(view._spots.has(foe.id), "forgotten on the next tick")
