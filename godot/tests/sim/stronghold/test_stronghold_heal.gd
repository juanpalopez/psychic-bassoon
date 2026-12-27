## What nobody struck for a while heals: towers, walls and houses, the Knight and the guards.
extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func test_a_hurt_tower_heals_once_it_is_left_alone() -> void:
	var state := StrongholdKit.quiet_night()
	var tower := StrongholdKit.put(state, &"spoolGuard")
	StrongholdBuildings.hurt(state, tower, 60.0)
	var left := tower.hp
	StrongholdHeal.step(state, RULES.HEAL_WAIT)
	assert_eq(tower.hp, left, "not while the blow is fresh")
	StrongholdHeal.step(state, 1.0)
	assert_almost_eq(tower.hp, left + tower.max_hp * RULES.BUILDINGS_HEAL, 0.001)
	StrongholdBuildings.hurt(state, tower, 1.0)
	left = tower.hp
	StrongholdHeal.step(state, 1.0)
	assert_eq(tower.hp, left, "a new blow stops it")
	StrongholdHeal.step(state, 1000.0)
	StrongholdHeal.step(state, 1000.0)
	assert_eq(tower.hp, tower.max_hp)


func test_the_castle_stakes_and_what_fell_do_not_heal() -> void:
	var state := StrongholdKit.quiet_night()
	var stakes := StrongholdKit.put(state, &"stakes", Vector2i(35, 8))
	var house := StrongholdKit.put(state, &"house")
	StrongholdBuildings.hurt(state, house, house.max_hp)
	for hurt: StrongholdBuilding in [stakes, state.castle]:
		StrongholdBuildings.hurt(state, hurt, 10.0)
	for i in 2:
		StrongholdHeal.step(state, 100.0)
	assert_eq(house.hp, 0.0)
	assert_eq(stakes.hp, stakes.max_hp - 10.0)
	assert_eq(state.castle.hp, state.castle.max_hp - 10.0)


func test_the_knight_heals_at_night_once_out_of_the_fight() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKnight.hurt(state, 100.0)
	var left := state.knight.hp
	StrongholdKit.run(state, RULES.HEAL_WAIT - 0.5)
	assert_eq(state.knight.hp, left)
	StrongholdKit.run(state, 1.5)
	assert_almost_eq(state.knight.hp, left + state.knight.max_hp * RULES.UNITS_HEAL, 1.0)


func test_a_hurt_guard_heals_and_a_fallen_one_does_not() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKit.put(state, &"guardTent")
	Stronghold.tick(state)
	var hurt := state.guards[0]
	var fallen := state.guards[1]
	StrongholdGuards.hurt(hurt, 20.0)
	StrongholdGuards.hurt(fallen, 1000.0)
	StrongholdHeal.step(state, RULES.HEAL_WAIT)
	StrongholdHeal.step(state, 1.0)
	assert_almost_eq(hurt.hp, hurt.max_hp - 20.0 + hurt.max_hp * RULES.UNITS_HEAL, 0.001)
	assert_eq(fallen.hp, 0.0)
