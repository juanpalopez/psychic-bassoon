## The open valley as plain blocks: flat ground coloured by area, cliffs that stand up, a river
## that lies low and bridges over it. One mesh, built once from the map.
class_name OpenGround
extends MeshInstance3D

const CLIFF_HEIGHT := 0.9
const RIVER_DEPTH := -0.35
## How much a cell's colour differs from its neighbour's, so that movement reads on flat ground.
const TINT := 0.05
## How far the forest carries on past the map, in cells.
const MARGIN := 40


static func height_of(kind: int) -> float:
	match kind:
		StrongholdMap.Ground.CLIFF:
			return CLIFF_HEIGHT
		StrongholdMap.Ground.RIVER:
			return RIVER_DEPTH
	return 0.0


static func colour_of(map: StrongholdMap, cell: Vector2i) -> Color:
	match map.ground[map.index(cell)]:
		StrongholdMap.Ground.CLIFF:
			return GreyboxPalette.CLIFF
		StrongholdMap.Ground.RIVER:
			return GreyboxPalette.RIVER
		StrongholdMap.Ground.BRIDGE:
			return GreyboxPalette.BRIDGE
	return GreyboxPalette.AREAS[map.area_of(cell)]


func show_map(map: StrongholdMap) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in map.ground.size():
		var cell := map.cell_at(i)
		var top := height_of(map.ground[i])
		var tint := CellHash.of(cell.x, cell.y, 0, 0) * TINT
		var at := BoardSpace.point_to_world(cell.x, cell.y)
		_top(tool, Rect2(at.x, at.z, 1.0, 1.0), top, colour_of(map, cell).darkened(tint))
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next := cell + step
			var out := Vector3(step.x, 0.0, step.y)
			var middle := at + Vector3(0.5, 0.0, 0.5)
			var beside := CLIFF_HEIGHT
			if map.contains(next):
				beside = height_of(map.ground[map.index(next)])
			elif top < beside:
				# the forest round the map stands over low ground at its edge
				_side(tool, middle + out, -out, top, beside)
			if beside < top:
				_side(tool, middle, out, beside, top)
	_forest(tool, Vector2(map.cols, map.rows))
	mesh = tool.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material_override = material


## Four flat pieces round the map, so that the view never shows an edge.
func _forest(tool: SurfaceTool, size: Vector2) -> void:
	var half := size / 2.0
	var wide := size.x + 2.0 * MARGIN
	for piece: Rect2 in [
		Rect2(-half.x - MARGIN, -half.y - MARGIN, wide, MARGIN),
		Rect2(-half.x - MARGIN, half.y, wide, MARGIN),
		Rect2(-half.x - MARGIN, -half.y, MARGIN, size.y),
		Rect2(half.x, -half.y, MARGIN, size.y),
	]:
		_top(tool, piece, CLIFF_HEIGHT, GreyboxPalette.CLIFF)


func _top(tool: SurfaceTool, area: Rect2, height: float, colour: Color) -> void:
	var a := Vector3(area.position.x, height, area.position.y)
	var c := Vector3(area.end.x, height, area.end.y)
	_quad(tool, [a, Vector3(c.x, height, a.z), c, Vector3(a.x, height, c.z)], Vector3.UP, colour)


func _side(tool: SurfaceTool, middle: Vector3, out: Vector3, low: float, high: float) -> void:
	var edge := middle + out * 0.5
	var along := Vector3(out.z, 0.0, -out.x) * 0.5
	var up := Vector3.UP
	var corners: Array[Vector3] = [
		edge - along + up * high, edge + along + up * high, edge + along + up * low
	]
	corners.append(edge - along + up * low)
	_quad(tool, corners, out, GreyboxPalette.CLIFF_SIDE)


func _quad(tool: SurfaceTool, corners: Array[Vector3], normal: Vector3, colour: Color) -> void:
	tool.set_color(colour)
	tool.set_normal(normal)
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(corners[i])
