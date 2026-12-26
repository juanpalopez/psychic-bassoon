## Facing as the game wires it: main hands each view where the others are drawn.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")
const TYPE := "corrugatedOrc"
## Foe ids that walk in an outer lane are its multiples.
const LANES := 7


func _main() -> Node:
	var port := SubViewport.new()
	port.size = Vector2i(1278, 720)
	add_child_autofree(port)
	var main := MAIN_SCENE.instantiate()
	port.add_child(main)
	await get_tree().process_frame
	main.set_process(false)
	main._speed.paused = false
	# the overview: every foe is in view, so it is drawn (#707)
	main._rig.set_zoom(0.0)
	return main


## `count` frames of one tick each.
func _run(main: Node, count: int) -> void:
	for i in count:
		main._process(Game.TICK_SECONDS)


## A sturdy orc in an outer lane, `distance` along the road.
func _orc(game: GameState, distance: float) -> Foe:
	game.next_id = (game.next_id / LANES + 1) * LANES
	var foe := FoeSpawner.spawn(game, TYPE, 1, 0)
	foe.distance = distance
	var at := game.routes[0].position_at(distance)
	foe.x = at.x
	foe.y = at.y
	foe.hp = 1e6
	foe.max_hp = 1e6
	return foe


func _stand(hero: Hero, at: Vector2) -> void:
	hero.x = at.x
	hero.y = at.y
	hero.cell = Vector2i(int(at.x), int(at.y))


func _on_road(game: GameState, distance: float) -> Vector2:
	var at := game.routes[0].position_at(distance)
	return Vector2(at.x, at.y)


func _far(game: GameState) -> void:
	_stand(game.hero, Vector2(1.5, 1.5))


func _yaw(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func _assert_yaw(got: float, want: float, why: String) -> void:
	assert_almost_eq(angle_difference(got, want), 0.0, 0.05, why)


## The sim point of the foe in the world.
func _sim(foe: Foe) -> Vector3:
	return BoardSpace.point_to_world(foe.x, foe.y)


func test_a_guard_and_its_foe_face_each_other() -> void:
	var main: Node = await _main()
	var game: GameState = main.game()
	_far(game)
	game.buttons = 5000
	var socket: Vector2i = game.map.sockets[0]
	GameTestKit.run(game, [Command.build("guardTent", socket.x, socket.y)])
	for guard in game.guards:
		guard.hp = 1e6
		guard.max_hp = 1e6
		guard.damage = 0.001
	var foe := _orc(game, maxf(game.guards[0].post - 1.0, 0.0))
	_run(main, 90)
	assert_ne(foe.engaged_guard_id, -1, "held")
	var view := main.get_node("Guards") as GuardsView
	var drawn: Vector3 = main._foes.drawn_position(TYPE, 0)
	var guard_at := view.position_of(foe.engaged_guard_id)
	var model := view._nodes[foe.engaged_guard_id].get_child(0) as Node3D
	var want := _yaw(guard_at, drawn)
	assert_gt(absf(angle_difference(want, _yaw(guard_at, _sim(foe)))), 0.1, "the lane tells")
	_assert_yaw(model.rotation.y, want, "the guard, to the foe as drawn")
	_assert_yaw(main._foes.drawn_yaw(TYPE, 0), _yaw(drawn, guard_at), "the foe, to the guard")


func test_the_knight_and_its_foe_face_each_other() -> void:
	var main: Node = await _main()
	var game: GameState = main.game()
	_far(game)
	var foe := _orc(game, 20.0)
	_run(main, 2)
	_stand(game.hero, _on_road(game, 21.0))
	game.hero.hp = 1e6
	game.hero.max_hp = 1e6
	game.hero.damage = 0.001
	_run(main, 60)
	assert_eq(foe.engaged_guard_id, game.hero.id, "held")
	var drawn: Vector3 = main._foes.drawn_position(TYPE, 0)
	var hero_at := BoardSpace.point_to_world(game.hero.x, game.hero.y)
	var facing: float = main._hero_view._knight.facing
	var to := drawn - hero_at
	var want := KnightModel.turn_to(Vector2(to.x, to.z))
	var lane := _sim(foe) - hero_at
	var sim_want := KnightModel.turn_to(Vector2(lane.x, lane.z))
	assert_gt(absf(angle_difference(want, sim_want)), 0.1, "the lane tells")
	_assert_yaw(facing, want, "the Knight, to the foe as drawn")
	# the foe looks to where the Knight is drawn: put it well to one side before each frame
	var line: Vector3 = hero_at - drawn
	var aside := Vector3(-line.z, 0.0, line.x).normalized() * 1.5
	for i in 40:
		main._hero_view._knight.position = aside
		_run(main, 1)
	drawn = main._foes.drawn_position(TYPE, 0)
	var seen := hero_at + aside
	assert_gt(absf(angle_difference(_yaw(drawn, seen), _yaw(drawn, hero_at))), 0.1, "it tells")
	_assert_yaw(main._foes.drawn_yaw(TYPE, 0), _yaw(drawn, seen), "the foe, to the Knight")


func test_a_foe_felled_in_one_blow_is_struck_where_it_was_drawn() -> void:
	var main: Node = await _main()
	var game: GameState = main.game()
	_far(game)
	var foe := _orc(game, 20.0)
	foe.hp = 1.0
	_run(main, 2)
	var drawn: Vector3 = main._foes.drawn_position(TYPE, 0)
	var sim := _sim(foe)
	_stand(game.hero, _on_road(game, 21.0))
	game.hero.damage = 1e6
	_run(main, 8)
	assert_false(foe.alive, "felled")
	var hero_at := BoardSpace.point_to_world(game.hero.x, game.hero.y)
	var to := drawn - hero_at
	var want := KnightModel.turn_to(Vector2(to.x, to.z))
	var lane := sim - hero_at
	var sim_want := KnightModel.turn_to(Vector2(lane.x, lane.z))
	assert_gt(absf(angle_difference(want, sim_want)), 0.1, "the lane tells")
	_assert_yaw(main._hero_view._knight.facing, want, "where it stood on the screen")
