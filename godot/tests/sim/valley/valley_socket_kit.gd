## What the two `test_layout_valley_sockets_*.gd` scripts check of a seed's map (#751).
class_name ValleySocketKit
extends GutTest

const LAYOUT := preload("res://content/valley/layout_rules.gd")

var _cache := ValleyCache.new()


func _road_sockets(seed: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var map := _cache.map(seed)
	if map == null:
		return found
	for anchor in map.sockets:
		for dy in map.footprint:
			for dx in map.footprint:
				if map.tiles[anchor.y + dy][anchor.x + dx] == GameMap.Tile.ROAD:
					found.append(anchor + Vector2i(dx, dy))
	return found


func _check_off_road(first: int, last: int) -> void:
	for seed in range(first, last + 1):
		assert_eq(_road_sockets(seed), [] as Array[Vector2i], "seed %d" % seed)


func _check_socket_count(first: int, last: int) -> void:
	for seed in range(first, last + 1):
		var map := _cache.map(seed)
		assert_not_null(map, "seed %d" % seed)
		if map != null:
			assert_between(
				map.sockets.size(),
				LAYOUT.SOCKET_TOTAL_RANGE.x,
				LAYOUT.SOCKET_TOTAL_RANGE.y,
				"seed %d" % seed
			)
