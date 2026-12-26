## The camera of the open valley: it follows the Knight, or shows the whole map.
class_name FollowCamera
extends Camera3D

const FIELD_OF_VIEW := 20.0
const PITCH_NEAR := 48.0
const PITCH_MAP := 62.0
## How many cells fit down the screen's height near the Knight at first, zoomed in and zoomed out,
## and how fast the view follows. Zooming out further shows the whole map.
const CELLS_HIGH := 15.0
const CELLS_NEAREST := 8.0
const CELLS_FURTHEST := 24.0
const FOLLOW := 5.0
## Cells of forest left round the map in the overview.
const MAP_ROOM := 3.0

var overview := false
var _wanted := CELLS_HIGH
var _focus := Vector3.ZERO
var _high := CELLS_HIGH
var _pitch := PITCH_NEAR


func _ready() -> void:
	fov = FIELD_OF_VIEW
	far = 400.0


## Moves towards `point` (or the middle of the map in the overview); all the way when `jump`.
func follow(point: Vector3, delta: float, jump: bool = false) -> void:
	var share := 1.0 if jump else 1.0 - exp(-FOLLOW * delta)
	var size := BoardSpace.size()
	var screen := get_viewport().get_visible_rect().size
	var high := cells_high_for(size, screen.x / screen.y) if overview else _wanted
	_focus = _focus.lerp(Vector3.ZERO if overview else point, share)
	_high = lerpf(_high, high, share)
	_pitch = lerpf(_pitch, PITCH_MAP if overview else PITCH_NEAR, share)
	var away := distance_for(_high)
	var angle := deg_to_rad(_pitch)
	position = _focus + Vector3(0.0, sin(angle), cos(angle)) * away
	rotation = Vector3(-angle, 0.0, 0.0)


## Zooms in by a factor over 1 and out by one under 1.
func zoom_by(factor: float) -> void:
	if overview:
		# out of the whole map the view comes back at its furthest
		if factor > 1.0:
			overview = false
			_wanted = CELLS_FURTHEST
		return
	overview = _wanted >= CELLS_FURTHEST and factor < 1.0
	_wanted = clampf(_wanted / factor, CELLS_NEAREST, CELLS_FURTHEST)


## How far the camera stands to see `cells` down the middle of the screen.
static func distance_for(cells: float) -> float:
	return cells / 2.0 / tan(deg_to_rad(FIELD_OF_VIEW / 2.0))


## How many cells of height show the whole map on a screen of this shape.
static func cells_high_for(size: Vector2, aspect: float) -> float:
	var room := size + Vector2.ONE * MAP_ROOM * 2.0
	return maxf(room.x / aspect, room.y * sin(deg_to_rad(PITCH_MAP)))


## The point of the ground under a pixel, in cells, or `Vector2.INF`.
func cell_point(pixel: Vector2) -> Vector2:
	var hit: Variant = BoardSpace.ground_hit(project_ray_origin(pixel), project_ray_normal(pixel))
	if hit == null:
		return Vector2.INF
	return Vector2(hit.x, hit.z) + BoardSpace.size() / 2.0
