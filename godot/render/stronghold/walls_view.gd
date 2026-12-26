## Every piece of wall in the valley, one block a cell, in a single draw.
class_name WallsView
extends MultiMeshInstance3D

## How tall a level 1 wall stands, and the dark stripe a piece loses its colour towards as it is
## hurt.
const HEIGHT := 0.8
const HURT := 0.45

## What the blocks were last placed for, and where they stand.
var _drawn := 0
var _rooms: Array[AABB] = []


func _init() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	box.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = box


## Places the blocks again when a piece went up, fell, grew or was hurt, or was chosen.
func sync(state: StrongholdState, chosen: Array[StrongholdBuilding]) -> void:
	var pieces: Array[StrongholdBuilding] = []
	var look := 0
	for site in state.sites:
		if site.type == &"wall":
			pieces.append(site)
			var seen := [look, site.id, site.level, site.hp, site.standing, chosen.has(site)]
			look = hash(seen)
	if look == _drawn:
		return
	_drawn = look
	if multimesh.instance_count < pieces.size():
		# room for as many again, so that a drawn line does not make new room for every piece
		multimesh.instance_count = pieces.size() * 2
	multimesh.visible_instance_count = pieces.size()
	_rooms.clear()
	for i in pieces.size():
		var room := room_of(pieces[i])
		_rooms.append(room)
		multimesh.set_instance_transform(
			i, Transform3D(Basis.from_scale(room.size), room.get_center())
		)
		var colour := GreyboxPalette.CHOSEN if chosen.has(pieces[i]) else GreyboxPalette.WALL
		var share := FoeBars.share(pieces[i].hp, pieces[i].max_hp)
		multimesh.set_instance_color(i, colour.darkened(HURT * (1.0 - share)))


## The room a piece takes, in the world.
static func room_of(piece: StrongholdBuilding) -> AABB:
	var middle := BoardSpace.point_to_world(piece.x, piece.y)
	var tall := BuildingsView.height_of(piece)
	return AABB(middle - Vector3(0.5, 0.0, 0.5), Vector3(1.0, tall, 1.0))
