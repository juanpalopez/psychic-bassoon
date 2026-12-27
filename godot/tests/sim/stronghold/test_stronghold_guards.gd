extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")
const TENT := Vector2i(28, 17)

var _state: StrongholdState
var _tent: StrongholdBuilding


func before_each() -> void:
	_state = StrongholdKit.quiet_night()
	_state.castle.cooldown = INF
	_tent = StrongholdKit.put(_state, &"guardTent", TENT)
	Stronghold.tick(_state)


func test_a_tent_has_three_guards_at_open_posts() -> void:
	assert_eq(_state.guards.size(), 3)
	for guard in _state.guards:
		assert_eq(guard.hp, RULES.GUARD.hp[0])
		assert_true(_state.map.is_open(FreeWalk.cell_of(guard.post)))
	StrongholdKit.put(_state, &"wall", Vector2i(30, 25))
	Stronghold.tick(_state)
	assert_eq(_state.guards.size(), 3, "another building brings no more of them")


func test_guards_go_after_a_foe_near_the_tent_and_come_back() -> void:
	var guard := _state.guards[1]
	var orc := StrongholdKit.foe_at(_state, &"corrugatedOrc", guard.post.x + 3.0, guard.post.y)
	orc.hp = 1e6
	StrongholdKit.run(_state, 1.5)
	assert_lt(orc.hp, 1e6)
	assert_eq(guard.foe_id, orc.id)
	orc.hp = 0.0
	StrongholdKit.run(_state, 3.0)
	assert_almost_eq(Vector2(guard.x, guard.y), guard.post, Vector2.ONE * 0.1)
	var far := StrongholdKit.foe_at(_state, &"corrugatedOrc", guard.post.x + 7.0, guard.post.y)
	far.hp = 1e6
	StrongholdGuards.step(_state, 0.0)
	assert_eq(StrongholdGuards._pick(_state, guard), -1)


func test_a_foe_strikes_a_guard_who_falls_and_comes_back() -> void:
	var guard := _state.guards[1]
	var goblin := StrongholdKit.foe_at(_state, &"scrapGoblin", guard.x + 0.5, guard.y + 0.3)
	Stronghold.tick(_state)
	assert_almost_eq(guard.hp, guard.max_hp - goblin.damage, 0.001)
	goblin.hp = 0.0
	StrongholdGuards.hurt(guard, 1e6)
	assert_false(guard.alive())
	StrongholdKit.run(_state, RULES.GUARD.back_after + 0.1)
	assert_true(guard.alive())
	assert_eq(guard.hp, guard.max_hp)


func test_guards_grow_with_their_tent_and_leave_with_it() -> void:
	_state.castle.level = 2
	_state.buttons = 1000
	StrongholdGuards.hurt(_state.guards[0], 10.0)
	StrongholdKit.do(_state, StrongholdCommand.upgrade(_tent.id))
	Stronghold.tick(_state)
	assert_eq(_state.guards[1].max_hp, RULES.GUARD.hp[1])
	assert_eq(_state.guards[0].hp, RULES.GUARD.hp[1] - 10.0)
	StrongholdBuildings.hurt(_state, _tent, 1e6)
	Stronghold.tick(_state)
	Stronghold.tick(_state)
	assert_eq(_state.guards.size(), 0)


func test_a_mess_tent_mends_guards() -> void:
	StrongholdKit.put(_state, &"messTent", Vector2i(30, 17))
	_state.guards[2].hp = 1.0
	StrongholdMess.step(_state, 1.0)
	assert_eq(_state.guards[2].hp, 1.0 + RULES.BUILDINGS[&"messTent"].mends[0])


func test_guards_still_fight_when_their_posts_are_built_over() -> void:
	var before := _state.guards[1].post
	StrongholdKit.put(_state, &"house", TENT + Vector2i(0, 2))
	Stronghold.tick(_state)
	for guard in _state.guards:
		assert_false(_state.solid.has(_state.map.index(FreeWalk.cell_of(guard.post))))
	assert_ne(_state.guards[1].post, before)
	var orc := StrongholdKit.foe_at(_state, &"corrugatedOrc", _tent.x - 3.0, _tent.y)
	orc.hp = 1e6
	StrongholdKit.run(_state, 2.0)
	assert_lt(orc.hp, 1e6)


func test_an_upgrade_reaches_the_guards_without_finding_the_ways_again() -> void:
	_state.castle.level = 2
	_state.buttons = 1000
	var way := _state.to_castle
	StrongholdKit.do(_state, StrongholdCommand.upgrade(_tent.id))
	assert_eq(_state.guards[0].max_hp, RULES.GUARD.hp[1])
	assert_eq(_state.to_castle, way)
