## The foes on the board: one MultiMesh per foe type (capsules sized by the foe's
## radius, coloured by type and darker as hp falls), never a node per foe.
##
## The sim ticks at 30 Hz and the screen draws more often, so the view keeps each
## foe's previous position and blends to the current one by `alpha`, the share of
## a tick that has passed since the last one. It only reads the game's foes.
class_name FoesView
extends Node3D

const FOES := preload("res://content/foes.gd")
## Instances reserved per type; more foes in view than this are not drawn.
const MAX_PER_TYPE := 160
## Capsule dimensions at scale 1 (the foe's radius scales it).
const CAPSULE_RADIUS := 0.5
const CAPSULE_HEIGHT := 1.6
## Where the road surface is, so a foe stands on it.
## Feet stand on the lane.
const GROUND := Board.ROAD_HEIGHT
## How much darker a foe at 0 hp is drawn.
const HURT_DARKEN := 0.6
const COLOURS := {
	"scrapGoblin": Color("c9b88a"),
	"corrugatedOrc": Color("b5834a"),
	"cardboardGolem": Color("8a6a43"),
	"inkShaman": Color("5b5a8a"),
	"razorMoth": Color("d9c7e0"),
}
const FALLBACK_COLOUR := Color("cccccc")
## The foes drawn with a model from `godot/assets/models/enemies` instead of a capsule
## (the owner's models): its file and how tall it stands, in cells. A model is
## scaled to that height times `UnitSize.DRAWN` with its feet on the road, faces +Z at yaw 0
## and wears the painted paper of `PaperLook` in its colour map or its materials' colours
## (the instance colour multiplies it, so the foe is darkened as it is hurt); a missing file
## leaves the capsule. A foe with clips also has its `stride`, the cells one round of its walk
## was keyed for (its speed on the game board times the seconds of the clip), so its feet do
## not slide. A flyer has `fly`, how far its lowest point is over the road; one with clips is drawn
## as `FlyerDraw` says. A model with clips may name a `contrast` for its paint (1 leaves it).
const MODELS := {
	"scrapGoblin":
	{"path": "res://assets/models/enemies/scrap_goblin.glb", "height": 0.8, "stride": 0.53},
	"corrugatedOrc":
	{"path": "res://assets/models/enemies/corrugated_orc.glb", "height": 1.2, "stride": 0.57},
	"cardboardGolem": {"path": "res://assets/models/enemies/cardboard_golem.glb", "height": 2.0},
	"inkShaman": {"path": "res://assets/models/enemies/ink_shaman.glb", "height": 1.33},
	"razorMoth":
	{
		"path": "res://assets/models/enemies/razor_moth.glb",
		"height": 0.49,
		"fly": 1.05,
		"stride": 0.917,
		"contrast": 1.2,
	},
}
## A foe that has not moved yet faces along the road, towards +x.
const DEFAULT_YAW := PI / 2.0

## How much of the way to a new heading a foe turns each tick (a corner takes a few ticks).
const HEADING_EASE := 0.2
## The `stride` of a model that names none, and how far apart in the walk two neighbours are.
const STRIDE := 0.8
const PHASE_APART := 0.37
## Where in the attack clip the blade lands, as a share of the clip.
const STRIKE_AT := 0.5
## Seconds a fallen foe lies there after its death clip.
const LIE_SECONDS := 0.3
## The clips reach past the rest pose by up to this much (metres), for the culling.
const CLIP_MARGIN := 1.0

## The flyers' shadows and the ground they rise over and land on.
var flyers := FlyerDraw.new(MAX_PER_TYPE)
## Whether foes are moved by their `FoeSpread` offset (tests turn it off to read sim points).
var spread_enabled := true
## The camera's planes: a foe neither seen nor casting a shadow into view takes no instance.
## Empty draws them all.
var frustum: Array[Plane] = []
## How much of the way to where it walks a foe turns in one call of `update`; less than 1 keeps a
## shoved crowd from twitching.
var turn_share := 1.0
## How far the hero is drawn from where the game has it (world x and z), for the foes it holds.
var hero_offset := Vector2.ZERO
## The yaw of each foe turned from its walk, while it is held and until it has turned back.
var _looks := {}
## Where each foe was last drawn, by id.
var _spots := {}
# the point half way up each of them, where a shot ends
var _middles := {}
## foe id -> the frame its spot is of. Entries are kept, so a frame allocates nothing.
var _spot_frames := {}

var _multimeshes := {}
var _tick_seen := -1
var _previous := {}
var _current := {}
var _used := {}
# what was last written to each type's MultiMesh, kept so a headless test can
# read it back (the dummy renderer does not store instance data)
var _drawn_positions := {}
var _drawn_scales := {}
var _drawn_colours := {}
var _drawn_rows := {}
var _frame := 0
## Per model type: its mesh, the scale that makes it its height and the height of its
## lowest point above the origin, so that it can stand on the road.
var _models := {}
## The way each foe last walked (radians about the vertical axis), by foe id.
var _yaws := {}
var _drawn_yaws := {}
var _drawn_bases := {}
# the up axis of each instance as written, the camera's lean included
var _drawn_ups := {}
## The way each foe last walked as a unit vector in world x/z, by foe id, for its spread.
var _headings := {}
## Per foe type with clips: its `FoeClips`.
var _clips := {}
## How each foe with clips last stood (`type`, `at`, `yaw`, `colour`, `middle`, `top`, `frame`),
## in view or not, by id, and the ones that fell: the same plus `age`, the game seconds since.
var _standing := {}
var _dying: Array[Dictionary] = []
# how many of each type's drawn instances are fallen foes
var _fallen_drawn := {}
var _flinch := FoeFlinch.new()
## The health bars over the hurt foes (one MultiMesh for all of them).
var _bars: FoeBars


func _init(models: Dictionary = MODELS) -> void:
	for type in FOES.FOE_IDS:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		# a flying foe hovers, so its looks leave out the darkening at the foot
		var grounded: bool = not FOES.DEFS[type].get("flying", false)
		var clips: FoeClips = FoeClips.from_file(models[type].path) if models.has(type) else null
		var mesh := (
			PaperLook.dress_mapped(ModelLoader.mesh(models[type].path), grounded)
			if models.has(type) and clips == null
			else null
		)
		if clips != null:
			_clips[type] = clips
			mesh = clips.mesh
			multimesh.use_custom_data = true
			var paint := mesh.surface_get_material(0) as ShaderMaterial
			paint.set_shader_parameter("contrast", float(models[type].get("contrast", 1.0)))
			if not grounded:
				paint.set_shader_parameter("ground_contact", 0.0)
		if mesh != null:
			var box := mesh.get_aabb()
			var scale := float(models[type].height) * UnitSize.DRAWN / box.size.y
			_models[type] = {
				"mesh": mesh,
				"scale": scale,
				"foot": -box.position.y * scale,
				"height": float(models[type].height) * UnitSize.DRAWN,
				# from half way up to the farthest corner, however the model is turned
				"reach": (box.size / 2.0 + box.get_center().abs()).length() * scale + CLIP_MARGIN,
				"stride": float(models[type].get("stride", STRIDE)),
				"fly": float(models[type].get("fly", 0.0)),
				# half the wings' span, and the height in the model that it leans about
				"half": maxf(box.size.x, box.size.z) / 2.0 * scale,
				"middle": box.get_center().y,
			}
			multimesh.mesh = mesh
			if _flies(type):
				_models[type]["rest"] = clips.end_centre("die")
		else:
			var capsule := CapsuleMesh.new()
			capsule.radius = CAPSULE_RADIUS
			capsule.height = CAPSULE_HEIGHT
			multimesh.mesh = capsule
		multimesh.instance_count = MAX_PER_TYPE
		multimesh.visible_instance_count = 0
		var instance := MultiMeshInstance3D.new()
		instance.name = type
		instance.multimesh = multimesh
		instance.extra_cull_margin = CLIP_MARGIN if clips != null else 0.0
		if mesh == null:
			var material := StandardMaterial3D.new()
			material.vertex_color_use_as_albedo = true
			instance.material_override = material
		add_child(instance)
		_multimeshes[type] = multimesh
		_used[type] = 0
		# plain Arrays: a Packed array inside a Dictionary is copied on write
		_drawn_positions[type] = _filled(Vector3.ZERO)
		_drawn_scales[type] = _filled(0.0)
		_drawn_colours[type] = _filled(Color.WHITE)
		_drawn_rows[type] = _filled(-1)
		_drawn_yaws[type] = _filled(0.0)
		_drawn_bases[type] = _filled(Basis.IDENTITY)
		_drawn_ups[type] = _filled(Vector3.UP)
	_bars = FoeBars.new()
	add_child(_bars)
	add_child(flyers)


## A list of `MAX_PER_TYPE` copies of `value`.
func _filled(value: Variant) -> Array:
	var out := []
	out.resize(MAX_PER_TYPE)
	out.fill(value)
	return out


## Whether a foe type is drawn with a model (and not the capsule).
func uses_model(type: String) -> bool:
	return _models.has(type)


## The mesh a foe type is drawn with.
func mesh_of(type: String) -> Mesh:
	return (_multimeshes[type] as MultiMesh).mesh


## The way instance `index` of a model type faces (radians about the vertical axis).
func drawn_yaw(type: String, index: int) -> float:
	return _drawn_yaws[type][index]


## How far back instance `index` of a model type leans from a blow (radians).
func drawn_tilt(type: String, index: int) -> float:
	return FoeFlinch.tilt_of(_drawn_bases[type][index])


## The way the top of instance `index` points as drawn, the camera's lean included.
func drawn_up(type: String, index: int) -> Vector3:
	return _drawn_ups[type][index]


## How many health bars are drawn.
func bar_count() -> int:
	return _bars.bar_count()


## How many living foes of this type are drawn right now: those out of view are not
## counted (the fallen are `dying_count`).
func visible_count(type: String) -> int:
	if not _multimeshes.has(type):
		return 0
	return (_multimeshes[type] as MultiMesh).visible_instance_count - _fallen_drawn.get(type, 0)


## Where instance `index` of a type was last drawn (world position).
func drawn_position(type: String, index: int) -> Vector3:
	return _drawn_positions[type][index]


## The uniform scale of instance `index` of a type.
func drawn_scale(type: String, index: int) -> float:
	return _drawn_scales[type][index]


## The colour of instance `index` of a type.
func drawn_colour(type: String, index: int) -> Color:
	return _drawn_colours[type][index]


## The pose (a texture row) of instance `index` of a type with clips.
func drawn_row(type: String, index: int) -> int:
	return _drawn_rows[type][index]


## Forgets the previous positions (a new game starts: ids are used again).
func reset() -> void:
	_tick_seen = -1
	_previous.clear()
	_current.clear()
	_yaws.clear()
	_looks.clear()
	_spots.clear()
	_middles.clear()
	_spot_frames.clear()
	_headings.clear()
	_standing.clear()
	_dying.clear()
	_fallen_drawn.clear()
	flyers.begin()
	flyers.finish()
	_flinch.reset()
	_bars.begin()
	_bars.finish()
	for type in _multimeshes:
		(_multimeshes[type] as MultiMesh).visible_instance_count = 0


## Eases each walking foe's heading towards the way it walked this tick, and forgets the
## foes no longer `drawn`. A foe at a road corner turns its heading over several ticks, so its
## spread offset glides round the corner instead of jumping across the road.
func _ease_headings(game: GameState, drawn: Array[Foe]) -> void:
	var alive := {}
	for foe in drawn:
		alive[foe.id] = true
	for foe in game.foes:
		var walked: Vector2 = _current[foe.id] - _previous[foe.id]
		if walked.length_squared() <= 1e-9:
			continue
		var raw := walked.normalized()
		if not _headings.has(foe.id):
			_headings[foe.id] = raw
			continue
		var old: Vector2 = _headings[foe.id]
		# easing between opposite ways collapses back to the old one, so a reversal takes the
		# new way at once (the sim's roads do not reverse; a knock-back could)
		if old.dot(raw) < -0.5:
			_headings[foe.id] = raw
		else:
			_headings[foe.id] = old.lerp(raw, HEADING_EASE).normalized()
	for id in _headings.keys():
		if not alive.has(id):
			_headings.erase(id)
	_flinch.keep(alive)
	if _spots.size() > alive.size():
		for id in _spots.keys():
			if not alive.has(id):
				_spots.erase(id)
				_middles.erase(id)
				_spot_frames.erase(id)
	for id in _yaws.keys():
		if not alive.has(id):
			_yaws.erase(id)
	# only the foes turned from their walk, so few
	if not _looks.is_empty():
		for id in _looks.keys():
			if not alive.has(id):
				_looks.erase(id)


## Where the foe was last drawn (world), or `Vector3.INF` when it has not been.
func drawn_at(foe_id: int) -> Vector3:
	return _spots[foe_id] if _spot_frames.get(foe_id, -1) == _frame else Vector3.INF


## Where a shot or beam ends on the foe: half way up it as it was last drawn (in its place
## in the crowd, a flyer over the road), or `Vector3.INF` when it has not been drawn.
func hit_at(foe_id: int) -> Vector3:
	return _middles[foe_id] if _spot_frames.get(foe_id, -1) == _frame else Vector3.INF


## `hit_at` for a foe of `type` that was never drawn, at its sim position: the same height,
## without its place in the crowd, which only a draw decides. `Vector3.INF` without a model.
func hit_undrawn(type: String, sim_x: float, sim_y: float) -> Vector3:
	if not _models.has(type):
		return Vector3.INF
	var model: Dictionary = _models[type]
	var at := BoardSpace.point_to_world(sim_x, sim_y)
	return Vector3(at.x, GROUND + float(model.fly) + float(model.height) / 2.0, at.z)


## Turns each held foe towards its holder (a chasing one to the hero), and each released one
## back to the way it walks, `share` of the way. A foe that died keeps its look: only living
## foes turn. The spread heading is not touched.
func _turn_to_holders(game: GameState, share: float) -> void:
	for foe in game.foes:
		var held := foe.engaged_guard_id != -1 or FoeFacing.chases_hero(game, foe)
		if not foe.alive or not (held or _looks.has(foe.id)):
			continue
		var walked: Vector2 = _current[foe.id] - _previous[foe.id]
		var road: float = _yaws.get(foe.id, DEFAULT_YAW)
		if walked.length_squared() > 1e-9:
			road = atan2(walked.x, walked.y)
		var spot := drawn_at(foe.id)
		var yaw := FoeFacing.next_yaw(
			_looks.get(foe.id, road),
			road,
			held,
			Vector2(spot.x, spot.z),
			FoeFacing.holder_point(game, foe, hero_offset),
			share
		)
		if not held and absf(angle_difference(yaw, road)) < FoeFacing.SETTLED:
			_looks.erase(foe.id)
		else:
			_looks[foe.id] = yaw


## A foe that got through to the Heartstone is gone without a fall.
func forget(foe_id: int) -> void:
	_standing.erase(foe_id)
	_flinch.forget(foe_id)


## How many fallen foes are playing their death clip.
func dying_count() -> int:
	return _dying.size()


## The texture row that poses `foe`: it strikes in step with its blows while it is held, and
## walks by the distance it has covered (so a slowed foe steps slower and a frozen one stops).
func _pose_row(clips: FoeClips, foe: Foe, stride: float) -> int:
	if foe.engaged_guard_id != -1 and foe.attack_interval > 0.0:
		var waited := 1.0 - clampf(foe.attack_cooldown / foe.attack_interval, 0.0, 1.0)
		return clips.row("attack", (STRIKE_AT + waited) * clips.seconds("attack"), true)
	var rounds := foe.distance / stride + foe.id * PHASE_APART
	return clips.row("walk", rounds * clips.seconds("walk"), true)


## The seconds after it is struck that a fallen foe is no longer drawn.
func _gone_after(type: String) -> float:
	var lain: float = _clips[type].seconds("die") + LIE_SECONDS
	return lain + (FlyerDraw.FOLD_SECONDS if _flies(type) else 0.0)


## Draws the fallen: a foe with clips that was drawn last time and not in this frame fell.
func _draw_dying(game_seconds: float) -> void:
	for i in range(_dying.size() - 1, -1, -1):
		_dying[i].age += game_seconds
		if _dying[i].age >= _gone_after(_dying[i].type):
			_dying.remove_at(i)
	for id: int in _standing.keys():
		if _standing[id].frame != _frame:
			_dying.append(_standing[id])
			_standing.erase(id)
	_fallen_drawn.clear()
	for fallen in _dying:
		var scale: float = _models[fallen.type].scale
		var basis := Basis(Vector3.UP, fallen.yaw).scaled(Vector3.ONE * scale)
		var lies := Transform3D(basis, fallen.at)
		var middle: Vector3 = fallen.middle
		var top: float = fallen.top
		if _flies(fallen.type):
			# a flyer comes down from where it was: it is culled where it is now
			lies = _fallen_flyer(fallen, basis)
			middle = _fallen_middle(fallen, lies)
			top = _sun_top(middle, middle.y + float(_models[fallen.type].height))
		var index: int = _used[fallen.type]
		var reach: float = _models[fallen.type].reach
		if index >= MAX_PER_TYPE or not FoeCull.touches(frustum, middle, top, reach):
			continue
		_used[fallen.type] = index + 1
		_fallen_drawn[fallen.type] = _fallen_drawn.get(fallen.type, 0) + 1
		var multimesh: MultiMesh = _multimeshes[fallen.type]
		_place(fallen.type, index, lies)
		_drawn_positions[fallen.type][index] = lies.origin
		_drawn_scales[fallen.type][index] = lies.basis.get_scale().x
		multimesh.set_instance_color(index, fallen.colour)
		var row: int = _clips[fallen.type].row("die", fallen.age, false)
		_drawn_rows[fallen.type][index] = row
		multimesh.set_instance_custom_data(index, Color(row, 0.0, 0.0))


## Whether a type is drawn as a flyer that moves: it has a `fly` height and clips.
func _flies(type: String) -> bool:
	return _clips.has(type) and _models[type].fly > 0.0


## The height the sun's shadow of a flyer is thrown from, for the culling: ground below the
## road's height, as the river, lengthens it.
func _sun_top(at: Vector3, head: float) -> float:
	return head - minf(flyers.ground_at(at), 0.0)


## The middle of a fallen flyer's body, for the culling: from where it flew down to the ground
## as it falls. Its instance's origin stays high: the death clip is what lays the body down.
func _fallen_middle(fallen: Dictionary, lies: Transform3D) -> Vector3:
	var fall: float = _clips[fallen.type].seconds("die") * FlyerDraw.LAND_SHARE
	var share := smoothstep(0.0, fall, fallen.age)
	# its death clip carries the body away from the foe's point
	var body: Vector3 = lies * _models[fallen.type].rest
	var height := lerpf(fallen.middle.y, flyers.ground_at(body), share)
	return Vector3(body.x, height, body.z)


## Where a fallen flyer is drawn: down to the ground under it as its death clip falls, losing
## its lean on the way so that it comes to rest flat, and at the end folding away.
func _fallen_flyer(fallen: Dictionary, basis: Basis) -> Transform3D:
	var model: Dictionary = _models[fallen.type]
	var at: Vector3 = fallen.at
	var fall: float = _clips[fallen.type].seconds("die") * FlyerDraw.LAND_SHARE
	var ground := flyers.ground_at(at + basis * model.rest)
	at.y += FlyerDraw.landing_drop(ground, fallen.age, fall, fallen.raised)
	if fallen.age < fall * FlyerDraw.SHADOW_SHARE_OF_FALL:
		flyers.shade(at, model.half)
	var lean := FlyerDraw.LEAN * (1.0 - smoothstep(0.0, fall, fallen.age))
	var toward := FlyerDraw.toward_camera(self)
	var lies := FlyerDraw.leaned_to_camera(basis, at, model.middle, toward, lean)
	var share := FlyerDraw.fold_share(fallen.age, _gone_after(fallen.type))
	return FlyerDraw.folded(lies, model.rest, share)


## Writes where an instance is drawn, and keeps its basis to read back.
func _place(type: String, index: int, at: Transform3D) -> void:
	(_multimeshes[type] as MultiMesh).set_instance_transform(index, at)
	_drawn_bases[type][index] = at.basis
	_drawn_ups[type][index] = at.basis.y.normalized()


## Draws the foes of `game`. `alpha` is how far we are from the last tick to the
## next, 0 to 1. With a `hold`, a foe shows the health it had until the shot that hit it
## lands, and a killed foe stands where it fell until then. `game_seconds` is the game time
## since the last call: the fallen lie by it, also once a won game ticks no more.
func update(game: GameState, alpha: float, hold: HitHold = null, game_seconds: float = 0.0) -> void:
	if hold != null:
		hold.observe(game)
	var drawn: Array[Foe] = game.foes if hold == null else hold.drawn_foes(game)
	if game.tick_count != _tick_seen:
		var ticks := 1 if _tick_seen < 0 else game.tick_count - _tick_seen
		_tick_seen = game.tick_count
		var next := {}
		for foe in game.foes:
			next[foe.id] = Vector2(foe.x, foe.y)
		var before := {}
		for foe in game.foes:
			before[foe.id] = _current.get(foe.id, next[foe.id])
		_previous = before
		_current = next
		_ease_headings(game, drawn)
		_turn_to_holders(game, FoeFacing.eased(HEADING_EASE, ticks))
	var blend := clampf(alpha, 0.0, 1.0)
	for type in _used:
		_used[type] = 0
	_frame += 1
	_bars.begin()
	flyers.begin()
	var toward := FlyerDraw.toward_camera(self)
	for foe in drawn:
		var multimesh: MultiMesh = _multimeshes.get(foe.type)
		if multimesh == null:
			continue
		var from: Vector2 = _previous.get(foe.id, Vector2(foe.x, foe.y))
		var to: Vector2 = _current.get(foe.id, Vector2(foe.x, foe.y))
		var at := from.lerp(to, blend)
		var position := BoardSpace.point_to_world(at.x, at.y)
		var walked := to - from
		var lift := 0.0
		# how far over its clips' own height a flyer is drawn
		var raised := 0.0
		if spread_enabled:
			var spread := FoeSpread.offset(
				foe.id,
				_headings.get(foe.id, Vector2.RIGHT),
				foe.flying,
				FoeSpread.LANE if game.map == null else FoeSpread.lane_for(game.map.road_width)
			)
			position.x += spread.x
			position.z += spread.z
			lift = spread.y
		var scale := foe.radius / CAPSULE_RADIUS
		var basis := Basis.from_scale(Vector3(scale, scale, scale))
		position.y = GROUND + lift + CAPSULE_HEIGHT * scale / 2.0
		var base_y := GROUND + lift
		var head_y := base_y + CAPSULE_HEIGHT * scale
		var yaw := 0.0
		var reach := CAPSULE_HEIGHT * scale / 2.0 + CLIP_MARGIN
		if _models.has(foe.type):
			var model: Dictionary = _models[foe.type]
			if walked.length_squared() > 1e-9:
				var towards := atan2(walked.x, walked.y)
				_yaws[foe.id] = lerp_angle(_yaws.get(foe.id, towards), towards, turn_share)
			yaw = _looks.get(foe.id, _yaws.get(foe.id, DEFAULT_YAW))
			scale = model.scale
			basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(scale, scale, scale))
			position.y = GROUND + lift + float(model.fly) + float(model.foot)
			base_y += float(model.fly)
			head_y = base_y + float(model.height)
			reach = model.reach
			if _flies(foe.type):
				var over := flyers.raise_at(position, model.fly + lift, model.half)
				position.y += over
				base_y += over
				head_y += over
				raised = lift + over
		var middle := Vector3(position.x, (base_y + head_y) / 2.0, position.z)
		_spots[foe.id] = position
		_middles[foe.id] = middle
		_spot_frames[foe.id] = _frame
		var hp := foe.hp if hold == null else hold.shown_hp(foe)
		# only foes with clips react, and none is left leaning on the board of an ended game
		if _clips.has(foe.type):
			var share := _flinch.lean(foe.id, hp, game.tick_count)
			if not (game.over or game.won):
				basis = FoeFlinch.leaned(basis, share)
		var standing := foe.alive or (hold != null and hold.is_ghost(foe.id))
		var health := FoeBars.share(hp, foe.max_hp)
		var base: Color = (
			Color.WHITE if _models.has(foe.type) else COLOURS.get(foe.type, FALLBACK_COLOUR)
		)
		var colour := base.darkened(HURT_DARKEN * (1.0 - health))
		if _clips.has(foe.type):
			var record: Dictionary = _standing.get_or_add(foe.id, {"type": foe.type, "age": 0.0})
			record.at = position
			record.yaw = yaw
			record.colour = colour
			record.middle = middle
			record.top = head_y
			record.raised = raised
			record.frame = _frame
		var top := head_y
		if _models.has(foe.type) and _flies(foe.type):
			# laid in view or not: it may be on screen when the flyer above it is not
			flyers.shade(position, _models[foe.type].half)
			top = _sun_top(position, head_y)
		var index: int = _used[foe.type]
		if index >= MAX_PER_TYPE or not FoeCull.touches(frustum, middle, top, reach):
			continue
		_used[foe.type] = index + 1
		var drawn_as := Transform3D(basis, position)
		if _models.has(foe.type) and _flies(foe.type):
			var model: Dictionary = _models[foe.type]
			drawn_as = FlyerDraw.leaned_to_camera(
				basis, position, model.middle, toward, FlyerDraw.LEAN
			)
		_place(foe.type, index, drawn_as)
		# the camera's lean is not the foe's own: its tilt is read without it
		_drawn_bases[foe.type][index] = basis
		multimesh.set_instance_color(index, colour)
		if _clips.has(foe.type):
			var row := _pose_row(_clips[foe.type], foe, _models[foe.type].stride)
			multimesh.set_instance_custom_data(index, Color(row, 0.0, 0.0))
			_drawn_rows[foe.type][index] = row
		_drawn_yaws[foe.type][index] = yaw
		_drawn_positions[foe.type][index] = position
		_drawn_scales[foe.type][index] = scale
		_drawn_colours[foe.type][index] = colour
		if FoeBars.is_shown(hp, foe.max_hp, standing):
			_bars.add(Vector3(position.x, head_y, position.z), health, foe.type)
	_bars.finish()
	_draw_dying(game_seconds)
	flyers.finish()
	for type in _multimeshes:
		(_multimeshes[type] as MultiMesh).visible_instance_count = _used[type]
