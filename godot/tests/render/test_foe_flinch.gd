## A hurt foe leans back once (#630), and a beam's steady damage does not make it flicker.
extends GutTest

var _flinch: FoeFlinch


func before_each() -> void:
	_flinch = FoeFlinch.new()


func test_a_blow_leans_it_back_and_it_stands_up_again() -> void:
	assert_eq(_flinch.lean(1, 20.0, 0), 0.0, "first seen, not hurt")
	assert_eq(_flinch.lean(1, 12.0, 1), 1.0)
	assert_eq(_flinch.lean(1, 12.0, 1), 1.0, "the same tick drawn again")
	assert_between(_flinch.lean(1, 12.0, 1 + FoeFlinch.HOLD_TICKS), 0.1, 0.9)
	assert_eq(_flinch.lean(1, 12.0, 1 + FoeFlinch.TICKS), 0.0)


func test_a_beam_flinches_it_once_not_every_tick() -> void:
	var starts := 0
	var was := 0.0
	for tick in 90:
		for draw in 3:
			var now := _flinch.lean(1, 500.0 - tick, tick)
			if now == 1.0 and was < 1.0:
				starts += 1
			was = now
	assert_eq(starts, 1)


func test_quick_blows_wait_out_the_gap() -> void:
	_flinch.lean(1, 100.0, 0)
	_flinch.lean(1, 90.0, 1)
	_flinch.lean(1, 90.0, FoeFlinch.TICKS + 1)
	assert_eq(_flinch.lean(1, 80.0, FoeFlinch.TICKS + 2), 0.0, "too soon")
	_flinch.lean(1, 80.0, FoeFlinch.GAP_TICKS)
	assert_eq(_flinch.lean(1, 70.0, FoeFlinch.GAP_TICKS + 1), 1.0)


func test_a_new_game_forgets() -> void:
	_flinch.lean(1, 20.0, 40)
	_flinch.reset()
	assert_eq(_flinch.lean(1, 5.0, 0), 0.0)


func test_a_hurt_goblin_leans_back_on_the_board() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := Game.create(42, 16, 11)
	var foe := FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	view.update(game, 0.0)
	var up := view.drawn_tilt("scrapGoblin", 0)
	foe.hp -= 5.0
	game.tick_count += 1
	view.update(game, 0.0)
	assert_almost_eq(up, 0.0, 1e-6)
	assert_almost_eq(view.drawn_tilt("scrapGoblin", 0), FoeFlinch.LEAN, 1e-6)


## The same through the sim: a tower's steady damage on a real foe, drawn twice a tick with
## the hold the game uses. The leans never come closer than the gap.
func _leans_under(type: String, ticks: int) -> Array[int]:
	var scene := TowerFireKit.scene(type)
	var foe := TowerFireKit.foe(scene.game, scene.near, "scrapGoblin")
	foe.hp = 100000.0
	foe.max_hp = 100000.0
	var view: FoesView = add_child_autofree(FoesView.new())
	var hold := HitHold.new()
	var started: Array[int] = []
	var was := 0.0
	for tick in ticks:
		Game.tick(scene.game)
		for draw in 2:
			view.update(scene.game, draw / 2.0, hold)
			var now := view.drawn_tilt("scrapGoblin", 0)
			if now > was + 1e-4 and is_equal_approx(now, FoeFlinch.LEAN):
				started.append(scene.game.tick_count)
			was = now
	assert_lt(foe.hp, foe.max_hp, "the tower did hit it")
	return started


func test_a_prism_beam_leans_a_goblin_once() -> void:
	assert_eq(_leans_under("prismSpire", 90).size(), 1)


func test_arrows_lean_it_no_faster_than_the_gap() -> void:
	var leans := _leans_under("spoolGuard", 90)
	assert_between(leans.size(), 2, 90 / FoeFlinch.GAP_TICKS)
	for i in range(1, leans.size()):
		assert_gte(leans[i] - leans[i - 1], FoeFlinch.GAP_TICKS)


## A goblin mid-flinch on the board: its view, game and foe.
func _flinching() -> Dictionary:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := Game.create(42, 16, 11)
	var foe := FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	foe.hp -= 1.0
	view.update(game, 0.0)
	foe.hp -= 5.0
	game.tick_count += 1
	view.update(game, 0.0)
	return {"view": view, "game": game, "foe": foe}


func test_the_health_bar_stays_over_the_foe_while_it_leans() -> void:
	var scene := _flinching()
	var view: FoesView = scene.view
	var bars: FoeBars = view.get_node("HealthBars")
	assert_almost_eq(view.drawn_tilt("scrapGoblin", 0), FoeFlinch.LEAN, 1e-5)
	var leaning := bars.drawn_position(0)
	var feet := view.drawn_position("scrapGoblin", 0)
	scene.game.tick_count += FoeFlinch.TICKS
	view.update(scene.game, 0.0)
	assert_almost_eq(view.drawn_tilt("scrapGoblin", 0), 0.0, 1e-5)
	assert_eq(bars.bar_count(), 1)
	assert_almost_eq(bars.drawn_position(0), leaning, Vector3.ONE * 1e-4)
	assert_almost_eq(Vector2(leaning.x, leaning.z), Vector2(feet.x, feet.z), Vector2.ONE * 1e-4)


func test_a_fallen_goblin_and_the_next_in_its_place_do_not_lean() -> void:
	var scene := _flinching()
	var view: FoesView = scene.view
	var game: GameState = scene.game
	game.foes.erase(scene.foe)
	game.tick_count += 1
	view.update(game, 0.0)
	assert_eq(view.dying_count(), 1)
	assert_almost_eq(view.drawn_tilt("scrapGoblin", 0), 0.0, 1e-5, "the fallen")
	FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	game.tick_count += 1
	view.update(game, 0.0)
	assert_almost_eq(view.drawn_tilt("scrapGoblin", 0), 0.0, 1e-5, "a new foe")


func test_a_lean_tips_the_top_away_from_the_way_it_faces() -> void:
	for yaw: float in [0.0, 1.0, PI, -2.0]:
		var upright := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * 2.5)
		var facing := Vector3(sin(yaw), 0.0, cos(yaw))
		var up := FoeFlinch.leaned(upright, 1.0).y.normalized()
		assert_almost_eq(up.dot(facing), -sin(FoeFlinch.LEAN), 1e-5)
		assert_almost_eq(up.dot(Vector3.UP), cos(FoeFlinch.LEAN), 1e-5)
		assert_almost_eq(
			FoeFlinch.tilt_of(FoeFlinch.leaned(upright, 0.5)), FoeFlinch.LEAN / 2, 1e-5
		)
		assert_true(FoeFlinch.leaned(upright, 0.0).is_equal_approx(upright), "no lean")


func test_only_the_foes_with_clips_lean() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := Game.create(42, 16, 11)
	var types := ["scrapGoblin", "corrugatedOrc", "inkShaman", "razorMoth", "cardboardGolem"]
	var foes: Array[Foe] = []
	for type: String in types:
		assert_true(view.uses_model(type), type)
		foes.append(FoeSpawner.spawn(game, type, 1, 0))
	view.update(game, 0.0)
	for foe in foes:
		foe.hp -= 1.0
	game.tick_count += 1
	view.update(game, 0.0)
	for type: String in types:
		var rigged := type in ["scrapGoblin", "corrugatedOrc", "razorMoth"]
		var expected := FoeFlinch.LEAN if rigged else 0.0
		assert_almost_eq(view.drawn_tilt(type, 0), expected, 1e-5, type)


func test_an_ended_game_leaves_no_foe_leaning() -> void:
	var scene := _flinching()
	scene.game.over = true
	scene.view.update(scene.game, 0.0)
	assert_almost_eq(scene.view.drawn_tilt("scrapGoblin", 0), 0.0, 1e-5)


func test_a_reset_view_forgets_the_old_games_blows() -> void:
	var scene := _flinching()
	var view: FoesView = scene.view
	view.reset()
	var game := Game.create(42, 16, 11)
	var foe := FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	assert_eq(foe.id, scene.foe.id, "a new game uses the ids again")
	foe.hp -= 9.0
	view.update(game, 0.0)
	assert_almost_eq(view.drawn_tilt("scrapGoblin", 0), 0.0, 1e-5)
