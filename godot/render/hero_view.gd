## Draws the hero, the ring that says it is selected, the cell it was sent to and the walk
## still ahead of it (#335). It only reads the hero the game holds; orders go out as commands.
## The body is `KnightModel`; a capsule stands in when its file is missing.
class_name HeroView
extends Node3D

const COOK_MODEL := "res://assets/models/heroes/camp_cook.glb"
const BODY_HEIGHT := 0.7
const BODY_RADIUS := 0.22
## Half the side of the plane the ring and the contact shadow are drawn on.
const RING_RADIUS := 0.55 * UnitSize.DRAWN
## Just enough above the ground not to flicker against it.
const RING_LIFT := 0.015
const MARKER_SIZE := 0.8
## How far the marker and the path rest above the ground, so neither sinks into a terrace.
const LIFT := 0.06

var _body := MeshInstance3D.new()
var _knight: KnightModel
# the stand-in of a hero whose model is not made yet
var _figure: ScribeFigure = null
var _ring := MeshInstance3D.new()
var _foot: ShaderMaterial
var _target := CellHighlight.new()
var _path := MeshInstance3D.new()
var _line := ImmediateMesh.new()
# the walk the line was drawn for, to redraw it only when the walk changes
var _drawn: Array[Vector2i] = []


func _init(type: String = "") -> void:
	if type == "campCook":
		_knight = KnightModel.new(COOK_MODEL, {"run": "walk", "whirl": "splash"})
	elif type == "lanternScribe":
		_knight = KnightModel.new("")
		_figure = ScribeFigure.new()
		add_child(_figure)
	else:
		_knight = KnightModel.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	_body.mesh = capsule
	_body.material_override = _unshaded(TerrainPalette.HERO_BODY)
	_body.position.y = BODY_HEIGHT / 2.0
	add_child(_body)
	# the capsule stands in when the model's file is missing
	_body.visible = not _knight.loaded() and _figure == null
	add_child(_knight)
	var foot := PlaneMesh.new()
	foot.size = Vector2.ONE * RING_RADIUS * 2.0
	_ring.mesh = foot
	_ring.position.y = RING_LIFT
	_foot = PaperLook.material("hero_foot").duplicate() as ShaderMaterial
	_foot.set_shader_parameter("ring_colour", TerrainPalette.HERO_RING)
	_foot.set_shader_parameter("shade_colour", TerrainPalette.HERO_SHADE)
	_ring.material_override = _foot
	add_child(_ring)
	_path.mesh = _line
	_path.material_override = _unshaded(TerrainPalette.HERO_PATH)
	_path.top_level = true
	add_child(_path)
	_target.top_level = true
	add_child(_target)
	visible = false


## Puts the hero where the game has it (`surface_height` takes a cell and gives the top of its
## tile), the ring on when it is `selected`, and the target and the walk ahead of it. `foe` is
## the foe it holds, or null; `game_seconds` is the game time since the last call; `foe_seen`
## is where that foe is drawn (cells), if it is not where the game has it.
func sync(
	hero: Hero,
	surface_height: Callable,
	selected: bool,
	foe: Foe = null,
	game_seconds: float = 0.0,
	foe_seen := Vector2.INF
) -> void:
	visible = hero != null and (hero.alive or _knight.loaded())
	if not visible:
		_hide_walk()
		return
	_knight.show_hero(hero, foe, game_seconds, foe_seen)
	var at := BoardSpace.point_to_world(hero.x, hero.y)
	at.y = float(surface_height.call(hero.cell))
	position = at
	if _figure != null:
		_figure.show_hero(hero, _knight.facing, game_seconds)
	_foot.set_shader_parameter("ring_on", 1.0 if selected else 0.0)
	_ring.visible = hero.alive
	_ring.position = _knight.position + Vector3.UP * RING_LIFT
	if hero.path.is_empty():
		_hide_walk()
		return
	if hero.path != _drawn:
		_draw_walk(hero.path, surface_height)
	_path.visible = true


## The world points of a walk: the middle of each cell, resting `LIFT` above its tile.
static func walk_points(cells: Array[Vector2i], surface_height: Callable) -> PackedVector3Array:
	var points := PackedVector3Array()
	for cell in cells:
		var at := BoardSpace.cell_to_world(cell.x, cell.y)
		at.y = float(surface_height.call(cell)) + LIFT
		points.append(at)
	return points


## The hero felled a foe standing at `at` (cells) in one blow.
func strike_down(at: Vector2) -> void:
	_knight.strike_down(at)


## A hero that fights from afar shot at the world point `to` (x and z): it turns and throws.
func cast(to: Vector2) -> void:
	_knight.facing = KnightModel.turn_to(to - Vector2(position.x, position.z))
	if _figure != null:
		_figure.cast()


## How far the hero is drawn from where the game has it, in metres: it steps in to strike.
func drawn_offset() -> Vector3:
	return _knight.position


## Where the top of the hero's head is drawn, in the world.
func head() -> Vector3:
	return position + drawn_offset() + Vector3.UP * KnightModel.SCALE


## Whether the target marker is up.
func target_shown() -> bool:
	return _target.visible


func _draw_walk(cells: Array[Vector2i], surface_height: Callable) -> void:
	_drawn = cells.duplicate()
	_line.clear_surfaces()
	var points := walk_points(cells, surface_height)
	# a line needs two points; a one-cell walk shows only the marker
	if points.size() >= 2:
		_line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for point in points:
			_line.surface_add_vertex(point)
		_line.surface_end()
	var end := cells[cells.size() - 1]
	_target.show_cell(end, float(surface_height.call(end)), TerrainPalette.HERO_TARGET)
	_target.scale = Vector3(MARKER_SIZE, 1.0, MARKER_SIZE)


func _hide_walk() -> void:
	# idle frames come here too: do nothing, and allocate nothing, when it is already hidden
	if _drawn.is_empty() and not _path.visible:
		return
	_path.visible = false
	_target.hide_cell()
	_drawn = []
	_line.clear_surfaces()


func _unshaded(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	if colour.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
