## How a flying foe with clips is drawn: tipped toward the camera, risen over high ground, landing
## on what is under it when it falls, and over one soft round shadow. The node is that shadow: one
## MultiMesh for every flyer, so they all cost one draw call, and none when no flyer is shown.
class_name FlyerDraw
extends MultiMeshInstance3D

## A flyer's top is tipped this far toward the camera, so that its wings are never a thin line.
const LEAN := PI / 9.0
## The soft shadow straight below a flyer: its radius as a share of the wings' half span,
## how far it floats over the surface, and how dark its middle is.
const SHADOW_SHARE := 0.8
const SHADOW_LIFT := 0.15
const SHADOW_DARK := 0.85
## A flyer's death clip is on the ground from this share of its length.
const LAND_SHARE := 0.8
## A falling flyer keeps its shadow for this share of the fall: nearer the ground the spot would
## lie over the body.
const SHADOW_SHARE_OF_FALL := 0.6
## How far a flyer's wings reach under the height it flies at, and how far off high ground it
## begins to rise over it (cells).
const FLIGHT_DIP := 0.15
const RISE_OVER := 1.0
## Once it has lain, a fallen flyer takes these seconds to fold away, down to this share of its
## size (not 0: a transform with no size has no inverse).
const FOLD_SECONDS := 0.4
const FOLD_LEAST := 0.01

## The height of the ground of a cell (`Board.surface_height`). Unset, the ground is the road's
## height everywhere. A board's ground does not change, so each cell is asked for once.
var surface := Callable():
	set(value):
		surface = value
		_heights.clear()
# cell -> its height, kept: every flyer reads some 25 cells a frame
var _heights := {}
var _shaded := 0


func _init(capacity: int) -> void:
	name = "Shadows"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var dark := TerrainPalette.FLYER_SHADOW
	fade.colors = PackedColorArray(
		[Color(dark, SHADOW_DARK), Color(dark, SHADOW_DARK * 0.8), Color(dark, 0.0)]
	)
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	var quad := PlaneMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = capacity
	multimesh.visible_instance_count = 0


## Forgets last frame's shadows.
func begin() -> void:
	_shaded = 0


## Puts a shadow below the flyer at `at`, whose wings reach `half` to each side.
func shade(at: Vector3, half: float) -> void:
	if _shaded >= multimesh.instance_count:
		return
	multimesh.set_instance_transform(_shaded, shadow_below(at, ground_at(at), half * SHADOW_SHARE))
	_shaded += 1


## Shows the shadows laid since `begin`.
func finish() -> void:
	multimesh.visible_instance_count = _shaded


func shadow_count() -> int:
	return multimesh.visible_instance_count


## The height of the ground under the world point `at`.
func ground_at(at: Vector3) -> float:
	if not surface.is_valid():
		return Board.ROAD_HEIGHT
	return _height(Vector2i((Vector2(at.x, at.z) + BoardSpace.size() / 2.0).floor()))


## The most any cell about `at` raises a flyer that is `fly` over the road and reaches `half` to
## each side. It changes smoothly as the flyer moves.
func raise_at(at: Vector3, fly: float, half: float) -> float:
	if not surface.is_valid():
		return 0.0
	var spot := Vector2(at.x, at.z) + BoardSpace.size() / 2.0
	var reach := half + RISE_OVER
	var most := 0.0
	for row in range(floori(spot.y - reach), floori(spot.y + reach) + 1):
		for col in range(floori(spot.x - reach), floori(spot.x + reach) + 1):
			var ground := _height(Vector2i(col, row))
			# most ground is too low to matter
			if ground + FLIGHT_DIP - Board.ROAD_HEIGHT <= fly:
				continue
			var nearest := spot.clamp(Vector2(col, row), Vector2(col + 1, row + 1))
			most = maxf(most, flight_raise(ground, spot.distance_to(nearest), fly, half))
	return most


func _height(cell: Vector2i) -> float:
	var known: float = _heights.get(cell, INF)
	if known == INF:
		known = surface.call(cell)
		_heights[cell] = known
	return known


## The level way toward the camera of the viewport `node` is in.
static func toward_camera(node: Node3D) -> Vector3:
	var camera := node.get_viewport().get_camera_3d() if node.is_inside_tree() else null
	if camera == null:
		return Vector3.BACK
	var back := camera.global_basis.z
	return Vector3(back.x, 0.0, back.z).normalized()


## `basis` at `at`, tipped `angle` about the point `middle` up the model so that its top leans
## `toward` the camera (a level unit vector).
static func leaned_to_camera(
	basis: Basis, at: Vector3, middle: float, toward: Vector3, angle: float
) -> Transform3D:
	var turned := Basis(Vector3.UP.cross(toward).normalized(), angle) * basis
	var centre := Vector3(0, middle, 0)
	return Transform3D(turned, at + basis * centre - turned * centre)


## Where the shadow of a flyer at `at` lies on ground of height `ground`.
static func shadow_below(at: Vector3, ground: float, radius: float) -> Transform3D:
	var size := Basis.from_scale(Vector3(radius, 1.0, radius))
	return Transform3D(size, Vector3(at.x, ground + SHADOW_LIFT, at.z))


## How far a flyer that fell `age` seconds ago is moved from where its death clip has it, which
## is over the road, to the ground under it at `ground`: a terrace above, the river below. It
## also loses `raised`, the height it was drawn above its own flight height.
static func landing_drop(
	ground: float, age: float, fall_seconds: float, raised: float = 0.0
) -> float:
	return (ground - Board.ROAD_HEIGHT - raised) * smoothstep(0.0, fall_seconds, age)


## How far a flyer drawn `fly` over the road rises for ground of height `ground` that is
## `distance` cells away, so that wings reaching `half` to each side do not go through it.
static func flight_raise(ground: float, distance: float, fly: float, half: float) -> float:
	var need := maxf(ground + FLIGHT_DIP - Board.ROAD_HEIGHT - fly, 0.0)
	return need * (1.0 - smoothstep(half, half + RISE_OVER, distance))


## The share of its size a fallen flyer has `age` seconds after it was struck, when it is gone at
## `end` seconds.
static func fold_share(age: float, end: float) -> float:
	return maxf(1.0 - smoothstep(end - FOLD_SECONDS, end, age), FOLD_LEAST)


## `lies` shrunk to `share` of its size about the model's point `body`, where the body lies: the
## death clip carries it far from the model's origin, so it must not shrink about that.
static func folded(lies: Transform3D, body: Vector3, share: float) -> Transform3D:
	var basis := lies.basis * share
	return Transform3D(basis, lies * body - basis * body)
