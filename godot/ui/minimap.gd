## A small map of the whole board in the left margin, under the stats chip: the road, the
## sockets and the towers on them, the foes, the hero and where the camera looks. A tap or a
## drag on it asks for the camera to go there. It only reads the game.
class_name Minimap
extends Control

## The camera should look at this point of the ground (x and z, in world units).
signal jump_requested(world: Vector2)

const RULES := preload("res://content/indicators.gd")

## Where the camera looks now, in world units (the rig's pan), drawn as a ring.
var view_at := Vector2.ZERO

var _game: GameState
var _dragging := false
var _fitted := Vector2.ZERO
var _roads: Array[PackedVector2Array] = []
var _since := 0.0


func _init() -> void:
	# here, not in `_ready`: the first game is bound before the minimap enters the tree, and
	# its place reads the frame's width from the theme
	theme = preload("res://ui/hud_theme.tres")
	set_anchors_preset(Control.PRESET_TOP_LEFT)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


## Shows a new game: sizes the minimap to its board.
func bind(game: GameState) -> void:
	_game = game
	var fitted := MinimapMap.fit(game.map.cols, game.map.rows, RULES.MINIMAP_MAX)
	_fitted = fitted
	_roads.clear()
	for route in game.routes:
		var line := PackedVector2Array()
		for i in route.xs.size():
			line.append(_pixel(Vector2(route.xs[i], route.ys[i])))
		_roads.append(line)
	custom_minimum_size = fitted
	# the frame is drawn around the map, so its outer edge lines up with the stats bar
	var at := Vector2(HudLayout.EDGE, HudLayout.EDGE + HudLayout.CARD + HudLayout.GAP)
	at += Vector2.ONE * _frame_width()
	offset_left = at.x
	offset_right = at.x + fitted.x
	offset_top = at.y
	offset_bottom = at.y + fitted.y
	queue_redraw()


## Draws again with the game as it is now, at most `MINIMAP_REFRESH` apart.
func refresh(view: Vector2, delta: float) -> void:
	view_at = view
	_since += delta
	if _since >= RULES.MINIMAP_REFRESH:
		_since = 0.0
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_dragging = button.pressed
	elif not (event is InputEventMouseMotion and _dragging):
		return
	if not _dragging:
		return
	accept_event()
	var at: Vector2 = (event as InputEventMouse).position
	jump_requested.emit(MinimapMap.to_world(at, _game.map.cols, _game.map.rows, _fitted))


func _draw() -> void:
	if _game == null:
		return
	var map := _game.map
	var ground := Rect2(Vector2.ZERO, _fitted)
	draw_style_box(get_theme_stylebox(&"frame", &"Minimap"), ground.grow(_frame_width()))
	draw_rect(ground, get_theme_color(&"paper", &"Minimap"))
	var road := get_theme_color(&"road", &"Minimap")
	for line in _roads:
		draw_polyline(line, road, RULES.MINIMAP_ROAD_WIDTH, true)
	for anchor in map.sockets:
		_block(anchor, &"socket")
	for tower in _game.towers:
		_block(Vector2i(tower.col, tower.row), &"tower")
	for foe in _game.foes:
		if foe.alive:
			_dot(Vector2(foe.x, foe.y), RULES.MINIMAP_FOE_DOT, &"foe")
	if _game.hero != null:
		var hero := Vector2(_game.hero.x, _game.hero.y)
		_dot(hero, RULES.MINIMAP_HERO_DOT + RULES.MINIMAP_HERO_EDGE, &"hero_edge")
		_dot(hero, RULES.MINIMAP_HERO_DOT, &"hero")
	var seen := MinimapMap.to_pixel(
		view_at + Vector2(map.cols, map.rows) / 2.0, map.cols, map.rows, _fitted
	)
	var ring := get_theme_color(&"view", &"Minimap")
	var points := RULES.MINIMAP_RING_POINTS
	draw_arc(seen, RULES.MINIMAP_VIEW_RADIUS, 0.0, TAU, points, ring, RULES.MINIMAP_VIEW_WIDTH)


func _pixel(sim: Vector2) -> Vector2:
	return MinimapMap.to_pixel(sim, _game.map.cols, _game.map.rows, _fitted)


func _frame_width() -> float:
	return float(get_theme_constant(&"frame_width", &"Minimap"))


## One socket block, a pixel short on each side so neighbours stay apart.
func _block(anchor: Vector2i, colour: StringName) -> void:
	var map := _game.map
	var rect := MinimapMap.block(anchor, map.footprint, map.cols, map.rows, _fitted)
	draw_rect(rect.grow(-1.0), get_theme_color(colour, &"Minimap"))


func _dot(sim: Vector2, radius: float, colour: StringName) -> void:
	draw_circle(_pixel(sim), radius, get_theme_color(colour, &"Minimap"))
