## Stakes, the Prism Spire and the Mess Tent.
extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")
const AT := Vector2i(35, 8)


func test_foes_walk_over_stakes_slowly_and_get_hurt() -> void:
	var state := StrongholdKit.quiet_night()
	var way := state.to_castle.costs.duplicate()
	var stakes := StrongholdKit.put(state, &"stakes", AT)
	assert_eq(state.to_castle.costs, way, "stakes are not in the way")
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", 35.5, 8.1)
	var tick := Stronghold.TICK_SECONDS
	Stronghold.tick(state)
	var harm: float = RULES.BUILDINGS[&"stakes"].pierces[0] * tick
	assert_almost_eq(orc.max_hp - orc.hp, harm, 0.001)
	assert_almost_eq(stakes.max_hp - stakes.hp, harm, 0.001)
	var pace: float = RULES.FOES[orc.type].speed * RULES.SLOWED * tick
	assert_almost_eq(orc.walked, pace, 0.001)
	stakes.hp = 0.001
	Stronghold.tick(state)
	assert_false(stakes.standing)
	var left := orc.hp
	Stronghold.tick(state)
	assert_eq(orc.hp, left, "worn out until the morning")


func test_the_knight_walks_over_stakes() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKit.put(state, &"stakes", AT)
	assert_false(state.solid.has(state.map.index(AT)))


func test_a_prism_spire_slows_a_group() -> void:
	var state := StrongholdKit.quiet_night()
	var spire := StrongholdKit.put(state, &"prismSpire")
	state.castle.cooldown = INF
	var foes: Array[StrongholdFoe] = []
	for away: float in [2.0, 3.0, 4.8]:
		foes.append(StrongholdKit.foe_at(state, &"corrugatedOrc", spire.x + away, spire.y))
	StrongholdShooters.step(state, Stronghold.TICK_SECONDS)
	var slows: float = RULES.SHOOTERS[&"prismSpire"].slows
	assert_eq(foes.map(func(foe: StrongholdFoe) -> float: return foe.slow_for), [slows, slows, 0.0])
	for foe: StrongholdFoe in foes.slice(0, 2):
		assert_lt(foe.hp, foe.max_hp)
	StrongholdFoes.step(state, slows)
	assert_eq(foes[0].slow_for, 0.0)


func test_a_mess_tent_mends_the_knight_and_buildings_near_it() -> void:
	var state := StrongholdKit.quiet_night()
	var tent := StrongholdKit.put(state, &"messTent", Vector2i(33, 26))
	var near := StrongholdKit.put(state, &"wall", Vector2i(36, 27))
	var far := StrongholdKit.put(state, &"wall", Vector2i(40, 24))
	var gives: float = RULES.BUILDINGS[&"messTent"].mends[0]
	for hurt: StrongholdBuilding in [near, far]:
		hurt.hp = 1.0
	state.knight.hp = 1.0
	StrongholdMess.step(state, 1.0)
	assert_eq([near.hp, far.hp, state.knight.hp], [1.0 + gives, 1.0, 1.0 + gives])
	StrongholdMess.step(state, 1000.0)
	assert_eq([near.hp, state.knight.hp], [near.max_hp, state.knight.max_hp])
	tent.standing = false
	near.hp = 1.0
	StrongholdMess.step(state, 1.0)
	assert_eq(near.hp, 1.0)


func test_a_mess_tent_mends_the_castle_too() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKit.put(state, &"messTent", Vector2i(33, 24))
	state.castle.hp = 100.0
	StrongholdMess.step(state, 1.0)
	assert_almost_eq(state.castle.hp, 100.0 + RULES.BUILDINGS[&"messTent"].mends[0], 0.001)


func test_what_falls_on_stakes_strikes_no_more() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKit.put(state, &"stakes", AT)
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", 35.5, 8.5)
	orc.hp = 0.001
	state.knight.x = 35.5
	state.knight.y = 8.0
	StrongholdFoes.step(state, Stronghold.TICK_SECONDS)
	assert_eq(state.knight.hp, state.knight.max_hp)
