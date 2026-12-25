## A stand-in for the Lantern Scribe until its real model exists: a few paper boxes with the
## approved colours (navy cap and coat, a cream scroll on the back, a cyan lantern on a staff).
class_name ScribeFigure
extends Node3D

const NAVY := Color(0.13, 0.2, 0.42)
const BLUE := Color(0.24, 0.42, 0.72)
const GOLD := Color(0.86, 0.66, 0.26)
const CREAM := Color(0.95, 0.89, 0.74)
const FACE := Color(0.88, 0.7, 0.52)
const WOOD := Color(0.45, 0.31, 0.2)
const CYAN := Color(0.35, 0.95, 0.95)

var _arm := Node3D.new()
var _clock := 0.0
var _cast := 0.0


func _init() -> void:
	# one metre tall, looking along +X as the other heroes' models do
	_box(self, Vector3(0.12, 0.12, 0.12), Vector3(0.0, 0.06, 0.09), WOOD)
	_box(self, Vector3(0.12, 0.12, 0.12), Vector3(0.0, 0.06, -0.09), WOOD)
	_box(self, Vector3(0.24, 0.32, 0.34), Vector3(0.0, 0.28, 0.0), NAVY)
	_box(self, Vector3(0.26, 0.05, 0.36), Vector3(0.0, 0.2, 0.0), GOLD)
	_box(self, Vector3(0.32, 0.3, 0.34), Vector3(0.0, 0.59, 0.0), FACE)
	_box(self, Vector3(0.36, 0.1, 0.38), Vector3(0.0, 0.77, 0.0), NAVY)
	_box(self, Vector3(0.12, 0.03, 0.38), Vector3(0.2, 0.73, 0.0), BLUE)
	for side: float in [-1.0, 1.0]:
		_box(
			self,
			Vector3(0.02, 0.06, 0.05),
			Vector3(0.165, 0.61, 0.08 * side),
			Color(0.1, 0.07, 0.06)
		)
	var scroll := CylinderMesh.new()
	scroll.top_radius = 0.1
	scroll.bottom_radius = 0.1
	scroll.height = 0.62
	var roll := _part(self, scroll, Vector3(-0.2, 0.42, 0.0), CREAM)
	roll.rotation.x = PI / 2.0
	_arm.position = Vector3(0.08, 0.36, 0.24)
	add_child(_arm)
	_box(_arm, Vector3(0.04, 0.8, 0.04), Vector3(0.06, 0.05, 0.0), WOOD)
	_box(_arm, Vector3(0.2, 0.04, 0.2), Vector3(0.06, 0.68, 0.0), GOLD)
	var lantern := _box(_arm, Vector3(0.16, 0.2, 0.16), Vector3(0.06, 0.56, 0.0), CYAN)
	lantern.material_override = PaperLook.magic(CYAN)
	scale = Vector3.ONE * KnightModel.SCALE


## The staff dips forward on a shot.
func cast() -> void:
	_cast = 1.0


## Steps the simple motion: a hop while it walks, a sway while it stands.
func show_hero(hero: Hero, facing: float, game_seconds: float) -> void:
	_clock += game_seconds
	_cast = maxf(0.0, _cast - game_seconds * 3.0)
	visible = hero.alive
	rotation.y = facing
	var walking := not hero.path.is_empty()
	position.y = absf(sin(_clock * 9.0)) * 0.08 if walking else 0.0
	rotation.x = sin(_clock * 9.0) * 0.08 if walking else 0.0
	_arm.rotation.z = -0.9 * _cast + 0.04 * sin(_clock * 2.0)


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(parent, mesh, at, colour)


func _part(parent: Node3D, mesh: Mesh, at: Vector3, colour: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.material_override = PaperLook.paper(colour)
	parent.add_child(part)
	return part
