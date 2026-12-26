## The building the player is about to put up: a see-through block on the cells it would take,
## green where it fits and red where it does not, with a ring as far as it would shoot or care.
class_name PlacingView
extends Node3D

const RULES := preload("res://content/stronghold/rules.gd")
const HEIGHT := 0.35
const RING_WIDTH := 0.08

var _block := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _torus := TorusMesh.new()
var _paint := StandardMaterial3D.new()


func _init() -> void:
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_block.mesh = BoxMesh.new()
	_ring.mesh = _torus
	for part: MeshInstance3D in [_block, _ring]:
		part.material_override = _paint
		add_child(part)
	visible = false


## The first cell of a building of `type` that has `point` (in cells) in its middle.
static func cell_for(type: StringName, point: Vector2) -> Vector2i:
	var side: int = RULES.BUILDINGS[type].size
	return Vector2i((point - Vector2.ONE * float(side - 1) / 2.0).floor())


func show_at(state: StrongholdState, type: StringName, cell: Vector2i) -> void:
	visible = true
	var side := float(RULES.BUILDINGS[type].size)
	position = BoardSpace.point_to_world(cell.x + side / 2.0, cell.y + side / 2.0)
	_block.scale = Vector3(side, HEIGHT, side)
	_block.position.y = HEIGHT / 2.0
	var fits := (
		StrongholdBuildings.refusal_to_place(state, type, cell) == StrongholdEvent.Refusal.NONE
	)
	_paint.albedo_color = GreyboxPalette.FITS if fits else GreyboxPalette.BLOCKED
	var far: float = RULES.BUILDINGS[type].get("cares", [0.0])[0]
	if RULES.SHOOTERS.has(type):
		far = RULES.SHOOTERS[type].range[0]
	_ring.visible = far > 0.0
	if _ring.visible:
		_torus.outer_radius = far
		_torus.inner_radius = _torus.outer_radius - RING_WIDTH
