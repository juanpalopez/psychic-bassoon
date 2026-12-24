## Splits, merges and feeder joins are one road (#622): no raised lip, and no torn border or curb
## paint, lies on any line's bed. Every bed triangle is sampled (corners, edge middles, centre) on
## the layout valley's seeds 1 to 40.
extends GutTest

const LOOKS := preload("res://render/diorama/diorama_looks.gd")
const SEEDS := 40
## How far (cells) a lip or border may reach into a bed past its own width.
const TOLERANCE := 0.05
const SAMPLES: Array[Vector3] = [
	Vector3(1, 0, 0),
	Vector3(0, 1, 0),
	Vector3(0, 0, 1),
	Vector3(0.5, 0.5, 0),
	Vector3(0, 0.5, 0.5),
	Vector3(0.5, 0, 0.5),
	Vector3(0.34, 0.33, 0.33),
]


func test_no_lip_or_border_lies_on_a_bed() -> void:
	for map_seed in range(1, SEEDS + 1):
		_check(map_seed)


func _check(map_seed: int) -> void:
	var map := MapGen.generate_layout_valley(map_seed)
	var field := TerrainField.from_map(map)
	var top := Callable(field, "top_at")
	var lines := RoadBedBuilder.centrelines(field.routes, not map.forks.is_empty())
	var yard := RoadBedBuilder.heart_yard(map, top)
	var arrays := RoadBedBuilder.bed_mesh(map, field.routes, top).surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var half := map.road_width / 2.0
	var painted := 1.0 - LOOKS.CURB_WIDTH / half
	var origin := BoardSpace.point_to_world(0.0, 0.0)
	var raised := 0
	var bordered := 0
	for i in range(0, vertices.size(), 3):
		for share in SAMPLES:
			var at := Vector3.ZERO
			var across := 0.0
			for k in 3:
				at += vertices[i + k] * share[k]
				across += uvs[i + k].y * share[k]
			var lip := at.y > LOOKS.BED_LIFT + 0.04
			var border := absf(across) > painted + 0.02
			if not (lip or border):
				continue
			var sim := Vector2(at.x - origin.x, at.z - origin.z)
			var deep := sim.distance_to(Vector2(yard.x, yard.y)) - yard.z + half
			for line in lines:
				for j in line.size() - 1:
					var near := Geometry2D.get_closest_point_to_segment(sim, line[j], line[j + 1])
					deep = minf(deep, sim.distance_to(near))
			if _by_water(map, sim):
				continue
			if lip and deep < half - LOOKS.LIP_WIDTH - TOLERANCE:
				raised += 1
			if border and deep < half - LOOKS.CURB_WIDTH - TOLERANCE:
				bordered += 1
	assert_eq([raised, bordered], [0, 0], "lip and border samples on a bed, seed %d" % map_seed)


## Beside water the road is cut short, so its curb stands inside the line's width there.
func _by_water(map: GameMap, at: Vector2) -> bool:
	for cell in map.river:
		var near := at.clamp(Vector2(cell), Vector2(cell) + Vector2.ONE)
		if at.distance_to(near) < 0.2:
			return true
	return false
