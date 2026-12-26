## The guards of the Guard Tents, with today's guard model and clips: one node a guard.
class_name SquadView
extends Node3D

const LOOPS: Array[String] = ["idle", "strike"]
## How far a guard moves in a tick at least to count as walking, how fast it turns, and how high
## and how often it hops while it walks (the model has no walk clip).
const WALKS := 0.01
const TURN := 12.0
const HOP := 0.09
const HOPS := 3.0
const HEAD := 0.95 * UnitSize.DRAWN

var _nodes: Dictionary[int, Node3D] = {}
var _clips: Dictionary[int, String] = {}
var _from: Dictionary[int, Vector2] = {}
var _to: Dictionary[int, Vector2] = {}
var _tick_seen := -1


## Shows every guard `alpha` of a tick after the last one and adds the bars of the hurt ones.
func update(state: StrongholdState, alpha: float, bars: FoeBars) -> void:
	take(state)
	for guard in state.guards:
		var node := _nodes[guard.id]
		var at := _from[guard.id].lerp(_to[guard.id], clampf(alpha, 0.0, 1.0))
		node.position = BoardSpace.point_to_world(at.x, at.y)
		if _from[guard.id].distance_to(_to[guard.id]) > WALKS:
			var beat := (
				(state.tick_count + alpha) * Stronghold.TICK_SECONDS * HOPS + guard.id * 0.37
			)
			node.position.y = absf(sin(beat * PI)) * HOP
		if guard.alive() and guard.hp < guard.max_hp:
			var share := FoeBars.share(guard.hp, guard.max_hp)
			bars.add(node.position + Vector3.UP * HEAD, share, FoeBars.GUARD)


## Notes where the guards stand after a tick, like `StrongholdUnitsView.take`.
func take(state: StrongholdState) -> void:
	if state.tick_count == _tick_seen:
		return
	_tick_seen = state.tick_count
	var here: Dictionary[int, bool] = {}
	for guard in state.guards:
		here[guard.id] = true
		var at := Vector2(guard.x, guard.y)
		if not _nodes.has(guard.id):
			_nodes[guard.id] = _make()
			_to[guard.id] = at
		_from[guard.id] = _to[guard.id]
		_to[guard.id] = at
		if _from[guard.id].distance_to(at) > StrongholdUnitsView.JUMP:
			_from[guard.id] = at
		_turn(state, guard)
		_play(guard)
	for id: int in _nodes.keys():
		if not here.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)
			_clips.erase(id)
			_from.erase(id)
			_to.erase(id)


## Towards its foe, else where it walks.
func _turn(state: StrongholdState, guard: StrongholdGuard) -> void:
	var foe := StrongholdFoes.find(state, guard.foe_id)
	var way := _to[guard.id] - _from[guard.id]
	if foe != null:
		way = Vector2(foe.x, foe.y) - _to[guard.id]
	if way.length() > WALKS:
		var node := _nodes[guard.id]
		var share := 1.0 - exp(-TURN * Stronghold.TICK_SECONDS)
		node.rotation.y = lerp_angle(node.rotation.y, atan2(way.x, way.y), share)


static func clip_for(guard: StrongholdGuard) -> String:
	if not guard.alive():
		return "fall"
	return "strike" if guard.cooldown > 0.0 else "idle"


func _play(guard: StrongholdGuard) -> void:
	var clip := clip_for(guard)
	if _clips.get(guard.id, "") == clip:
		return
	_clips[guard.id] = clip
	var player := StopMotion.player_of(_nodes[guard.id])
	if player != null and player.has_animation(clip):
		player.play(clip)


func _make() -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var packed := ModelLoader.scene(GuardsView.MODEL)
	if packed != null:
		var model := packed.instantiate() as Node3D
		model.scale *= UnitSize.DRAWN
		StopMotion.dress(model)
		StopMotion.cast_shadows(model, "")
		node.add_child(model)
		StopMotion.prepare(StopMotion.player_of(model), LOOPS)
	return node
