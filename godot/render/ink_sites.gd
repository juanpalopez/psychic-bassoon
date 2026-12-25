## The ink on the tower sites still to win back (prototype): a wet blot over each, a ring that
## fills while a hero clears it, and the wave a site opens in while it is still locked.
class_name InkSites
extends Node3D

const POINTS := 40
const HEIGHT := 0.16
const RING_LIFT := 0.3
const RING_SEGMENTS := 48
const RING_COLOUR := Color(1.0, 0.85, 0.35)
const READY_COLOUR := Color(0.75, 0.45, 1.0)

var _blots := {}
var _rings := {}
var _labels := {}
var _clock := 0.0


func reset() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_blots.clear()
	_rings.clear()
	_labels.clear()


func sync(game: GameState, socket_top: Callable, seconds: float) -> void:
	_clock += seconds
	var state := game.reclaim
	for anchor: Vector2i in _blots.keys():
		if not state.is_inked(anchor):
			_shrink(anchor, seconds)
	for anchor in state.inked:
		if not _blots.has(anchor):
			_add_site(anchor, game.map.footprint, float(socket_top.call(anchor)))
		var share := state.share(anchor)
		var blot: MeshInstance3D = _blots[anchor]
		var size := lerpf(1.0, 0.45, share)
		blot.scale = blot.scale.move_toward(Vector3(size, 1.0, size), seconds * 2.0)
		var ready := state.can_clear(anchor, game.wave)
		_draw_ring(_rings[anchor], share, ready)
		var label: Label3D = _labels[anchor]
		label.visible = not ready
		if not ready:
			label.text = "Wave %d" % int(state.opens_at[anchor])


func _shrink(anchor: Vector2i, seconds: float) -> void:
	var blot: MeshInstance3D = _blots[anchor]
	blot.scale = blot.scale.move_toward(Vector3.ONE * 0.01, seconds * 2.5)
	_rings[anchor].visible = false
	_labels[anchor].visible = false
	if blot.scale.x > 0.02:
		return
	for node: Node in [blot, _rings[anchor], _labels[anchor]]:
		remove_child(node)
		node.queue_free()
	_blots.erase(anchor)
	_rings.erase(anchor)
	_labels.erase(anchor)


func _add_site(anchor: Vector2i, footprint: int, top: float) -> void:
	var at := BoardSpace.footprint_centre(anchor, footprint)
	at.y = top
	var blot := MeshInstance3D.new()
	blot.mesh = _blot_mesh(float(footprint) * 0.62, anchor.x * 31 + anchor.y * 17)
	blot.material_override = PaperLook.material("blot_ink")
	blot.position = at
	blot.scale = Vector3(0.05, 1.0, 0.05)
	add_child(blot)
	_blots[anchor] = blot
	var ring := MeshInstance3D.new()
	ring.mesh = ImmediateMesh.new()
	ring.position = at + Vector3.UP * RING_LIFT
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = look
	add_child(ring)
	_rings[anchor] = ring
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.pixel_size = 0.008
	label.outline_size = 18
	label.no_depth_test = true
	label.position = at + Vector3.UP * 0.7
	add_child(label)
	_labels[anchor] = label


## A thin pulsing ring says the site can be cleared; the thick part is how far it is.
func _draw_ring(ring: MeshInstance3D, share: float, ready: bool) -> void:
	var mesh := ring.mesh as ImmediateMesh
	mesh.clear_surfaces()
	ring.visible = ready
	if not ready:
		return
	var glow := READY_COLOUR
	glow.a = 0.55 + 0.35 * sin(_clock * 3.0)
	_arc(mesh, 1.32, 1.4, 1.0, glow)
	if share > 0.0:
		_arc(mesh, 1.2, 1.5, share, RING_COLOUR)


func _arc(mesh: ImmediateMesh, inner: float, outer: float, share: float, colour: Color) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var steps := maxi(1, int(ceil(share * RING_SEGMENTS)))
	for i in steps + 1:
		var turn := TAU * share * float(i) / float(steps) - PI / 2.0
		var out := Vector3(cos(turn), 0.0, sin(turn))
		mesh.surface_set_color(colour)
		mesh.surface_add_vertex(out * inner)
		mesh.surface_set_color(colour)
		mesh.surface_add_vertex(out * outer)
	mesh.surface_end()


## A low dome with an uneven edge, its own shape for each site.
func _blot_mesh(radius: float, salt: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rims: Array[PackedVector3Array] = []
	for level: Array in [[1.0, 0.0], [0.88, 0.75], [0.5, 1.0]]:
		var rim := PackedVector3Array()
		for i in POINTS:
			var turn := TAU * float(i) / float(POINTS)
			var wave := 0.12 * sin(turn * 3.0 + salt) + 0.09 * sin(turn * 5.0 + salt * 2.3)
			var spike := 0.12 * maxf(0.0, sin(turn * 7.0 + salt * 0.7))
			var reach := radius * float(level[0]) * (1.0 + (wave + spike) * float(level[0]))
			rim.append(Vector3(cos(turn) * reach, HEIGHT * float(level[1]), sin(turn) * reach))
		rims.append(rim)
	for k in rims.size() - 1:
		for i in POINTS:
			var j := (i + 1) % POINTS
			for point: Vector3 in [rims[k][i], rims[k][j], rims[k + 1][i]]:
				tool.add_vertex(point)
			for point: Vector3 in [rims[k][j], rims[k + 1][j], rims[k + 1][i]]:
				tool.add_vertex(point)
	for i in POINTS:
		tool.add_vertex(rims[2][i])
		tool.add_vertex(rims[2][(i + 1) % POINTS])
		tool.add_vertex(Vector3(0.0, HEIGHT * 1.1, 0.0))
	tool.index()
	tool.generate_normals()
	return tool.commit()
