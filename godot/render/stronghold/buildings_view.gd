## What stands in the valley: plain blocks for the castle, walls and houses, today's models for the
## towers, and a pale mat on each free site. A fallen building lies flat until the morning.
class_name BuildingsView
extends Node3D

const TOWER_SCENE := preload("res://render/tower_view.tscn")
const MAT_HEIGHT := 0.05
## How tall a level 1 block stands, and how much taller each level makes it.
const WALL_HEIGHT := 0.8
const HOUSE_HEIGHT := 0.8
const CASTLE_HEIGHT := 1.6
const TALLER := 0.25
const FOLDED := 0.12

## Building id -> its node, and what it was built for (`_sign`).
var _nodes: Dictionary[int, Node3D] = {}
var _signs: Dictionary[int, String] = {}
var _materials: Dictionary[Color, StandardMaterial3D] = {}


## Draws every building again whose type, level or standing changed, or that was chosen.
func sync(state: StrongholdState, chosen_id: int = -1) -> void:
	_sync_one(state.map, state.castle, chosen_id)
	for site in state.sites:
		_sync_one(state.map, site, chosen_id)


func fire(building_id: int, target: Vector3) -> void:
	var tower := _nodes[building_id].get_node_or_null("Tower") as TowerView
	if tower != null:
		tower.fire(target)


## Where a shot leaves the castle or a tower.
func muzzle(site: StrongholdBuilding) -> Vector3:
	var at := BoardSpace.point_to_world(site.x, site.y)
	if site.type == &"castle":
		return at + Vector3.UP * CASTLE_HEIGHT * (1.0 + TALLER * float(site.level - 1)) * 1.6
	var look := TowerLooks.for_type(site.type)
	return at + Vector3.UP * TowerView.height_of(site.level - 1, look) * look.muzzle_share


func _sync_one(map: StrongholdMap, site: StrongholdBuilding, chosen_id: int) -> void:
	var sign := "%s %d %s %s" % [site.type, site.level, site.standing, site.id == chosen_id]
	if _signs.get(site.id, "") == sign:
		return
	_signs[site.id] = sign
	if _nodes.has(site.id):
		_nodes[site.id].queue_free()
	var node := Node3D.new()
	add_child(node)
	_nodes[site.id] = node
	var mat := GreyboxPalette.CHOSEN if site.id == chosen_id else GreyboxPalette.SITE
	var taller := 1.0 + TALLER * float(site.level - 1)
	match site.type:
		&"wall":
			for cell in site.cells:
				_block(node, _middle(map.cell_at(cell)), Vector3(1.0, WALL_HEIGHT * taller, 0.7))
		&"house":
			_house(node, site, taller)
		&"castle":
			_castle(node, site, taller)
		&"spoolGuard", &"thimbleMortar":
			_tower(node, site)
	if site.type == &"" or site.id == chosen_id:
		for cell in site.cells:
			var at := _middle(map.cell_at(cell))
			_block(node, at, Vector3(0.92, MAT_HEIGHT, 0.92), mat)
	elif not site.standing:
		node.scale.y = FOLDED


func _middle(cell: Vector2i) -> Vector3:
	return BoardSpace.point_to_world(cell.x + 0.5, cell.y + 0.5)


func _house(node: Node3D, site: StrongholdBuilding, taller: float) -> void:
	var at := BoardSpace.point_to_world(site.x, site.y)
	var tall := HOUSE_HEIGHT * taller
	_block(node, at, Vector3(1.4, tall, 1.2), GreyboxPalette.HOUSE)
	_roof(node, at + Vector3.UP * tall, Vector3(1.7, 0.7, 1.5), GreyboxPalette.ROOF)


func _castle(node: Node3D, site: StrongholdBuilding, taller: float) -> void:
	var at := BoardSpace.point_to_world(site.x, site.y)
	var tall := CASTLE_HEIGHT * taller
	_block(node, at, Vector3(2.4, tall, 2.4), GreyboxPalette.CASTLE)
	_block(node, at, Vector3(1.3, tall * 1.6, 1.3), GreyboxPalette.CASTLE)
	_roof(node, at + Vector3.UP * tall * 1.6, Vector3(1.6, 1.2, 1.6), GreyboxPalette.CASTLE_ROOF)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var foot := at + Vector3(corner.x, 0.0, corner.y) * 1.2
		_block(node, foot, Vector3(0.8, tall * 1.2, 0.8), GreyboxPalette.CASTLE)
		_roof(node, foot + Vector3.UP * tall * 1.2, Vector3.ONE, GreyboxPalette.CASTLE_ROOF)


func _tower(node: Node3D, site: StrongholdBuilding) -> void:
	var tower := Tower.new()
	tower.id = site.id
	tower.type = site.type
	tower.level = site.level - 1
	# a tower view stands on the middle of a 2x2 block, named by its first cell
	tower.col = int(site.x) - 1
	tower.row = int(site.y) - 1
	var view := TOWER_SCENE.instantiate() as TowerView
	view.name = "Tower"
	node.add_child(view)
	view.setup(tower, TowerLooks.for_type(tower.type), 0.0, 2)


func _block(
	node: Node3D, foot: Vector3, size: Vector3, colour: Color = GreyboxPalette.WALL
) -> void:
	var box := BoxMesh.new()
	box.size = size
	_add(node, box, foot + Vector3.UP * size.y / 2.0, colour)


func _roof(node: Node3D, foot: Vector3, size: Vector3, colour: Color) -> void:
	var prism := PrismMesh.new()
	prism.size = size
	_add(node, prism, foot + Vector3.UP * size.y / 2.0, colour)


func _add(node: Node3D, mesh: Mesh, at: Vector3, colour: Color) -> void:
	if not _materials.has(colour):
		var material := StandardMaterial3D.new()
		material.albedo_color = colour
		material.roughness = 1.0
		_materials[colour] = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _materials[colour]
	part.position = at
	node.add_child(part)
