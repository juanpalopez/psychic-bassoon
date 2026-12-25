## The finished foe models, each one mesh with its own painted map: the stills with no clips yet,
## and the Razor Moth, which flies. Its rest mesh looks along the file's own axis, so what it
## shows is measured on its poses.
extends GutTest

const MODELS := preload("res://render/foes_view.gd").MODELS
## Per foe: the fewest and most triangles its model may have.
## The Moth's floor is under its 800 budget: two flat wings and a small body need no more
## than its 760 triangles.
const TRIANGLES := {
	"inkShaman": Vector2i(800, 1400),
	"cardboardGolem": Vector2i(3000, 5000),
	"razorMoth": Vector2i(600, 1200),
}
## The width of each one's painted map (the unit tickets' texture budgets).
const MAP_WIDTH := {"inkShaman": 512, "cardboardGolem": 1024, "razorMoth": 512}
## How far a model's middle may sit from its own origin, in model units: the view turns and
## places it by that origin, so a model exported off it walks beside the road.
const OFF_CENTRE := 0.2
const STILL := ["inkShaman", "cardboardGolem"]
## How far under a Goblin's head the Moth's wing tips go at the bottom of a beat (cells).
const GOBLIN_DIP := 0.13


func _view() -> FoesView:
	var view := FoesView.new()
	view.spread_enabled = false
	add_child_autofree(view)
	return view


func _arrays(view: FoesView, type: String) -> Array:
	return view.mesh_of(type).surface_get_arrays(0)


## Where on average the points that glow are (the map's glow is marked in the vertex alpha).
func _glow_centre(view: FoesView, type: String) -> Vector3:
	var arrays := _arrays(view, type)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var sum := Vector3.ZERO
	var count := 0
	for i in points.size():
		if colours[i].a < 0.99:
			sum += points[i]
			count += 1
	assert_gt(count, 0, type + " has something that glows")
	return sum / maxi(count, 1)


func test_each_model_is_one_mesh_in_the_triangle_budget() -> void:
	var view := _view()
	for type: String in TRIANGLES:
		assert_true(view.uses_model(type), type)
		var mesh := view.mesh_of(type)
		assert_eq(mesh.get_surface_count(), 1, type)
		var indices: PackedInt32Array = _arrays(view, type)[Mesh.ARRAY_INDEX]
		assert_between(indices.size() / 3, TRIANGLES[type].x, TRIANGLES[type].y, type)


func test_a_still_has_no_clips_yet_and_the_moth_has_its_own() -> void:
	for type: String in STILL:
		assert_null(FoeClips.from_file(MODELS[type].path), type)
	var moth := FoeClips.from_file(MODELS.razorMoth.path)
	assert_not_null(moth)
	# slow, even flaps (owner) and a fall like a leaf's; the Moth never attacks
	assert_almost_eq(moth.seconds("walk"), 40.0 / FoeClips.RATE, 1e-5)
	assert_almost_eq(moth.seconds("die"), 33.0 / FoeClips.RATE, 1e-5)
	assert_gt(moth.seconds("hit"), 0.5)


func test_each_model_wears_its_own_map_with_mipmaps() -> void:
	var view := _view()
	for type: String in TRIANGLES:
		var paint := view.mesh_of(type).surface_get_material(0) as ShaderMaterial
		var look := "painted_map" if type in STILL else "painted_clips"
		assert_eq(paint.shader, PaperLook.material(look).shader, type)
		var map := paint.get_shader_parameter("colour_map") as Texture2D
		assert_true(map.get_image().has_mipmaps(), type)
		assert_eq(map.get_width(), MAP_WIDTH[type], type)


func test_each_model_is_imported_with_its_clips_frame_rate() -> void:
	for type: String in TRIANGLES:
		var config := ConfigFile.new()
		assert_eq(config.load(MODELS[type].path + ".import"), OK, type)
		assert_eq(float(config.get_value("params", "animation/fps")), FoeClips.RATE, type)
		assert_eq(int(config.get_value("params", "gltf/embedded_image_handling")), 3, type)


## The view trusts the file for this: the next test only checks that it lifts what it is given.
func test_each_still_is_exported_with_its_feet_on_its_origin() -> void:
	var view := _view()
	for type: String in STILL:
		var box := view.mesh_of(type).get_aabb()
		assert_almost_eq(box.position.y, 0.0, 0.01, type)
		assert_almost_eq(box.get_center().x, 0.0, OFF_CENTRE, type)
		assert_almost_eq(box.get_center().z, 0.0, OFF_CENTRE, type)


func test_a_still_on_the_ground_stands_on_the_road() -> void:
	var view := _view()
	var game := Game.create(42, 16, 11)
	for type: String in ["inkShaman", "cardboardGolem"]:
		FoeSpawner.spawn(game, type, 1, 0)
	view.update(game, 0.0)
	for type: String in ["inkShaman", "cardboardGolem"]:
		var scale := view.drawn_scale(type, 0)
		var low := view.mesh_of(type).get_aabb().position.y * scale
		assert_almost_eq(view.drawn_position(type, 0).y + low, FoesView.GROUND, 1e-5, type)


## Yaw 0 looks along +Z, so the right hand, which holds the glowing bottle, is at -X.
func test_the_shaman_faces_z_with_its_bottle_in_the_right_hand() -> void:
	var view := _view()
	var box := view.mesh_of("inkShaman").get_aabb()
	assert_gt(box.size.x, box.size.z, "wider than deep")
	assert_lt(_glow_centre(view, "inkShaman").x, -0.2)


## The eyes are the golem's only light, so they show which way it faces.
func test_the_golem_looks_along_z() -> void:
	var eyes := _glow_centre(_view(), "cardboardGolem")
	assert_gt(eyes.z, 0.05)
	assert_almost_eq(eyes.x, 0.0, 0.05)


## The box of each pose of a Moth clip, in model units, turned to look along +Z as it is drawn.
func _poses(clip: String) -> Array[AABB]:
	var clips := FoeClips.from_file(MODELS.razorMoth.path)
	var boxes: Array[AABB] = []
	for row in range(clips.row(clip, 0.0, false), clips.row(clip, 99.0, false) + 1):
		var points := clips.posed(row)
		var box := AABB(points[0], Vector3.ZERO)
		for point in points:
			box = box.expand(point)
		boxes.append(box)
	return boxes


## A view with one Moth drawn in it.
func _with_moth() -> FoesView:
	var view := _view()
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, "razorMoth", 1, 0)
	view.update(game, 0.0)
	return view


## How far over the road a point of the model at height `y` is drawn.
func _over_road(view: FoesView, y: float) -> float:
	var origin := view.drawn_position("razorMoth", 0).y
	return origin + y * view.drawn_scale("razorMoth", 0) - FoesView.GROUND


## It rests (the first pose of its hit) with its feet on its origin and its middle over it, 1.05
## over the road. Its wings beat, so its lowest point moves: never further under that than the view
## allows for where it rises over high ground.
func test_the_moth_flies_over_the_road() -> void:
	var view := _with_moth()
	var rest := _poses("hit")[0]
	assert_almost_eq(rest.position.y, 0.0, 0.01)
	assert_almost_eq(rest.get_center().x, 0.0, OFF_CENTRE)
	assert_almost_eq(rest.get_center().z, 0.0, OFF_CENTRE)
	assert_almost_eq(_over_road(view, rest.position.y), 1.05, 0.01)
	var low := INF
	for box in _poses("walk"):
		low = minf(low, _over_road(view, box.position.y))
	assert_between(low, 1.05 - FlyerDraw.FLIGHT_DIP, 1.05)


## Its wings span 1.68 cells on the board (1.4 times the first still; owner); in flight they
## sweep down and past level.
func test_the_moth_is_as_wide_as_designed() -> void:
	var view := _with_moth()
	var scale := view.drawn_scale("razorMoth", 0)
	assert_almost_eq(view.mesh_of("razorMoth").get_aabb().size.z * scale, 1.68, 0.01)
	var widest := 0.0
	for box in _poses("walk"):
		widest = maxf(widest, box.size.x * scale)
	assert_between(widest, 1.68, 1.8)


## On every pose of its flight it is over a Goblin's head, but for the known dip of its wings at
## the bottom of a beat; and a road wide enough for foes side by side shows a curb beside it.
func test_the_moth_clears_a_goblin_and_is_narrower_than_the_road() -> void:
	var view := _view()
	var game := Game.create(42, 16, 11)
	for type: String in ["scrapGoblin", "razorMoth"]:
		FoeSpawner.spawn(game, type, 1, 0)
	view.update(game, 0.0)
	var goblin := view.mesh_of("scrapGoblin").get_aabb()
	var head := view.drawn_position("scrapGoblin", 0).y - FoesView.GROUND
	head += goblin.end.y * view.drawn_scale("scrapGoblin", 0)
	var road: float = preload("res://content/valley/road_rules.gd").ROAD_WIDTH_CELLS
	for box in _poses("walk"):
		assert_gt(_over_road(view, box.position.y), head - GOBLIN_DIP)
		assert_lt(box.size.x * view.drawn_scale("razorMoth", 0), road)


## Its wings spread across +X, and the head leans forward, so the tips of the feelers, its
## highest points at rest, are ahead (+Z).
func test_the_moth_looks_along_z() -> void:
	var clips := FoeClips.from_file(MODELS.razorMoth.path)
	# the first pose of the hit is the rest pose
	var points := clips.posed(clips.row("hit", 0.0, false))
	var box := _poses("hit")[0]
	assert_gt(box.size.x, box.size.z, "wider than long")
	var tips := 0
	for at in points:
		if at.y > box.end.y - 0.01:
			tips += 1
			assert_gt(at.z, 0.0)
	assert_gt(tips, 0)


## A headless run draws nothing, so the glow and the hurt tint are read from the shader.
func test_a_mapped_model_glows_by_its_alpha_and_darkens_when_hurt() -> void:
	var paint := _view().mesh_of("inkShaman").surface_get_material(0) as ShaderMaterial
	assert_eq(paint.get_shader_parameter("lift"), 0.9)
	assert_eq(paint.get_shader_parameter("glow"), 0.1)
	assert_string_contains(paint.shader.code, "* lift * COLOR.rgb")
	assert_string_contains(paint.shader.code, "EMISSION = paint * (glow + 1.0 - COLOR.a)")


func test_the_shaman_is_drawn_at_the_height_the_owner_chose() -> void:
	var view := _view()
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, "inkShaman", 1, 0)
	view.update(game, 0.0)
	var tall := view.mesh_of("inkShaman").get_aabb().size.y * view.drawn_scale("inkShaman", 0)
	assert_almost_eq(tall, 1.33 * UnitSize.DRAWN, 1e-5)


func test_every_surface_of_a_mapped_model_keeps_its_map() -> void:
	var mesh := ArrayMesh.new()
	for i in 2:
		var picture := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(picture)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
		mesh.surface_set_material(i, material)
	var dressed := PaperLook.dress_mapped(mesh)
	for i in 2:
		var paint := dressed.surface_get_material(i) as ShaderMaterial
		assert_not_null(paint, str(i))
		assert_eq(paint.shader, PaperLook.material("painted_map").shader, str(i))


func test_a_surface_with_no_map_is_dressed_as_dress_would() -> void:
	var picture := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	var mapped := StandardMaterial3D.new()
	mapped.albedo_texture = ImageTexture.create_from_image(picture)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color.RED
	var mesh := ArrayMesh.new()
	for material: StandardMaterial3D in [plain, mapped]:
		var i := mesh.get_surface_count()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, BoxMesh.new().get_mesh_arrays())
		mesh.surface_set_material(i, material)
	var dressed := PaperLook.dress_mapped(mesh)
	assert_eq(dressed.surface_get_material(0), PaperLook.look_for(plain))
	var paint := dressed.surface_get_material(1) as ShaderMaterial
	assert_eq(paint.shader, PaperLook.material("painted_map").shader)


## The game spreads flyers in height; the Moth is drawn that much over its own 1.05.
func test_the_moth_is_lifted_by_its_place_in_the_crowd() -> void:
	var view := FoesView.new()
	add_child_autofree(view)
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, "razorMoth", 1, 0)
	view.update(game, 0.0)
	var lift := FoeSpread.offset(game.foes[0].id, Vector2.RIGHT, true).y
	assert_gt(lift, 0.0)
	var low := view.mesh_of("razorMoth").get_aabb().position.y * view.drawn_scale("razorMoth", 0)
	var want := FoesView.GROUND + 1.05 + lift
	assert_almost_eq(view.drawn_position("razorMoth", 0).y + low, want, 1e-5)


func test_the_moths_health_bar_is_over_it() -> void:
	var view := _view()
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, "razorMoth", 1, 0)
	game.foes[0].hp = game.foes[0].max_hp / 2.0
	view.update(game, 0.0)
	var top := view.mesh_of("razorMoth").get_aabb().end.y * view.drawn_scale("razorMoth", 0)
	var head := view.drawn_position("razorMoth", 0).y + top
	var bars := view.get_node("HealthBars") as FoeBars
	var above := bars.drawn_position(0).y - head
	assert_almost_eq(above, FoeBars.LIFT + bars.drawn_size_of(0).y / 2.0, 1e-5)


## Its look draws front faces only, so each wing is closed: every edge of a triangle is run
## the other way by another one.
func test_the_moths_mesh_is_closed() -> void:
	var view := _view()
	var arrays := _arrays(view, "razorMoth")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var edges := {}
	for i in range(0, indices.size(), 3):
		for k in 3:
			var from := Vector3i((points[indices[i + k]] * 10000.0).round())
			var to := Vector3i((points[indices[i + (k + 1) % 3]] * 10000.0).round())
			edges[[from, to]] = edges.get([from, to], 0) + 1
	var open := 0
	for edge: Array in edges:
		if edges.get([edge[1], edge[0]], 0) != edges[edge]:
			open += 1
	assert_eq(open, 0)


func test_the_moths_body_lies_well_under_its_origin_when_it_has_fallen() -> void:
	var clips := FoeClips.from_file(MODELS.razorMoth.path)
	var body := clips.end_centre("die")
	assert_true(body.is_equal_approx(_poses("die")[-1].get_center()))
	assert_lt(body.y, -0.4, "a fold about the origin would lift it")
