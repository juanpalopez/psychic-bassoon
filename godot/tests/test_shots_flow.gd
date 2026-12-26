## In the main scene a tower's shot shows up as a dart or a pellet in flight, and a beam
## lasts as long as its lock.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")


func _main() -> Node:
	var main := MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await get_tree().process_frame
	main.set_process(false)
	# the overview: every foe is in view, so it is drawn (#707)
	main._rig.set_zoom(0.0)
	return main


func test_a_tower_firing_draws_a_shot_at_the_foe() -> void:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("spoolGuard", 1, false, game)
	var foe := TowerFireKit.foe(game, scene.near, "cardboardGolem")
	main._process(0.05)
	var shots := main.get_node("Shots") as ShotsView
	assert_gt(shots.visible_shots(), 0)
	var foes := main.get_node("Foes") as FoesView
	assert_eq(shots.drawn_to(0), foes.hit_undrawn(foe.type, foe.x, foe.y))


func test_a_shot_and_a_beam_end_where_the_foe_is_drawn() -> void:
	for type in ["spoolGuard", "prismSpire"]:
		var main := await _main()
		var game: GameState = main.game()
		var scene := TowerFireKit.scene(type, 1, false, game)
		var foe := TowerFireKit.foe(game, scene.near, "cardboardGolem")
		var foes := main.get_node("Foes") as FoesView
		# a frame with no tick, so the foe is drawn before it is shot
		main._process(0.0)
		var hit := foes.hit_at(foe.id)
		assert_ne(hit, Vector3.INF, type)
		main._process(0.05)
		var shots := main.get_node("Shots") as ShotsView
		if type == "prismSpire":
			assert_eq(shots.beam_to(0), foes.hit_at(foe.id), type)
		else:
			assert_eq(shots.drawn_to(0), hit, type)


## The golem is drawn beside the sim's point, in its place in the crowd.
func _drawn_golem(type: String) -> Array:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene(type, 1, false, game)
	var foe := TowerFireKit.foe(game, scene.near, "cardboardGolem")
	main._process(0.0)
	return [main, scene, foe]


func test_a_blast_stays_over_the_sims_point() -> void:
	var made := await _drawn_golem("thimbleMortar")
	var main: Node = made[0]
	var foe: Foe = made[2]
	var hit := (main.get_node("Foes") as FoesView).hit_at(foe.id)
	var sim := ShotsView.body_point(foe.x, foe.y)
	assert_ne(Vector2(hit.x, hit.z), Vector2(sim.x, sim.z), "the golem is drawn off the point")
	main._process(0.05)
	var to := (main.get_node("Shots") as ShotsView).drawn_to(0)
	assert_eq(to, Vector3(sim.x, hit.y, sim.z))


func test_a_tower_turns_to_where_its_foe_is_drawn() -> void:
	var made := await _drawn_golem("spoolGuard")
	var main: Node = made[0]
	var scene: TowerFireKit.Scene = made[1]
	var foe: Foe = made[2]
	var hit := (main.get_node("Foes") as FoesView).hit_at(foe.id)
	main._process(0.05)
	var view: TowerView = main._towers.view_of(scene.tower.id)
	var local := view.to_local(hit)
	var off := view.to_local(ShotsView.body_point(foe.x, foe.y))
	assert_ne(atan2(local.x, local.z), atan2(off.x, off.z), "the two aims differ")
	var aim := StopMotion.part(view, "_Aim")
	assert_almost_eq(aim.rotation.y, atan2(local.x, local.z), 1e-5)


func _fired_at(foe: Foe) -> GameEvent:
	var event := GameEvent.of(GameEvent.Kind.TOWER_FIRED)
	event.foe_id = foe.id
	event.x = foe.x
	event.y = foe.y
	return event


## A foe spawned and shot in the same tick has never been drawn, even when the shot kills it.
func test_a_foe_never_drawn_is_hit_half_way_up_at_its_own_height() -> void:
	var main := await _main()
	var game: GameState = main.game()
	var foes := main.get_node("Foes") as FoesView
	for type: String in ["razorMoth", "cardboardGolem"]:
		var foe := FoeSpawner.spawn(game, type, 1, 0)
		var tall: float = foes.mesh_of(type).get_aabb().size.y
		var fly := float(FoesView.MODELS[type].get("fly", 0.0))
		var height := float(FoesView.MODELS[type].height) * UnitSize.DRAWN
		assert_gt(tall, 0.0)
		var sim := ShotsView.body_point(foe.x, foe.y)
		var want := Vector3(sim.x, FoesView.GROUND + fly + height / 2.0, sim.z)
		assert_eq(main._hit_point(_fired_at(foe)), want, type)
		var killed := GameEvent.of(GameEvent.Kind.FOE_KILLED)
		killed.foe_id = foe.id
		killed.foe_type = type
		game.foes.erase(foe)
		game.events.append(killed)
		assert_eq(main._hit_point(_fired_at(foe)), want, type + ", killed by the shot")


func test_a_shot_fades_out_over_the_next_frames() -> void:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("spoolGuard", 1, false, game)
	var foe := TowerFireKit.foe(game, scene.near, "cardboardGolem")
	main._process(0.05)
	foe.hp = foe.max_hp
	game.towers[0].cooldown = 100.0
	for i in 12:
		main._process(0.05)
	assert_eq((main.get_node("Shots") as ShotsView).visible_shots(), 0)


func test_a_beam_is_drawn_while_the_tower_is_locked() -> void:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("prismSpire", 1, false, game)
	TowerFireKit.foe(game, scene.near, "cardboardGolem")
	main._process(0.05)
	assert_eq((main.get_node("Shots") as ShotsView).visible_beams(), 1)


func test_nothing_is_drawn_while_paused_even_as_frames_pass() -> void:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("spoolGuard", 1, false, game)
	TowerFireKit.foe(game, scene.near, "cardboardGolem")
	main._process(0.05)
	var shots := main.get_node("Shots") as ShotsView
	var shown := shots.visible_shots()
	assert_gt(shown, 0)
	(main.get_node("Hud/SpeedBar") as SpeedBar).buttons()[0].pressed.emit()
	for i in 12:
		main._process(0.05)
	assert_eq(shots.visible_shots(), shown, "the frame is frozen")


func _first_shot_kind(type: String) -> ShotsView.Kind:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene(type, 1, false, game)
	TowerFireKit.foe(game, scene.near, "cardboardGolem")
	main._process(0.05)
	var shots := main.get_node("Shots") as ShotsView
	assert_gt(shots.visible_shots(), 0, type)
	return shots.shot_kind(0)


func test_the_mortar_lobs_a_pellet() -> void:
	assert_eq(await _first_shot_kind("thimbleMortar"), ShotsView.Kind.PELLET)


func test_the_spool_guard_throws_a_dart() -> void:
	assert_eq(await _first_shot_kind("spoolGuard"), ShotsView.Kind.DART)


func test_at_3x_a_shot_ages_in_game_time() -> void:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("spoolGuard", 1, false, game)
	var foe := TowerFireKit.foe(game, scene.near, "cardboardGolem")
	main._process(0.05)
	foe.hp = foe.max_hp
	game.towers[0].cooldown = 100.0
	(main.get_node("Hud/SpeedBar") as SpeedBar).speed_chosen.emit(3)
	# a dart lives at most 7 frames of game time: 0.2 s of real time at 3x
	for i in 4:
		main._process(0.05)
	assert_eq((main.get_node("Shots") as ShotsView).visible_shots(), 0)


## When the first drawn shot lands, in game seconds after it was fired.
func _first_landing(main: Node) -> float:
	var shots := main.get_node("Shots") as ShotsView
	return ShotsView.landing_of(shots.shot_kind(0), shots.drawn_from(0), shots.drawn_to(0))


func _press() -> InputEventMouseButton:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	return press


func test_a_foes_bar_shows_its_hit_on_the_frame_the_dart_lands() -> void:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("spoolGuard", 1, false, game)
	var foe := TowerFireKit.foe(game, scene.near, "cardboardGolem")
	var foes := main.get_node("Foes") as FoesView
	main._process(0.05)
	game.towers[0].cooldown = 100.0
	assert_lt(foe.hp, foe.max_hp, "the sim has hit it")
	assert_eq(foes.bar_count(), 0, "the dart is still flying, so no bar yet")
	var lands := _first_landing(main)
	main._process(lands - 0.05 - 0.01)
	assert_eq(foes.bar_count(), 0, "just before it lands")
	main._process(0.02)
	assert_eq(foes.bar_count(), 1, "the frame it lands")


func test_at_3x_the_hit_still_shows_as_the_dart_lands() -> void:
	var main := await _main()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("spoolGuard", 1, false, game)
	var foe := TowerFireKit.foe(game, scene.near, "cardboardGolem")
	var foes := main.get_node("Foes") as FoesView
	(main.get_node("Hud/SpeedBar") as SpeedBar).speed_chosen.emit(3)
	# one tick's worth of real time runs three ticks at 3x
	main._process(0.04)
	game.towers[0].cooldown = 100.0
	assert_lt(foe.hp, foe.max_hp)
	var lands := _first_landing(main)
	# the hold ages in game time: 3 seconds of it each second at 3x
	main._process((lands - 0.12) / 3.0 - 0.005)
	assert_eq(foes.bar_count(), 0, "just before it lands")
	main._process(0.01)
	assert_eq(foes.bar_count(), 1, "the frame it lands")


func test_a_killed_foe_stands_and_snaps_as_the_dart_lands() -> void:
	var main := await _main()
	main._input(_press())
	var audio: AudioPlayer = main._audio
	# the public sounds only: a build with the private ones may add a grunt
	audio.private_sounds.exists = func(_path: String) -> bool: return false
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("spoolGuard", 1, false, game)
	var foe := TowerFireKit.foe(game, scene.near)
	foe.hp = 1.0
	var foes := main.get_node("Foes") as FoesView
	# a frame with no tick, so the foe has been drawn once before it is shot
	main._process(0.0)
	main._process(0.05)
	assert_true(game.foes.is_empty(), "the sim has killed it")
	assert_eq(foes.visible_count(foe.type), 1, "it still stands")
	var played := audio.sfx_played()
	var lands := _first_landing(main)
	main._process(lands - 0.05 - 0.01)
	assert_eq(foes.visible_count(foe.type), 1, "just before it lands")
	assert_eq(audio.sfx_played(), played, "no snap yet")
	main._process(0.02)
	assert_eq(foes.visible_count(foe.type), 0, "it fell as the dart landed")
	assert_eq(audio.sfx_played(), played + 1, "with its snap")
