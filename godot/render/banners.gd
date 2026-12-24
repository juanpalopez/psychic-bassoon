## Purple crown banners hung on the cliffs that face the camera (#621), a few to a map, well
## apart. They are chosen from the map's cells and seed only (`CellHash`).
class_name Banners
extends MultiMeshInstance3D

const MODEL := "res://assets/models/terrain/banner.glb"
## The cliffs that show their face to the camera: the way down from the terrace, in cells.
const FACES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0)]
## The least drop that has room for a banner (terrace levels), and a banner's height (metres).
const LEAST_DROP := 2
const TALL := 1.6
## How far apart banners hang, how far past the board, and at most how many.
const APART := 7.0
const PAST := 3
const MOST := 8
## The bar hangs this far under the lip (metres), and this far out from the cell's edge (cells),
## clear of the folded rock.
const UNDER_LIP := 0.02
## A banner ends this far over the ground at its foot (metres): on a low cliff it is shorter.
const CLEAR := 0.03
const OUT := 0.16
const SALT := 331


## Where a banner hangs: the terrace cell over it and the way down from it.
class Spot:
	extends RefCounted
	var cell := Vector2i.ZERO
	var down := Vector2i.ZERO


func build(field: TerrainField) -> void:
	var mesh := PaperLook.dress(ModelLoader.mesh(MODEL))
	if mesh == null:
		return
	var spots := choose(field)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = spots.size()
	for k in spots.size():
		multimesh.set_instance_transform(k, hang(field, spots[k]))


## The cliffs that get a banner, in a seeded order.
static func choose(field: TerrainField) -> Array[Spot]:
	var map := field.map
	var able: Array[Spot] = []
	var sockets := _socket_cells(map)
	for row in range(-PAST, map.rows + PAST):
		for col in range(-PAST, map.cols + PAST):
			for down in FACES:
				if _fits(field, Vector2i(col, row), down, sockets):
					var spot := Spot.new()
					spot.cell = Vector2i(col, row)
					spot.down = down
					able.append(spot)
	able.sort_custom(func(a: Spot, b: Spot) -> bool: return _draw(a, map.seed) < _draw(b, map.seed))
	var chosen: Array[Spot] = []
	for spot in able:
		var clear := chosen.all(
			func(other: Spot) -> bool: return Vector2(other.cell - spot.cell).length() >= APART
		)
		if clear and chosen.size() < MOST:
			chosen.append(spot)
	return chosen


## How a banner stands at a spot: just out from the middle of the cliff, under its lip.
static func hang(field: TerrainField, spot: Spot) -> Transform3D:
	var at := Vector2(spot.cell) + Vector2(0.5, 0.5) + Vector2(spot.down) * (0.5 + OUT)
	var place := BoardSpace.point_to_world(at.x, at.y)
	place.y = field.top_at(spot.cell) - UNDER_LIP
	var turn := atan2(float(spot.down.x), float(spot.down.y))
	var tall := minf(TALL, place.y - _ground(field, spot) - CLEAR)
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * tall), place)


## The highest ground at the foot of a spot's three cells.
static func _ground(field: TerrainField, spot: Spot) -> float:
	var side := Vector2i(spot.down.y, spot.down.x)
	var high := -INF
	for k in range(-1, 2):
		high = maxf(high, field.surface_height(spot.cell + side * k + spot.down))
	return high


## Every cell of every socket block, as a set.
static func _socket_cells(map: GameMap) -> Dictionary:
	var cells := {}
	for anchor in map.sockets:
		for row in map.footprint:
			for col in map.footprint:
				cells[anchor + Vector2i(col, row)] = true
	return cells


## A straight cliff three cells wide, with room below it and no road, river or socket at its foot.
static func _fits(field: TerrainField, cell: Vector2i, down: Vector2i, sockets: Dictionary) -> bool:
	var side := Vector2i(down.y, down.x)
	var level := field.level_at(cell)
	for k in range(-1, 2):
		var top := cell + side * k
		var foot := top + down
		if field.level_at(top) != level or level - field.level_at(foot) < LEAST_DROP:
			return false
		if field.is_gorge(foot) or sockets.has(foot):
			return false
		if field.map.in_bounds(foot) and field.map.tiles[foot.y][foot.x] == GameMap.Tile.ROAD:
			return false
	return true


static func _draw(spot: Spot, map_seed: int) -> float:
	return CellHash.of(spot.cell.x, spot.cell.y, map_seed, SALT + spot.down.x)
