## The curbs of corrugated card edge the road and never stand in it: where the bed is cut short
## beside the river, or folds over itself on a tight bend, the curb lies flat.
extends GutTest

const LOOKS := preload("res://render/diorama/diorama_looks.gd")
## Strip valley seeds, and layout valley seeds whose river bends along the road.
const SEEDS: Array[int] = [1, 2, 3, 5, 8, 11, 42, 99, 259, 7920]
const LAYOUT_SEEDS: Array[int] = [1, 2, 3, 5, 6, 10, 11, 12, 16]
## Where on each bed triangle the curb's height is sampled: its corners and its edges' middles.
const SAMPLES: Array[Vector3] = [
	Vector3(1, 0, 0),
	Vector3(0, 1, 0),
	Vector3(0, 0, 1),
	Vector3(0.5, 0.5, 0),
	Vector3(0.5, 0, 0.5),
	Vector3(0, 0.5, 0.5),
]


func test_no_curb_stands_inside_the_lanes_of_the_strip_valley() -> void:
	for map_seed in SEEDS:
		var game := Game.create_on_strip_valley(map_seed)
		var field := TerrainField.from_map(game.map, game.routes)
		var found := _inside(game.map, game.routes, Callable(field, "top_at"))
		assert_eq(found, 0, "seed %d" % map_seed)


func test_no_curb_stands_inside_the_lanes_of_the_layout_valley() -> void:
	for map_seed in LAYOUT_SEEDS:
		var map := MapGen.generate_layout_valley(map_seed)
		var field := TerrainField.from_map(map)
		var found := _inside(map, field.routes, Callable(field, "top_at"))
		assert_eq(found, 0, "layout seed %d" % map_seed)


## How many samples of raised curb (half its height or more) lie further into the road than two
## lips' widths from its edge.
func _inside(map: GameMap, routes: Array[Route], top: Callable) -> int:
	var lines := RoadBedBuilder.centrelines(routes, not map.forks.is_empty())
	var mesh := RoadBedBuilder.bed_mesh(map, routes, top)
	var faces: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var origin := BoardSpace.point_to_world(0.0, 0.0)
	var found := 0
	for k in range(0, faces.size(), 3):
		# measured from the triangle's own foot: beside the river the ground under a sample can
		# be the gorge's
		var foot := minf(faces[k].y, minf(faces[k + 1].y, faces[k + 2].y))
		for share: Vector3 in SAMPLES:
			var at := faces[k] * share.x + faces[k + 1] * share.y + faces[k + 2] * share.z
			if at.y - foot < LOOKS.LIP_HEIGHT / 2.0:
				continue
			var sim := Vector2(at.x - origin.x, at.z - origin.z)
			if _from_road(sim, lines) < map.road_width / 2.0 - LOOKS.LIP_WIDTH * 2.0:
				found += 1
	return found


func _from_road(point: Vector2, lines: Array[PackedVector2Array]) -> float:
	var best := INF
	for line in lines:
		for k in line.size() - 1:
			var closest := Geometry2D.get_closest_point_to_segment(point, line[k], line[k + 1])
			best = minf(best, point.distance_to(closest))
	return best
