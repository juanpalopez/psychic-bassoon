## Health bars over units: one MultiMesh for all the bars of one view (a dark outlined track and
## a fill per bar, two instances of one camera-facing quad), so they cost one draw call. The
## foes' view has one and the guards' view another, for the guards and the hero.
##
## A foe's bar is red and shows only while it is hurt (the board stays clear); the hero's and
## the guards' are teal. A bar keeps a readable size on screen: its size in the world is held
## between `MIN_PIXELS` and `MAX_PIXELS` of the canvas at any zoom.
## The rules (when to show, size, colour) are static functions so a test can read them.
class_name FoeBars
extends MultiMeshInstance3D

const SHADER := preload("res://render/paper/foe_bar.gdshader")
## Bars drawn at most (80 foes is the target, so 160 covers a hurt crowd); more get none.
const MAX_BARS := 160
## The `type` of a bar that is not a foe's.
const HERO := "hero"
const GUARD := "guard"
## A bar's size in cells (width, height), for a foe, for a boss and for the hero and guards.
const FOE_SIZE := Vector2(0.7, 0.11)
const BOSS_SIZE := Vector2(1.5, 0.17)
const ALLY_SIZE := Vector2(0.6, 0.11)
## The canvas pixels a foe's bar is held between; other bars scale them by their size.
const MIN_PIXELS := Vector2(26.0, 7.0)
const MAX_PIXELS := Vector2(48.0, 9.0)
## The outline round the track, in canvas pixels.
const OUTLINE_PIXELS := 1.5
const BOSS_TYPES: Array[String] = ["cardboardGolem"]
## How far above a foe's head the bar's centre floats, in cells.
const LIFT := 0.2
## The fill's inset inside the track (cells), when there is no camera to count pixels with.
const BORDER := 0.015
## How far towards the camera the fill sits, so it is not hidden by the back.
const FILL_NEAR := 0.03
const TRACK_COLOUR := Color("2b211c")
const FOE_COLOUR := Color("e5362a")
const ALLY_COLOUR := Color("27bfc4")

var _bars := 0
# canvas pixels per cell at one unit of depth, and the camera it was read from
var _camera: Camera3D
var _pixels_at_one := 0.0
# what was last written, kept so a headless test can read it back
var _positions: Array[Vector3] = []
var _fill_widths: Array[float] = []
var _fill_shifts: Array[float] = []


func _init() -> void:
	name = "HealthBars"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = SHADER
	quad.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MAX_BARS * 2
	multimesh.visible_instance_count = 0
	# a bar must not be culled by the unit quad's box when the foe is at the screen edge
	custom_aabb = AABB(Vector3(-100, -10, -100), Vector3(200, 40, 200))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Whether a foe shows a bar: alive and hurt (not at full hp, not already dead).
static func is_shown(hp: float, max_hp: float, alive: bool) -> bool:
	return alive and max_hp > 0.0 and hp > 0.0 and hp < max_hp


## The share of health left, 0 to 1.
static func share(hp: float, max_hp: float) -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(hp / max_hp, 0.0, 1.0)


## The width of the fill for a health share on a bar `full_width` wide.
static func fill_width(health_share: float, full_width: float) -> float:
	return full_width * clampf(health_share, 0.0, 1.0)


## The bar's size in cells; a boss gets a larger one.
static func bar_size(type: String) -> Vector2:
	if type == HERO or type == GUARD:
		return ALLY_SIZE
	return BOSS_SIZE if BOSS_TYPES.has(type) else FOE_SIZE


## The size in cells to draw a bar of `size` at, where a cell covers `pixels_per_cell` canvas
## pixels (0 when unknown): held so that on screen it stays between the limits.
static func drawn_size(size: Vector2, pixels_per_cell: float) -> Vector2:
	if pixels_per_cell <= 0.0:
		return size
	var share_of_foe := size / FOE_SIZE
	var pixels := (size * pixels_per_cell).clamp(
		MIN_PIXELS * share_of_foe, MAX_PIXELS * share_of_foe
	)
	return pixels / pixels_per_cell


## The fill colour: red for a foe, teal for the hero and the guards.
static func fill_colour(type: String) -> Color:
	return ALLY_COLOUR if type == HERO or type == GUARD else FOE_COLOUR


## Starts a frame: forgets last frame's bars.
func begin() -> void:
	_bars = 0
	_camera = get_viewport().get_camera_3d() if is_inside_tree() else null
	if _camera != null:
		var half := tan(deg_to_rad(_camera.fov) / 2.0)
		_pixels_at_one = get_viewport().get_visible_rect().size.y / (2.0 * half)
	_positions.clear()
	_fill_widths.clear()
	_fill_shifts.clear()


## Adds a bar over a unit whose head is at `head` (world), `health_share` of its health left.
## `type` is a foe type, `HERO` or `GUARD`.
func add(head: Vector3, health_share: float, type: String) -> void:
	if _bars >= MAX_BARS:
		return
	var pixels := _pixels_per_cell(head)
	var size := drawn_size(bar_size(type), pixels)
	var border := BORDER if pixels <= 0.0 else OUTLINE_PIXELS / pixels
	var at := head + Vector3(0.0, LIFT + size.y / 2.0, 0.0)
	var inner := size.x - 2.0 * border
	var width := fill_width(health_share, inner)
	var back := _bars * 2
	multimesh.set_instance_transform(
		back, Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1.0)), at)
	)
	multimesh.set_instance_color(back, TRACK_COLOUR)
	# y 0 marks the track; z and w are the outline as shares of the quad
	multimesh.set_instance_custom_data(back, Color(0.0, 0.0, border / size.x, border / size.y))
	var fill_height := maxf(size.y - 2.0 * border, 0.01)
	multimesh.set_instance_transform(
		back + 1, Transform3D(Basis.from_scale(Vector3(maxf(width, 0.0001), fill_height, 1.0)), at)
	)
	multimesh.set_instance_color(back + 1, fill_colour(type))
	# slide the fill so its left edge stays on the bar's left edge
	var shift := -(inner - width) / 2.0
	multimesh.set_instance_custom_data(back + 1, Color(shift, FILL_NEAR, 0.0, 0.0))
	_fill_shifts.append(shift)
	_positions.append(at)
	_fill_widths.append(width)
	_bars += 1


## Canvas pixels a cell covers at `at`, or 0 without a camera.
func _pixels_per_cell(at: Vector3) -> float:
	if _camera == null:
		return 0.0
	var depth := -(_camera.global_transform.affine_inverse() * at).z
	return 0.0 if depth <= 0.0 else _pixels_at_one / depth


## Ends a frame: draws the bars added since `begin`.
func finish() -> void:
	multimesh.visible_instance_count = _bars * 2


## How many bars are drawn.
func bar_count() -> int:
	return _bars


## Where bar `index` is drawn (world, its centre).
func drawn_position(index: int) -> Vector3:
	return _positions[index]


## The width of bar `index`'s fill, in cells.
func drawn_fill_width(index: int) -> float:
	return _fill_widths[index]


## How far bar `index`'s fill is slid along the bar from its centre, in cells.
func drawn_fill_shift(index: int) -> float:
	return _fill_shifts[index]
