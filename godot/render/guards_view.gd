## The guards of the Guard Tents, drawn at their posts on the road: the papercraft guard
## (`assets/models/units/guard.glb`, a capsule when the file is missing), facing up the road
## towards the foes, with a teal health bar over it. The hero's bar is drawn here too, so all
## of them are one `FoeBars`. Its stop-motion clips follow the game: it idles, strikes while it
## holds a foe, falls flat when it falls (and is hidden once the fall is over) and springs back
## up when it is raised again. One node per guard, kept between calls, so calling `update`
## every frame creates no nodes. Guards stand on the main route (`routes[0]`): the game has one
## route. It only reads the game.
class_name GuardsView
extends Node3D

const MODEL := "res://assets/models/units/guard.glb"
## Where the road surface is, so a guard stands on it (as the foes do).
## Feet stand on the lane.
const GROUND := Board.ROAD_HEIGHT
const BODY_RADIUS := 0.2
const BODY_HEIGHT := 0.9
const BODY_COLOUR := Color("9c53c7")
## Seconds a fallen guard stays on the ground before it is hidden (the fall clip).
const FALL_SECONDS := 1.0
## How far up the road (cells) a guard looks to face the foes.
const LOOK_AHEAD := 0.5
const LOOPS: Array[String] = ["idle", "strike"]

## The heads of the prototype's heroes, in their order, for their health bars.
var more_heads := PackedVector3Array()
var _bars := FoeBars.new()
## The tick the guards were last turned on.
var _tick_seen := -1
## guard id -> the foe it last held.
var _last_foe := {}
## guard id -> the share of its health left.
var _shares := {}
var _nodes := {}
## guard id -> what it is doing: "idle", "strike", "fall" or "down".
var _state := {}
## guard id -> seconds left of its fall.
var _falling := {}


func _init() -> void:
	# internal, so the children are the guards alone
	add_child(_bars, false, Node.INTERNAL_MODE_BACK)
	# a tent's guards stand closer than their bars are wide at the overview
	_bars.stacked = true


## Forgets every guard (a new game starts).
func reset() -> void:
	for node in _nodes.values():
		remove_child(node)
		node.queue_free()
	_nodes.clear()
	_state.clear()
	_falling.clear()
	_shares.clear()
	_tick_seen = -1
	_last_foe.clear()
	_bars.begin()
	_bars.finish()


## Shows each guard of the game at its post, adds the new ones and drops the gone, and draws
## the health bars: the guards', then the hero's at `hero_head` (world; `Vector3.INF` for none).
## A guard holding a foe turns to where it is drawn: `foe_at` takes its id and gives that point.
func update(
	game: GameState, hero_head: Vector3 = Vector3.INF, foe_at: Callable = Callable()
) -> void:
	var ticks := 1 if _tick_seen < 0 else game.tick_count - _tick_seen
	_tick_seen = game.tick_count
	_bars.begin()
	var seen := {}
	for guard in game.guards:
		seen[guard.id] = true
		var node: Node3D = _nodes.get(guard.id)
		var made := node == null
		if not guard.alive:
			_last_foe.erase(guard.id)
		if made:
			node = _make()
			_nodes[guard.id] = node
			add_child(node)
			_state[guard.id] = "idle" if guard.alive else "down"
			_play(node, _state[guard.id])
		var route: Route = game.routes[guard.route]
		var at := route.position_at(guard.post)
		var world := BoardSpace.point_to_world(at.x, at.y)
		node.position = Vector3(world.x, GROUND, world.z)
		var ahead := route.position_at(maxf(guard.post - LOOK_AHEAD, 0.0))
		var toward := BoardSpace.point_to_world(ahead.x, ahead.y) - world
		var turned := node.get_child(0) as Node3D
		# the model turns; the root and its health bar stay square to the camera
		if made and toward.length() > 1e-6:
			turned.rotation.y = atan2(toward.x, toward.z)
		elif ticks > 0 and guard.alive and toward.length() > 1e-6:
			var target := _target_of(game, guard)
			var spot := Vector3.INF
			if target >= 0 and foe_at.is_valid():
				spot = foe_at.call(target)
			# a foe a tower killed still stands until the shot lands: the guard stays on it
			turned.rotation.y = FoeFacing.next_yaw(
				turned.rotation.y,
				atan2(toward.x, toward.z),
				guard.foe_id >= 0 or spot.is_finite(),
				Vector2(world.x, world.z),
				Vector2(spot.x, spot.z),
				FoeFacing.eased(FoesView.HEADING_EASE, ticks)
			)
		_follow(guard, node)
		var health := FoeBars.share(guard.hp, guard.max_hp)
		_shares[guard.id] = health
		if guard.alive:
			var head := node.position + Vector3.UP * BODY_HEIGHT * UnitSize.DRAWN
			_bars.add(head, health, FoeBars.GUARD)
	for id in _nodes.keys():
		if not seen.has(id):
			var gone: Node = _nodes[id]
			_nodes.erase(id)
			_state.erase(id)
			_falling.erase(id)
			_shares.erase(id)
			_last_foe.erase(id)
			remove_child(gone)
			gone.queue_free()
	# added last, so the guards' bars stay still while the knight steps in to strike
	if hero_head.is_finite() and game.hero != null and game.hero.alive:
		_bars.add(hero_head, FoeBars.share(game.hero.hp, game.hero.max_hp), FoeBars.HERO)
	for i in more_heads.size():
		var hero := game.reclaim.heroes[i]
		if hero.alive:
			_bars.add(more_heads[i], FoeBars.share(hero.hp, hero.max_hp), FoeBars.HERO)
	_bars.finish()


## The foe the guard looks at: the one it holds, else the one it held if that was killed, else
## -1. A foe let go alive is forgotten, so its later death does not turn the guard.
func _target_of(game: GameState, guard: Guard) -> int:
	if guard.foe_id >= 0:
		_last_foe[guard.id] = guard.foe_id
		return guard.foe_id
	var last: int = _last_foe.get(guard.id, -1)
	if last >= 0 and _walks(game, last):
		_last_foe.erase(guard.id)
		return -1
	return last


## Whether the foe is still in the game.
func _walks(game: GameState, foe_id: int) -> bool:
	for foe in game.foes:
		if foe.id == foe_id:
			return foe.alive
	return false


## Moves the falls on by `delta` seconds: a guard whose fall is over is hidden.
func advance(delta: float) -> void:
	for id in _falling.keys():
		_falling[id] -= delta
		if _falling[id] <= 0.0:
			_falling.erase(id)
			_state[id] = "down"
			(_nodes[id] as Node3D).visible = false


func _process(delta: float) -> void:
	advance(delta)


func guard_count() -> int:
	return _nodes.size()


## Whether the guard is drawn (a fallen guard is drawn until its fall is over).
func is_shown(guard_id: int) -> bool:
	return (_nodes[guard_id] as Node3D).visible


func position_of(guard_id: int) -> Vector3:
	return (_nodes[guard_id] as Node3D).position


## What the guard is doing: "idle", "strike", "fall" or "down".
func state_of(guard_id: int) -> String:
	return _state[guard_id]


## The clip the guard's model is playing ("" for the capsule).
func clip_of(guard_id: int) -> String:
	var player := StopMotion.player_of(_nodes[guard_id])
	return player.current_animation if player != null else ""


## The share of the guard's bar that is filled.
func health_fraction_of(guard_id: int) -> float:
	return _shares[guard_id]


## Turns the game's guard into a clip: strike while it holds a foe, idle otherwise; fall
## when it falls, rise when it is raised again.
func _follow(guard: Guard, node: Node3D) -> void:
	var was: String = _state[guard.id]
	var now := was
	if guard.alive:
		now = "strike" if guard.foe_id >= 0 else "idle"
		if was == "fall" or was == "down":
			_falling.erase(guard.id)
			node.visible = true
			_state[guard.id] = now
			_play(node, "rise")
			_queue(node, now)
			return
	elif was != "fall" and was != "down":
		now = "fall"
		_falling[guard.id] = FALL_SECONDS
	if now != was:
		_state[guard.id] = now
		_play(node, now)
	node.visible = guard.alive or _state[guard.id] == "fall"


func _play(node: Node3D, clip: String) -> void:
	var player := StopMotion.player_of(node)
	if player != null and player.has_animation(clip):
		player.clear_queue()
		player.play(clip)


func _queue(node: Node3D, clip: String) -> void:
	var player := StopMotion.player_of(node)
	if player != null and player.has_animation(clip):
		player.queue(clip)


func _make() -> Node3D:
	var root := Node3D.new()
	var packed := ModelLoader.scene(MODEL)
	var model := packed.instantiate() as Node3D if packed != null else null
	if model != null:
		model.name = "Model"
		model.scale *= UnitSize.DRAWN
		StopMotion.dress(model)
		StopMotion.cast_shadows(model, "")
		root.add_child(model)
		var player := StopMotion.player_of(model)
		if player != null:
			StopMotion.prepare(player, LOOPS)
	else:
		# the fallback when the model file is missing
		var body := MeshInstance3D.new()
		body.name = "Model"
		var capsule := CapsuleMesh.new()
		capsule.radius = BODY_RADIUS
		capsule.height = BODY_HEIGHT
		body.mesh = capsule
		body.position.y = BODY_HEIGHT / 2.0
		body.material_override = _flat(BODY_COLOUR)
		root.add_child(body)
	return root


func _flat(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
