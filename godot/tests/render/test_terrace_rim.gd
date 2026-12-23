## The torn card edge of a cliff juts out over the lower ground, never back over its own terrace.
extends GutTest

## Layout valley seeds; 9 has contour ends where the nearby centres point the wrong way.
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
## A rim that runs along its wall is not back over the terrace: the cosine allowed past that.
const ALONG := 0.05


func test_every_rim_juts_out_from_its_wall() -> void:
	for map_seed in SEEDS:
		var map := MapGen.generate_layout_valley(map_seed)
		var field := TerrainField.from_map(map)
		var builder := TerraceBuilder.new()
		builder.prepare(field)
		var back := 0
		var checked := 0
		var past := TerraceBuilder.CARD_CELLS - 1
		for row in range(-past, map.rows + past):
			for col in range(-past, map.cols + past):
				var at := Vector2i(col, row) - field.origin
				var found := _rim_ends(builder.square(at.x, at.y))
				checked += found.x
				back += found.y
		builder.free()
		assert_gt(checked, 500, "seed %d" % map_seed)
		assert_eq(back, 0, "rim ends back over the terrace, seed %d" % map_seed)


## How many rim corners a square has that jut out from the inner edge, and how many of them
## point back against their wall (the rock face just before them).
func _rim_ends(bucket: MeshBucket) -> Vector2i:
	var outward := Vector3.ZERO
	var checked := 0
	var back := 0
	for k in range(0, bucket.vertices.size(), 3):
		if bucket.parts[k].x == TerraceBuilder.PART_ROCK:
			outward = Vector3(bucket.normals[k].x, 0.0, bucket.normals[k].z).normalized()
		elif bucket.parts[k].x == TerraceBuilder.PART_RIM:
			for outer in range(k, k + 3):
				if bucket.parts[outer].y < 0.5:
					continue
				for inner in range(k, k + 3):
					var jut := bucket.vertices[outer] - bucket.vertices[inner]
					var far := absf(jut.length() - TerraceBuilder.CAP_OUT)
					if bucket.parts[inner].y < 0.5 and far < 1e-4:
						checked += 1
						if jut.dot(outward) < -ALONG * TerraceBuilder.CAP_OUT:
							back += 1
	return Vector2i(checked, back)
