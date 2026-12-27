## Draws the stronghold's Knight and foes with the views of today's game. Those views read a
## `GameState`, so this keeps a puppet one that is filled from the stronghold game each tick and
## never ticks itself.
class_name StrongholdUnitsView
extends Node3D

const RULES := preload("res://content/stronghold/rules.gd")
const HERO_ID := -2
## An `engaged_guard_id` that no guard has: the foe plays its attack and keeps its heading.
const AT_A_BUILDING := -3

## How far a foe walks in one round of its walk clip, in cells. They are much faster here than on
## the game board, whose stride would make their legs spin.
const GAIT := {&"scrapGoblin": 1.15, &"corrugatedOrc": 1.2}
## How fast a foe turns to where it walks (the share still left falls by e in 1 / this seconds).
const TURN := 9.0
## A Knight that is this far off after one tick did not walk there, in cells.
const JUMP := 1.0
## How long a blow that felled its foe is shown while the Knight already runs on, in ticks.
const SWING_TICKS := 9
## The ring under the foe the Knight goes after, in metres.
const MARK_RADIUS := 0.55
const MARK_LIFT := 0.05
## The room a tap has round the middle of the Knight or a foe, in metres.
const TAP_ROOM := Vector3(1.1, 1.6, 1.1)

var foes := FoesView.new()
var hero := HeroView.new()
var mark := MeshInstance3D.new()

var guards := SquadView.new()

var _bars := FoeBars.new()
var _puppet := GameState.new()
var _hero := Hero.new()
var _by_id: Dictionary[int, Foe] = {}
# what makes the game board's stride of each foe the one of `GAIT`
var _strides := {}
# where the Knight was one tick before the last
var _knight_from := Vector2.ZERO
var _knight_to := Vector2.ZERO
# ticks for which a blow that felled its foe is still shown before the run
var _swing_left := 0


func _ready() -> void:
	for type: StringName in GAIT:
		_strides[type] = FoesView.MODELS[String(type)].stride / GAIT[type]
	_hero.id = HERO_ID
	_hero.interval = RULES.KNIGHT.interval
	_puppet.hero = _hero
	# no game has this tick, so the first call fills the puppet
	_puppet.tick_count = -1
	# foes stand where the game has them: there is no road to spread over
	foes.spread_enabled = false
	add_child(foes)
	add_child(hero)
	add_child(guards)
	add_child(_bars)
	var ring := TorusMesh.new()
	ring.inner_radius = MARK_RADIUS * 0.8
	ring.outer_radius = MARK_RADIUS
	mark.mesh = ring
	var red := StandardMaterial3D.new()
	red.albedo_color = GreyboxPalette.TARGET
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark.material_override = red
	mark.visible = false
	add_child(mark)


## Shows the game `alpha` of a tick after its last one, `seconds` of game time since the last call,
## with the ring round the Knight while they are `selected`.
func update(state: StrongholdState, alpha: float, seconds: float, selected: bool = true) -> void:
	take(state)
	var at := _knight_from.lerp(_knight_to, clampf(alpha, 0.0, 1.0))
	_hero.x = at.x
	_hero.y = at.y
	foes.turn_share = 1.0 - exp(-TURN * seconds)
	foes.update(_puppet, alpha, null, seconds)
	var held := _held(state.knight)
	hero.sync(_hero, func(_cell: Vector2i) -> float: return 0.0, selected, held, seconds)
	_mark(foes.hit_at(state.knight.target_id))
	_bars.begin()
	if _hero.alive:
		_bars.add(hero.head(), FoeBars.share(_hero.hp, _hero.max_hp), FoeBars.HERO)
	guards.update(state, alpha, _bars)
	_bars.finish()


## Notes where everything stands after a tick. Called after each one, also when a fast game runs
## several in a frame, so that the way drawn between two ticks is one tick long.
func take(state: StrongholdState) -> void:
	if _puppet.tick_count != state.tick_count:
		var met: Foe = _by_id.get(state.knight.foe_id)
		_copy_foes(state)
		_copy_knight(state.knight)
		_show_felled(state.knight, met)
		_puppet.tick_count = state.tick_count
		guards.take(state)


## Where the Knight is drawn, for the camera.
func knight_at() -> Vector3:
	return BoardSpace.point_to_world(_hero.x, _hero.y)


## Whether a ray from the camera meets the Knight, and passes them closer than the foe it also met.
func knight_under(origin: Vector3, normal: Vector3, foe_id: int = -1) -> bool:
	var middle := hero.position + Vector3.UP * TAP_ROOM.y / 2.0
	var foe := foes.hit_at(foe_id)
	if foe.is_finite() and _beside(foe, origin, normal) < _beside(middle, origin, normal):
		return false
	return _hit(middle, origin, normal) < INF


## The id of the nearest living foe a ray from the camera meets, or -1.
func foe_under(origin: Vector3, normal: Vector3) -> int:
	var best := -1
	var best_way := INF
	for foe in _puppet.foes:
		var way := _hit(foes.hit_at(foe.id), origin, normal)
		if way < best_way:
			best = foe.id
			best_way = way
	return best


## How far beside a ray a point lies.
static func _beside(point: Vector3, origin: Vector3, normal: Vector3) -> float:
	return (point - origin).cross(normal).length()


## How far along a ray the tap room round `middle` begins, or `INF`.
static func _hit(middle: Vector3, origin: Vector3, normal: Vector3) -> float:
	if not middle.is_finite():
		return INF
	var hit: Variant = AABB(middle - TAP_ROOM / 2.0, TAP_ROOM).intersects_ray(origin, normal)
	return origin.distance_to(hit) if hit != null else INF


## The ring under the foe the Knight goes after.
func _mark(at: Vector3) -> void:
	mark.visible = at.is_finite()
	if mark.visible:
		mark.position = Vector3(at.x, MARK_LIFT, at.z)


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
		foe.distance = from.walked * _strides[from.type]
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


## The foe the Knight strikes: the one the last blow met or, when it fell, the one they go after as
## soon as it is in reach, so that they draw back for the next blow.
func _held(knight: StrongholdKnight) -> Foe:
	var struck: Foe = _by_id.get(knight.foe_id)
	if struck != null or _swing_left > 0:
		return struck
	var next: Foe = _by_id.get(knight.target_id)
	if next == null:
		return null
	var gap := Vector2(next.x - knight.x, next.y - knight.y).length()
	return next if gap < RULES.KNIGHT.reach + next.radius else null


## A foe that fell to one blow is gone after the tick, so the blow is shown at where it stood.
func _show_felled(knight: StrongholdKnight, met: Foe) -> void:
	_swing_left -= 1
	if knight.cooldown == RULES.KNIGHT.interval and met != null and not met.alive:
		hero.strike_down(Vector2(met.x, met.y))
		_swing_left = SWING_TICKS
	# the model runs, and swings no more, as soon as it has a way to go
	if _swing_left > 0:
		_hero.path = []


func _copy_knight(from: StrongholdKnight) -> void:
	var at := Vector2(from.x, from.y)
	_knight_from = _knight_to
	_knight_to = at
	# a first look and a return home are no walk
	if _knight_from.distance_to(at) > JUMP:
		_knight_from = at
	_hero.cell = FreeWalk.cell_of(Vector2(from.x, from.y))
	_hero.hp = from.hp
	_hero.max_hp = from.max_hp
	_hero.alive = from.alive()
	_hero.cooldown = from.cooldown
	_hero.ability_cooldown = from.whirl_wait
	var cells: Array[Vector2i] = []
	for point in from.path:
		cells.append(FreeWalk.cell_of(point))
	# a steered or chasing Knight runs, but there is no spot on the ground to show
	hero.show_walk = from.steering == Vector2.ZERO and from.target_id < 0
	if from.steering != Vector2.ZERO:
		cells = [_hero.cell]
	_hero.path = cells
