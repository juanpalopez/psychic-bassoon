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
## The castle's keep over its walls, its roof, a house's roof, and where the castle shoots from.
const KEEP := 1.6
const KEEP_ROOF_HEIGHT := 1.2
const ROOF_HEIGHT := 0.7
const CASTLE_MUZZLE := 0.7
const FOLDED := 0.12
const WALL_THICK := 0.7

## Building id -> its node, and the look it was drawn for (`_look_of`).
var _nodes: Dictionary[int, Node3D] = {}
var _drawn: Dictionary[int, int] = {}
var _materials: Dictionary[Color, StandardMaterial3D] = {}


## Draws every building again whose level or standing changed, or that was chosen, and takes away
## the removed.
func sync(state: StrongholdState, chosen: StrongholdBuilding = null) -> void:
	var here: Dictionary[int, bool] = {}
	for site: StrongholdBuilding in [state.castle] + state.sites:
		here[site.id] = true
		_sync_one(state.map, site, chosen.id if chosen != null else -1)
	for id: int in _nodes.keys():
		if not here.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)
			_drawn.erase(id)


func fire(building_id: int, target: Vector3) -> void:
	var tower := _nodes[building_id].get_node_or_null("Built/Tower") as TowerView
	if tower != null:
		tower.fire(target)


## Where a shot leaves the castle or a tower.
func muzzle(site: StrongholdBuilding) -> Vector3:
	var at := BoardSpace.point_to_world(site.x, site.y)
	if site.type == &"castle":
		return at + Vector3.UP * height_of(site) * CASTLE_MUZZLE
	return at + Vector3.UP * height_of(site) * TowerLooks.for_type(site.type).muzzle_share


## How tall a building is drawn, in metres; a free site is flat.
static func height_of(site: StrongholdBuilding) -> float:
	var taller := 1.0 + TALLER * float(site.level - 1)
	var tall := 0.0
	match site.type:
		&"wall":
			tall = WALL_HEIGHT * taller
		&"house":
			tall = HOUSE_HEIGHT * taller + ROOF_HEIGHT
		&"castle":
			tall = CASTLE_HEIGHT * KEEP * taller + KEEP_ROOF_HEIGHT
		&"spoolGuard", &"thimbleMortar":
			tall = TowerView.height_of(site.level - 1, TowerLooks.for_type(site.type))
	return tall if site.standing else tall * FOLDED


func _sync_one(map: StrongholdMap, site: StrongholdBuilding, chosen_id: int) -> void:
	var look := _look_of(site, site.id == chosen_id)
	if _drawn.get(site.id, -1) == look:
		return
	_drawn[site.id] = look
	if _nodes.has(site.id):
		_nodes[site.id].queue_free()
	var node := Node3D.new()
	add_child(node)
	_nodes[site.id] = node
	var built := Node3D.new()
	built.name = "Built"
	node.add_child(built)
	var mat := GreyboxPalette.CHOSEN if site.id == chosen_id else GreyboxPalette.SITE
	var taller := 1.0 + TALLER * float(site.level - 1)
	match site.type:
		&"wall":
			var size := Vector3(1.0, WALL_HEIGHT * taller, WALL_THICK)
			if site.cells.size() > 1 and site.cells[1] - site.cells[0] > 1:
				size = Vector3(WALL_THICK, size.y, 1.0)  # its cells stand in one column
			for cell in site.cells:
				_block(built, _middle(map.cell_at(cell)), size)
		&"house":
			_house(built, site, taller)
		&"castle":
			_castle(built, site, taller)
		&"spoolGuard", &"thimbleMortar":
			_tower(built, site)
	if site.type == &"" or site.id == chosen_id:
		for cell in site.cells:
			var at := _middle(map.cell_at(cell))
			_block(node, at, Vector3(0.92, MAT_HEIGHT, 0.92), mat)
	if site.level > 0 and not site.standing:
		built.scale.y = FOLDED


## One number for everything that changes how a building is drawn.
static func _look_of(site: StrongholdBuilding, chosen: bool) -> int:
	return hash(site.type) * 16 + site.level * 4 + int(site.standing) * 2 + int(chosen)


func _middle(cell: Vector2i) -> Vector3:
	return BoardSpace.point_to_world(cell.x + 0.5, cell.y + 0.5)


func _house(node: Node3D, site: StrongholdBuilding, taller: float) -> void:
	var at := BoardSpace.point_to_world(site.x, site.y)
	var tall := HOUSE_HEIGHT * taller
	_block(node, at, Vector3(1.4, tall, 1.2), GreyboxPalette.HOUSE)
	_roof(node, at + Vector3.UP * tall, Vector3(1.7, ROOF_HEIGHT, 1.5), GreyboxPalette.ROOF)


func _castle(node: Node3D, site: StrongholdBuilding, taller: float) -> void:
	var at := BoardSpace.point_to_world(site.x, site.y)
	var tall := CASTLE_HEIGHT * taller
	_block(node, at, Vector3(2.4, tall, 2.4), GreyboxPalette.CASTLE)
	_block(node, at, Vector3(1.3, tall * KEEP, 1.3), GreyboxPalette.CASTLE)
	var keep_roof := Vector3(1.6, KEEP_ROOF_HEIGHT, 1.6)
	_roof(node, at + Vector3.UP * tall * KEEP, keep_roof, GreyboxPalette.CASTLE_ROOF)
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
