extends GutTest
## The winning-back prototype (`Reclaim`), through commands and ticks.

const SEED := 3


func _game(changes: Dictionary = {}) -> GameState:
	var game := Game.create_on_game_board(SEED)
	Reclaim.begin(game, changes)
	return game


func _run(game: GameState, seconds: float) -> Array[GameEvent]:
	var seen: Array[GameEvent] = []
	for i in int(seconds / Game.TICK_SECONDS):
		Game.tick(game)
		seen.append_array(game.events)
	return seen


func _count(events: Array[GameEvent], kind: GameEvent.Kind) -> int:
	return events.filter(func(e: GameEvent) -> bool: return e.kind == kind).size()


## Stands `hero` beside a site with no walk.
func _put_beside(game: GameState, hero: Hero, anchor: Vector2i) -> void:
	var cell := SquadView.beside(game, hero, game.map.socket_centre(anchor))
	hero.cell = cell
	hero.x = cell.x + 0.5
	hero.y = cell.y + 0.5


func test_the_normal_game_has_no_ink() -> void:
	assert_null(Game.create_on_game_board(SEED).reclaim)


func test_only_the_first_sites_are_open() -> void:
	var game := _game()
	assert_eq(game.map.sockets.size() - game.reclaim.inked.size(), 5)
	assert_eq(game.reclaim.heroes.size(), 3)


func test_an_inked_site_refuses_a_tower_until_a_hero_clears_it() -> void:
	var game := _game()
	var anchor := game.reclaim.inked[0]
	Game.submit(game, Command.build("spoolGuard", anchor.x, anchor.y))
	Game.tick(game)
	assert_eq(game.events[0].reason, GameEvent.RejectReason.UNDER_INK)
	_put_beside(game, game.reclaim.heroes[1], anchor)
	var seen := _run(game, 9.0)
	assert_eq(_count(seen, GameEvent.Kind.SITE_CLEARED), 1)
	assert_eq(_count(seen, GameEvent.Kind.AMBUSH), 1)
	Game.submit(game, Command.build("spoolGuard", anchor.x, anchor.y))
	Game.tick(game)
	assert_eq(game.towers.size(), 1)


func test_a_later_group_stays_shut() -> void:
	var game := _game()
	var last := game.reclaim.inked[-1]
	_put_beside(game, game.reclaim.heroes[1], last)
	_run(game, 10.0)
	assert_true(game.reclaim.is_inked(last))
	assert_eq(game.reclaim.share(last), 0.0)


func test_a_command_moves_only_the_hero_it_names() -> void:
	var game := _game()
	var cook := game.reclaim.heroes[1]
	var knight_at := game.reclaim.heroes[0].cell
	var spot := SquadView.beside(game, cook, game.map.socket_centre(game.reclaim.inked[0]))
	Game.submit(game, Command.move_hero(spot.x, spot.y, cook.id))
	_run(game, 1.0)
	assert_eq(cook.path.back(), spot)
	assert_eq(game.reclaim.heroes[0].cell, knight_at)
	assert_same(game.hero, game.reclaim.heroes[0])


func test_the_clock_sends_the_next_wave() -> void:
	var game := _game({"foe_health": 0.01, "ink_feeds": 0.0})
	Game.submit(game, Command.launch_wave())
	_run(game, 90.0)
	assert_gt(game.wave, 1)


func test_the_scribe_shoots_a_flying_foe() -> void:
	var game := _game()
	var scribe := game.reclaim.heroes[2]
	var moth := FoeSpawner.spawn(game, "razorMoth", 1, 0)
	var at := game.air_routes[0].position_at(5.0)
	moth.distance = 5.0
	scribe.x = at.x
	scribe.y = at.y
	var before := moth.hp
	Game.tick(game)
	assert_lt(moth.hp, before)
	assert_eq(_count(game.events, GameEvent.Kind.HERO_SHOT), 1)


func test_ink_left_on_the_valley_feeds_the_foes() -> void:
	var game := _game()
	var fed := FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	game.reclaim.inked.clear()
	assert_lt(FoeSpawner.spawn(game, "scrapGoblin", 1, 0).max_hp, fed.max_hp)


func test_the_same_commands_replay_the_same_game() -> void:
	var ends: Array[String] = []
	for run in 2:
		var game := _game()
		_put_beside(game, game.reclaim.heroes[1], game.reclaim.inked[0])
		Game.submit(game, Command.launch_wave())
		_run(game, 60.0)
		var foes := game.foes.map(func(f: Foe) -> Array: return [f.id, f.hp, f.distance])
		ends.append(str([game.buttons, game.wave, foes, game.reclaim.heroes[1].hp]))
	assert_eq(ends[0], ends[1])
