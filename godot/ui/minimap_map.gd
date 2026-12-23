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


## Everything drawn over the roads, bottom first. Each mark has a `colour` (a name of the
## theme's `Minimap` colours) and either a `rect` (a socket or tower block), or `at` and
## `radius` (a dot), with a `width` when it is a ring. `view` is where the camera looks (x
## and z, world units).
static func marks(game: GameState, size: Vector2, view: Vector2) -> Array[Dictionary]:
	var map := game.map
	var result: Array[Dictionary] = []
	var blocks: Array = map.sockets.map(func(anchor: Vector2i) -> Array: return [anchor, &"socket"])
	for tower in game.towers:
		blocks.append([Vector2i(tower.col, tower.row), &"tower"])
	for entry: Array in blocks:
		# a pixel short on each side, so neighbours stay apart
		var rect := block(entry[0], map.footprint, map.cols, map.rows, size).grow(-1.0)
		result.append({"colour": entry[1], "rect": rect})
	var dots: Array = []
	for foe in game.foes:
		if foe.alive:
			dots.append([Vector2(foe.x, foe.y), RULES.MINIMAP_FOE_DOT, &"foe"])
	if game.hero != null:
		var at := Vector2(game.hero.x, game.hero.y)
		dots.append([at, RULES.MINIMAP_HERO_DOT + RULES.MINIMAP_HERO_EDGE, &"hero_edge"])
		dots.append([at, RULES.MINIMAP_HERO_DOT, &"hero"])
	for dot: Array in dots:
		var centre := to_pixel(dot[0], map.cols, map.rows, size)
		result.append({"colour": dot[2], "at": centre, "radius": dot[1]})
	var board := Vector2(map.cols, map.rows)
	var seen := to_pixel(view + board / 2.0, map.cols, map.rows, size)
	for ring: Array in [
		[&"view_edge", RULES.MINIMAP_VIEW_WIDTH + 2.0 * RULES.MINIMAP_VIEW_EDGE],
		[&"view", RULES.MINIMAP_VIEW_WIDTH],
	]:
		result.append(
			{"colour": ring[0], "at": seen, "radius": RULES.MINIMAP_VIEW_RADIUS, "width": ring[1]}
		)
	return result


## The world point (x and z on the ground) under a pixel of the minimap, held to the board.
## It agrees with `BoardSpace.point_to_world`.
static func to_world(pixel: Vector2, cols: int, rows: int, size: Vector2) -> Vector2:
	var board := Vector2(float(cols), float(rows))
	var sim := (pixel / size).clamp(Vector2.ZERO, Vector2.ONE) * board
	return sim - board / 2.0
