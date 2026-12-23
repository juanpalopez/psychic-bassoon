## The crown banners on the cliffs (#621): where they may hang.
extends GutTest

const SEEDS: Array[int] = [1, 7, 12, 40]


func _field(map_seed: int) -> TerrainField:
	return TerrainField.from_map(MapGen.generate_layout_valley(map_seed))


func test_banners_hang_well_apart_on_cliffs_with_room_and_never_over_the_road() -> void:
	for map_seed in SEEDS:
		var field := _field(map_seed)
		var map := field.map
		var spots := Banners.choose(field)
		assert_between(spots.size(), 1, Banners.MOST, "seed %d" % map_seed)
		for k in spots.size():
			var foot := spots[k].cell + spots[k].down
			var drop := field.level_at(spots[k].cell) - field.level_at(foot)
			assert_gte(drop, Banners.LEAST_DROP, "seed %d %s" % [map_seed, foot])
			if map.in_bounds(foot):
				assert_ne(map.tiles[foot.y][foot.x], GameMap.Tile.ROAD, "seed %d" % map_seed)
			for other in k:
				var apart := Vector2(spots[k].cell - spots[other].cell).length()
				assert_gte(apart, Banners.APART, "seed %d" % map_seed)


func test_the_same_map_hangs_the_same_banners() -> void:
	var first := Banners.choose(_field(7))
	var again := Banners.choose(_field(7))
	assert_eq(first.size(), again.size())
	for k in first.size():
		assert_eq(first[k].cell, again[k].cell)
		assert_eq(first[k].down, again[k].down)


func test_a_banner_looks_away_from_its_cliff_and_hangs_under_the_lip() -> void:
	var field := _field(7)
	for spot in Banners.choose(field):
		var stand := Banners.hang(field, spot)
		var looks := stand.basis.z.normalized()
		assert_almost_eq(looks.x, float(spot.down.x), 0.001)
		assert_almost_eq(looks.z, float(spot.down.y), 0.001)
		assert_lt(stand.origin.y, field.top_at(spot.cell))
