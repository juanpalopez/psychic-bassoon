## The ends of the valley's river as the map reports them (#588): `layout_hash.gd` does not hash
## `river_ends`, and the terrain field reads it, so the default board's values are pinned here.
extends GutTest

## Seed, source column, mouth column: the source is on the top row (out is up), the mouth on the
## bottom row (out is down).
const PINNED: Array = [[1, 11, 15], [2, 14, 17], [7, 14, 15], [42, 14, 17], [300, 14, 18]]


func test_the_valleys_river_ends_are_pinned_on_fixed_seeds() -> void:
	for pin: Array in PINNED:
		var map := MapGen.generate_layout_valley(pin[0], true)
		assert_not_null(map, "seed %d" % pin[0])
		if map == null:
			continue
		assert_eq(map.river_ends.size(), 2, "a source and a mouth, seed %d" % pin[0])
		assert_eq(map.river_ends[0].cell, Vector2i(pin[1], 0), "source, seed %d" % pin[0])
		assert_eq(map.river_ends[0].out, Vector2i.UP)
		assert_eq(map.river_ends[1].cell, Vector2i(pin[2], 23), "mouth, seed %d" % pin[0])
		assert_eq(map.river_ends[1].out, Vector2i.DOWN)
		assert_true(map.river.has(map.river_ends[0].cell), "the source is a river cell")
		assert_true(map.river.has(map.river_ends[1].cell), "the mouth is a river cell")
