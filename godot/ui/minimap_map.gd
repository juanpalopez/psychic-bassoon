## How the board maps onto the minimap and back. The minimap shows the sim's board as it is
## (columns across, rows down, row 0 at the top, as the screen has them).
class_name MinimapMap
extends RefCounted

const RULES := preload("res://content/indicators.gd")


## The minimap's size: the board's shape scaled to fill `box` as far as it can.
static func fit(cols: int, rows: int, box: Vector2) -> Vector2:
	var scale := minf(box.x / float(cols), box.y / float(rows))
	return Vector2(float(cols), float(rows)) * scale


## Where a sim position (cells) is drawn on a minimap of `size` pixels.
static func to_pixel(sim: Vector2, cols: int, rows: int, size: Vector2) -> Vector2:
	return sim / Vector2(float(cols), float(rows)) * size


## The pixels a socket block of `footprint` cells anchored at `anchor` covers.
static func block(anchor: Vector2i, footprint: int, cols: int, rows: int, size: Vector2) -> Rect2:
	var at := to_pixel(Vector2(anchor), cols, rows, size)
	return Rect2(at, to_pixel(Vector2(footprint, footprint), cols, rows, size))


## Everything drawn over the roads, bottom first: each mark has a `colour` (of the theme's
## `Minimap`) and a `rect`, or `at` and `radius` (with a `width` for a ring). `view` is where
## the camera looks (x and z, world units).
static func marks(game: GameState, size: Vector2, view: Vector2) -> Array[Dictionary]:
	var map := game.map
	var cells := Vector2(map.cols, map.rows)
	var result: Array[Dictionary] = []
	var square := func(anchor: Vector2i, colour: StringName) -> void:
		var rect := block(anchor, map.footprint, map.cols, map.rows, size)
		result.append({"colour": colour, "rect": rect.grow(-1.0)})
	var dot := func(sim: Vector2, radius: float, colour: StringName) -> void:
		var at := to_pixel(sim, map.cols, map.rows, size)
		result.append({"colour": colour, "at": at, "radius": radius})
	for anchor in map.sockets:
		if game.reclaim != null and game.reclaim.is_inked(anchor):
			square.call(anchor, &"hero_edge")
			continue
		square.call(anchor, &"socket")
	for tower in game.towers:
		square.call(Vector2i(tower.col, tower.row), &"tower")
	for foe in game.foes:
		if foe.alive:
			dot.call(Vector2(foe.x, foe.y), RULES.MINIMAP_FOE_DOT, &"foe")
	var heroes: Array[Hero] = []
	if game.reclaim != null:
		heroes = game.reclaim.heroes
	elif game.hero != null:
		heroes.append(game.hero)
	for one in heroes:
		var hero := Vector2(one.x, one.y)
		dot.call(hero, RULES.MINIMAP_HERO_DOT + RULES.MINIMAP_HERO_EDGE, &"hero_edge")
		dot.call(hero, RULES.MINIMAP_HERO_DOT, &"hero")
	for colour: StringName in [&"view_edge", &"view"]:
		dot.call(view + cells / 2.0, RULES.MINIMAP_VIEW_RADIUS, colour)
		var edge := 2.0 * RULES.MINIMAP_VIEW_EDGE if colour == &"view_edge" else 0.0
		result[-1].width = RULES.MINIMAP_VIEW_WIDTH + edge
	return result


## The world point (x and z on the ground) under a pixel of the minimap, held to the board.
## It agrees with `BoardSpace.point_to_world`.
static func to_world(pixel: Vector2, cols: int, rows: int, size: Vector2) -> Vector2:
	var board := Vector2(float(cols), float(rows))
	var sim := (pixel / size).clamp(Vector2.ZERO, Vector2.ONE) * board
	return sim - board / 2.0
