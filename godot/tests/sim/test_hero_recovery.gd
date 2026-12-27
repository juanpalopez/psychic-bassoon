extends GutTest

## The Knight gets health back once no blow has landed for a while, faster near the Heartstone
## (#764).

const HEROES := preload("res://content/heroes.gd")
const SEED := 42


func _recovery() -> Dictionary:
	return HEROES.DEFS[HEROES.KNIGHT].recovery


func _game() -> GameState:
	var game := Game.create(SEED, 16, 11)
	Heroes.place(game, HEROES.KNIGHT)
	return game


## The point the radius is measured from: where foes leak.
func _leak_point(game: GameState) -> Vector2:
	var end := game.routes[0].position_at(game.routes[0].total)
	return Vector2(end.x, end.y)


## A game with a hurt Knight `cells` from the Heartstone (far off the radius by default).
func _hurt(cells: float = 100.0, hp: float = 100.0) -> GameState:
	var game := _game()
	var end := _leak_point(game)
	game.hero.x = end.x - cells
	game.hero.y = end.y
	game.hero.hp = hp
	return game


func _fight(game: GameState, ticks: int) -> void:
	for i in ticks:
		Heroes.fight(game)


func _gain(share: float) -> float:
	return float(HEROES.DEFS[HEROES.KNIGHT].hp) * share * Game.TICK_SECONDS


func _wait_ticks() -> int:
	return int(floor(float(_recovery().wait) * float(Game.RULES.TICK_RATE) + 0.5))


## A foe on the Knight that strikes on the next tick.
func _striker(game: GameState) -> Foe:
	var foe := FoeSpawner.spawn(game, "corrugatedOrc", 1, 0)
	foe.x = game.hero.x
	foe.y = game.hero.y
	foe.attack_cooldown = 0.0
	game.hero.chaser_id = foe.id
	game.hero.path = [game.hero.cell] as Array[Vector2i]
	return foe


func test_a_hurt_knight_recovers_at_the_share_a_second() -> void:
	var game := _hurt()
	_fight(game, 1)
	assert_almost_eq(game.hero.hp, 100.0 + _gain(float(_recovery().share)), 1e-9)


func test_nothing_comes_back_until_the_wait_after_a_blow() -> void:
	var game := _hurt()
	var foe := _striker(game)
	_fight(game, 1)
	var after_blow := game.hero.hp
	assert_lt(after_blow, 100.0, "the blow landed")
	foe.alive = false
	_fight(game, _wait_ticks() - 1)
	assert_eq(game.hero.hp, after_blow, "still waiting")
	_fight(game, 1)
	assert_gt(game.hero.hp, after_blow, "the wait is over")


func test_a_blow_restarts_the_wait() -> void:
	var game := _hurt()
	var foe := _striker(game)
	_fight(game, 1)
	foe.attack_cooldown = 99.0
	_fight(game, _wait_ticks() - 10)
	foe.attack_cooldown = 0.0
	_fight(game, 1)
	var after_blow := game.hero.hp
	foe.alive = false
	_fight(game, _wait_ticks() - 1)
	assert_eq(game.hero.hp, after_blow)
	_fight(game, 1)
	assert_gt(game.hero.hp, after_blow)


func test_a_missed_blow_does_not_restart_the_wait() -> void:
	var game := _hurt()
	var foe := _striker(game)
	foe.blind = 1.0
	_fight(game, 1)
	assert_gt(game.hero.hp, 100.0)


func test_a_fight_where_no_blow_lands_does_not_stop_recovery() -> void:
	var game := _hurt()
	var foe := FoeSpawner.spawn(game, "corrugatedOrc", 1, 0)
	foe.x = game.hero.x
	foe.y = game.hero.y
	Melee.hold(game.hero, foe)
	foe.attack_cooldown = 99.0
	_fight(game, 1)
	assert_eq(game.hero.foe_id, foe.id, "fighting")
	assert_gt(game.hero.hp, 100.0)


func test_walking_does_not_stop_recovery() -> void:
	var game := _hurt()
	game.hero.path = [game.hero.cell] as Array[Vector2i]
	_fight(game, 1)
	assert_gt(game.hero.hp, 100.0)


func test_the_heartstone_rate_replaces_the_normal_one_inside_the_radius() -> void:
	var radius := float(_recovery().heartstone_radius)
	var game := _hurt(radius - 0.01)
	_fight(game, 1)
	assert_almost_eq(game.hero.hp, 100.0 + _gain(float(_recovery().heartstone_share)), 1e-9)


func test_just_outside_the_radius_is_the_normal_rate() -> void:
	var radius := float(_recovery().heartstone_radius)
	var game := _hurt(radius + 0.01)
	_fight(game, 1)
	assert_almost_eq(game.hero.hp, 100.0 + _gain(float(_recovery().share)), 1e-9)


func test_the_radius_is_measured_along_both_axes() -> void:
	var game := _hurt(0.0)
	game.hero.y += float(_recovery().heartstone_radius) + 0.01
	_fight(game, 1)
	assert_almost_eq(game.hero.hp, 100.0 + _gain(float(_recovery().share)), 1e-9)


func test_the_knight_at_home_is_inside_the_radius() -> void:
	var game := _game()
	var at := Vector2(game.hero.x, game.hero.y)
	assert_lt(at.distance_to(_leak_point(game)), float(_recovery().heartstone_radius))


func test_health_never_goes_over_the_most() -> void:
	var game := _hurt(0.0, float(HEROES.DEFS[HEROES.KNIGHT].hp) - 0.01)
	_fight(game, 1)
	assert_eq(game.hero.hp, game.hero.max_hp)


func test_a_fallen_knight_gets_nothing_back() -> void:
	var game := _hurt(0.0, 0.0)
	_fight(game, 1)
	assert_false(game.hero.alive)
	_fight(game, _wait_ticks() + 5)
	assert_eq(game.hero.hp, 0.0)


func test_a_return_from_a_fall_starts_with_no_wait() -> void:
	var game := _hurt()
	var foe := _striker(game)
	game.hero.hp = 0.5
	_fight(game, 1)
	assert_false(game.hero.alive)
	assert_eq(game.hero.recover_wait, 0.0)
	foe.alive = false
	_fight(game, int(float(HEROES.DEFS[HEROES.KNIGHT].respawn) / Game.TICK_SECONDS) + 5)
	assert_true(game.hero.alive)
	assert_eq(game.hero.hp, game.hero.max_hp)
	assert_eq(game.hero.recover_wait, 0.0)


func test_the_wait_is_part_of_the_compared_state() -> void:
	var a := _game()
	var b := _game()
	b.hero.recover_wait = 1.0
	assert_ne(GameTestKit.snapshot(a).hash(), GameTestKit.snapshot(b).hash())


func test_the_same_seed_and_commands_recover_the_same() -> void:
	var a := _game()
	var b := _game()
	for game: GameState in [a, b]:
		var foe := _striker(game)
		game.hero.path = [] as Array[Vector2i]
		game.hero.hp = 100.0
		for i in 30:
			Game.tick(game)
		foe.alive = false
		for i in 150:
			Game.tick(game)
	assert_eq(GameTestKit.snapshot(a).hash(), GameTestKit.snapshot(b).hash())
	assert_lt(a.hero.hp, a.hero.max_hp, "it was hurt")
