## Draws the stronghold's Knight and foes with the views of today's game. Those views read a
## `GameState`, so this keeps a puppet one that is filled from the stronghold game each tick and
## never ticks itself.
class_name StrongholdUnitsView
extends Node3D

const RULES := preload("res://content/stronghold/rules.gd")
const HERO_ID := -2
## An `engaged_guard_id` that no guard has: the foe plays its attack and keeps its heading.
const AT_A_BUILDING := -3

var foes := FoesView.new()
var hero := HeroView.new()

var _puppet := GameState.new()
var _hero := Hero.new()
var _by_id: Dictionary[int, Foe] = {}


func _ready() -> void:
	_hero.id = HERO_ID
	_hero.interval = RULES.KNIGHT.interval
	_puppet.hero = _hero
	# no game has this tick, so the first call fills the puppet
	_puppet.tick_count = -1
	# foes stand where the game has them: there is no road to spread over
	foes.spread_enabled = false
	add_child(foes)
	add_child(hero)


## Shows the game `alpha` of a tick after its last one, `seconds` of game time since the last call.
func update(state: StrongholdState, alpha: float, seconds: float) -> void:
	if _puppet.tick_count != state.tick_count:
		_copy_foes(state)
		_copy_knight(state.knight)
		_puppet.tick_count = state.tick_count
	foes.update(_puppet, alpha, null, seconds)
	var held: Foe = _by_id.get(state.knight.foe_id)
	hero.sync(_hero, func(_cell: Vector2i) -> float: return 0.0, true, held, seconds)


func _copy_foes(state: StrongholdState) -> void:
	var living: Dictionary[int, Foe] = {}
	_puppet.foes.clear()
	for from in state.foes:
		var foe: Foe = _by_id.get(from.id)
		if foe == null:
			foe = Foe.new()
			foe.id = from.id
			foe.type = from.type
			foe.max_hp = from.max_hp
			foe.radius = RULES.FOES[from.type].radius
			foe.attack_interval = RULES.FOES[from.type].interval
		foe.x = from.x
		foe.y = from.y
		foe.hp = from.hp
		foe.distance = from.walked
		foe.attack_cooldown = from.cooldown
		foe.engaged_guard_id = -1
		if from.striking:
			var knight := from.strikes_at == Vector2(state.knight.x, state.knight.y)
			foe.engaged_guard_id = HERO_ID if knight else AT_A_BUILDING
		living[foe.id] = foe
		_puppet.foes.append(foe)
	for id in _by_id:
		if not living.has(id):
			_by_id[id].alive = false
	_by_id = living


func _copy_knight(from: StrongholdKnight) -> void:
	_hero.x = from.x
	_hero.y = from.y
	_hero.cell = FreeWalk.cell_of(Vector2(from.x, from.y))
	_hero.hp = from.hp
	_hero.max_hp = from.max_hp
	_hero.alive = from.alive()
	_hero.cooldown = from.cooldown
	_hero.ability_cooldown = from.whirl_wait
	var cells: Array[Vector2i] = []
	for point in from.path:
		cells.append(FreeWalk.cell_of(point))
	_hero.path = cells
