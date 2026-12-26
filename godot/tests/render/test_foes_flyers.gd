## How a flyer with clips is drawn: where it falls to, over what it rises, its lean and its
## shadow. No shipped flyer need have clips for this: the Scrap Goblin's stand in as one.
extends GutTest

const MODELS := preload("res://render/foes_view.gd").MODELS
const FOES := preload("res://content/foes.gd")
const FLY := 1.05
const HIGH := 2.0 * TerrainField.TERRACE_STEP


## A view whose Razor Moth is the Goblin's model, flying.
func _view() -> FoesView:
	var models := MODELS.duplicate(true)
	models["razorMoth"] = {
		"path": MODELS.scrapGoblin.path, "height": 0.8, "fly": FLY, "contrast": 1.2
	}
	var view := FoesView.new(models)
	view.spread_enabled = false
	add_child_autofree(view)
	return view


func _with_flyer() -> GameState:
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, "razorMoth", 1, 0)
	return game


func _kill(game: GameState) -> void:
	Damage.apply(game, game.foes[0], 1e9, Damage.Kind.PHYSICAL)
	game.foes.clear()


func _paint(view: FoesView, type: String) -> ShaderMaterial:
	return view.mesh_of(type).surface_get_material(0) as ShaderMaterial


## The attack clip plays only for a held foe, and a flyer need not have one.
func test_no_flying_foe_can_be_held() -> void:
	for type: String in FOES.FOE_IDS:
		if FOES.DEFS[type].get("flying", false):
			assert_false(FOES.DEFS[type].blockable, type)


func test_a_flyers_paint_has_its_contrast_and_no_darkened_foot() -> void:
	var view := _view()
	assert_eq(_paint(view, "razorMoth").get_shader_parameter("contrast"), 1.2)
	assert_eq(_paint(view, "razorMoth").get_shader_parameter("ground_contact"), 0.0)
	assert_eq(_paint(view, "scrapGoblin").get_shader_parameter("contrast"), 1.0)
	assert_null(_paint(view, "scrapGoblin").get_shader_parameter("ground_contact"))


func test_a_clip_mesh_keeps_its_vertex_colours() -> void:
	var box := BoxMesh.new().get_mesh_arrays()
	var count: int = (box[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var colours := PackedColorArray()
	colours.resize(count)
	colours.fill(Color(1.0, 0.0, 0.0, 1.0))
	var bones := PackedInt32Array()
	bones.resize(count * 4)
	var weights := PackedFloat32Array()
	for v in count:
		weights.append_array([1.0, 0.0, 0.0, 0.0])
	box[Mesh.ARRAY_COLOR] = colours
	box[Mesh.ARRAY_BONES] = bones
	box[Mesh.ARRAY_WEIGHTS] = weights
	var source := ArrayMesh.new()
	source.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box)
	var made := FoeClips.new()._flat_mesh(source)
	var kept: PackedColorArray = made.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_eq(kept.size(), count)
	assert_eq(kept[0], colours[0])


func test_a_flyer_has_one_shadow_straight_below_it_and_a_walker_none() -> void:
	var view := _view()
	var game := _with_flyer()
	FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	view.update(game, 0.0)
	assert_eq(view.flyers.shadow_count(), 1)
	view.reset()
	assert_eq(view.flyers.shadow_count(), 0)


func test_a_flyer_is_drawn_higher_over_two_terraces() -> void:
	var view := _view()
	var game := _with_flyer()
	view.update(game, 0.0)
	var level := view.drawn_position("razorMoth", 0).y
	view.flyers.surface = func(_cell: Vector2i) -> float: return HIGH
	view.update(game, 0.0)
	var up := view.drawn_position("razorMoth", 0).y - level
	assert_almost_eq(up, HIGH + FlyerDraw.FLIGHT_DIP - Board.ROAD_HEIGHT - FLY, 1e-5)
	assert_eq(view.drawn_tilt("razorMoth", 0), 0.0, "the camera's lean is not a blow")


func test_a_fallen_flyer_comes_down_to_the_water_under_it() -> void:
	var view := _view()
	view.flyers.surface = func(_cell: Vector2i) -> float: return TerrainField.WATER_HEIGHT
	var game := _with_flyer()
	view.update(game, 0.0)
	var flown := view.drawn_position("razorMoth", 0).y
	_kill(game)
	view.update(game, 0.0)
	assert_eq(view.dying_count(), 1)
	assert_eq(view.flyers.shadow_count(), 1, "still in the air")
	var die := FoeClips.from_file(MODELS.scrapGoblin.path).seconds("die")
	view.update(game, 0.0, null, die)
	var drop := TerrainField.WATER_HEIGHT - Board.ROAD_HEIGHT
	assert_almost_eq(view.drawn_position("razorMoth", 0).y - flown, drop, 0.02)
	assert_eq(view.flyers.shadow_count(), 0, "down: no spot over the body")


func test_a_fallen_flyer_comes_to_rest_on_the_ground_under_it() -> void:
	# nothing moves as it is struck, and it is all the way there when the fall is over
	assert_eq(FlyerDraw.landing_drop(TerrainField.TERRACE_STEP, 0.0, 1.0), 0.0)
	# the clip brings it down to the road: the rule adds what the ground under it differs by
	assert_almost_eq(FlyerDraw.landing_drop(Board.ROAD_HEIGHT, 1.0, 1.0), 0.0, 1e-6, "road")
	var terrace := TerrainField.TERRACE_STEP
	assert_almost_eq(
		FlyerDraw.landing_drop(terrace, 1.0, 1.0), terrace - Board.ROAD_HEIGHT, 1e-6, "terrace"
	)
	var water := TerrainField.WATER_HEIGHT
	assert_almost_eq(
		FlyerDraw.landing_drop(water, 2.0, 1.0), water - Board.ROAD_HEIGHT, 1e-6, "river"
	)
	assert_lt(FlyerDraw.landing_drop(water, 0.5, 1.0), 0.0, "on its way down")
	assert_gt(FlyerDraw.landing_drop(water, 0.5, 1.0), water - Board.ROAD_HEIGHT)


func test_a_fallen_flyer_loses_the_height_it_flew_above_its_clips() -> void:
	# a flyer is drawn higher by its spread or over high ground, which the clip knows nothing of
	assert_almost_eq(FlyerDraw.landing_drop(Board.ROAD_HEIGHT, 1.0, 1.0, 0.4), -0.4, 1e-6)


func test_a_flyer_rises_only_over_ground_it_would_fly_into() -> void:
	var terrace := TerrainField.TERRACE_STEP
	assert_eq(FlyerDraw.flight_raise(Board.ROAD_HEIGHT, 0.0, FLY, 0.8), 0.0, "road")
	assert_eq(FlyerDraw.flight_raise(TerrainField.WATER_HEIGHT, 0.0, FLY, 0.8), 0.0, "river")
	assert_eq(FlyerDraw.flight_raise(terrace, 0.0, FLY, 0.8), 0.0, "one terrace: clears it")
	var full := FlyerDraw.flight_raise(HIGH, 0.0, FLY, 0.8)
	assert_almost_eq(Board.ROAD_HEIGHT + FLY + full, HIGH + FlyerDraw.FLIGHT_DIP, 1e-6)
	assert_eq(FlyerDraw.flight_raise(HIGH, 0.8, FLY, 0.8), full, "while a wing is over it")
	var near := FlyerDraw.flight_raise(HIGH, 1.3, FLY, 0.8)
	assert_between(near, 0.01, full - 0.01, "rising before it gets there, with no jump")
	assert_eq(FlyerDraw.flight_raise(HIGH, 1.8, FLY, 0.8), 0.0, "far off")


func test_a_flyer_leans_toward_the_camera_about_its_own_middle() -> void:
	var basis := Basis(Vector3.UP, 1.1).scaled(Vector3.ONE * 1.7)
	var at := Vector3(3.0, 1.05, -2.0)
	var leaned := FlyerDraw.leaned_to_camera(basis, at, 0.2, Vector3.BACK, deg_to_rad(20.0))
	var middle := Vector3(0, 0.2, 0)
	assert_true((leaned * middle).is_equal_approx(at + basis * middle), "its middle stays")
	var up := leaned.basis.y.normalized()
	assert_almost_eq(up.angle_to(Vector3.UP), deg_to_rad(20.0), 1e-5)
	assert_gt(up.dot(Vector3.BACK), 0.0, "its top tips toward the camera")


func test_a_flyers_shadow_lies_straight_below_it_on_the_surface() -> void:
	for ground: float in [Board.ROAD_HEIGHT, TerrainField.TERRACE_STEP, TerrainField.WATER_HEIGHT]:
		var at := FlyerDraw.shadow_below(Vector3(3.0, 2.4, -2.0), ground, 0.6)
		assert_eq(Vector2(at.origin.x, at.origin.z), Vector2(3.0, -2.0))
		assert_almost_eq(at.origin.y, ground + FlyerDraw.SHADOW_LIFT, 1e-5)
		assert_almost_eq(at.basis.x.length(), 0.6, 1e-5)


func test_each_cells_height_is_asked_for_once_until_the_board_changes() -> void:
	var asked := {"times": 0}
	var ground := func(_cell: Vector2i) -> float:
		asked.times += 1
		return HIGH
	var flyer := FlyerDraw.new(1)
	autofree(flyer)
	flyer.surface = ground
	flyer.raise_at(Vector3.ZERO, FLY, 0.8)
	var first: int = asked.times
	assert_gt(first, 0)
	flyer.raise_at(Vector3.ZERO, FLY, 0.8)
	assert_eq(asked.times, first)
	flyer.surface = ground
	flyer.raise_at(Vector3.ZERO, FLY, 0.8)
	assert_eq(asked.times, first * 2)


func test_a_clip_model_glows_by_its_vertex_alpha_as_a_still_does() -> void:
	var view := _view()
	var paint := _paint(view, "razorMoth")
	assert_string_contains(paint.shader.code, "EMISSION = paint * (glow + 1.0 - COLOR.a)")
	# the clip foes have no vertex colours, so their alpha reads 1 and they do not glow more
	for type: String in ["scrapGoblin", "razorMoth"]:
		assert_null(view.mesh_of(type).surface_get_arrays(0)[Mesh.ARRAY_COLOR], type)


func test_a_flyer_killed_over_high_ground_comes_to_rest_on_it() -> void:
	var view := _view()
	var game := _with_flyer()
	view.update(game, 0.0)
	var level := view.drawn_position("razorMoth", 0).y
	view.flyers.surface = func(_cell: Vector2i) -> float: return HIGH
	view.update(game, 0.0)
	assert_gt(view.drawn_position("razorMoth", 0).y, level, "it had risen")
	_kill(game)
	view.update(game, 0.0)
	view.update(game, 0.0, null, FoeClips.from_file(MODELS.scrapGoblin.path).seconds("die"))
	# the clip is keyed over the road: only what the ground differs by, none of the rise
	var want := level + HIGH - Board.ROAD_HEIGHT
	assert_almost_eq(view.drawn_position("razorMoth", 0).y, want, 1e-5)


func test_a_flyer_leans_in_flight_and_lies_flat_when_it_has_landed() -> void:
	var view := _view()
	var game := _with_flyer()
	view.update(game, 0.0)
	var up := view.drawn_up("razorMoth", 0)
	assert_almost_eq(up.angle_to(Vector3.UP), deg_to_rad(20.0), 1e-5)
	# no camera in a test: it leans toward +Z
	assert_gt(up.z, 0.0)
	var die := FoeClips.from_file(MODELS.scrapGoblin.path).seconds("die")
	_kill(game)
	view.update(game, 0.0)
	view.update(game, 0.0, null, die * FlyerDraw.LAND_SHARE / 2.0)
	var falling := view.drawn_up("razorMoth", 0).angle_to(Vector3.UP)
	assert_between(falling, deg_to_rad(5.0), deg_to_rad(15.0), "half way down")
	view.update(game, 0.0, null, die / 2.0)
	assert_almost_eq(view.drawn_up("razorMoth", 0).angle_to(Vector3.UP), 0.0, 1e-5, "flat")


## The sim's cell (col, row) is the one the ground is asked for, at every corner of the board.
func test_the_ground_under_a_point_is_asked_of_its_own_cell() -> void:
	Game.create(42, 16, 11)
	var flyer := FlyerDraw.new(1)
	autofree(flyer)
	# each cell's height names it
	flyer.surface = func(cell: Vector2i) -> float: return cell.x + cell.y * 100.0
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(15, 0), Vector2i(0, 10), Vector2i(15, 10)]:
		for inside: Vector2 in [Vector2(0.01, 0.01), Vector2(0.99, 0.99)]:
			var at := BoardSpace.point_to_world(cell.x + inside.x, cell.y + inside.y)
			assert_eq(flyer.ground_at(at), cell.x + cell.y * 100.0, str(cell, inside))


func test_a_flyer_rises_over_the_cell_it_is_on_and_not_over_its_mirror() -> void:
	Game.create(42, 16, 11)
	var flyer := FlyerDraw.new(1)
	autofree(flyer)
	flyer.surface = func(cell: Vector2i) -> float: return HIGH if cell == Vector2i(15, 10) else 0.0
	assert_gt(flyer.raise_at(BoardSpace.point_to_world(15.5, 10.5), FLY, 0.8), 0.0)
	assert_eq(flyer.raise_at(BoardSpace.point_to_world(0.5, 0.5), FLY, 0.8), 0.0)


func test_a_fallen_flyer_folds_away_to_nothing_at_the_end() -> void:
	var end := 2.0
	assert_eq(FlyerDraw.fold_share(end - FlyerDraw.FOLD_SECONDS, end), 1.0, "whole until then")
	assert_between(FlyerDraw.fold_share(end - FlyerDraw.FOLD_SECONDS / 2.0, end), 0.2, 0.8)
	assert_almost_eq(FlyerDraw.fold_share(end, end), FlyerDraw.FOLD_LEAST, 1e-6)


func test_a_body_folds_about_where_it_lies_not_about_its_origin() -> void:
	var lies := Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 1.7), Vector3(3, 2, 1))
	var body := Vector3(0.1, -0.5, 0.2)
	var small := FlyerDraw.folded(lies, body, 0.25)
	assert_true((small * body).is_equal_approx(lies * body), "the body does not move")
	assert_almost_eq(small.basis.x.length(), 1.7 * 0.25, 1e-5)


func test_a_fallen_flyer_stays_to_fold_and_is_then_gone() -> void:
	var view := _view()
	var game := _with_flyer()
	view.update(game, 0.0)
	var whole := view.drawn_scale("razorMoth", 0)
	_kill(game)
	view.update(game, 0.0)
	var lain := FoeClips.from_file(MODELS.scrapGoblin.path).seconds("die") + FoesView.LIE_SECONDS
	view.update(game, 0.0, null, lain)
	assert_almost_eq(view.drawn_scale("razorMoth", 0), whole, 1e-5, "it lies whole first")
	view.update(game, 0.0, null, FlyerDraw.FOLD_SECONDS * 0.75)
	assert_eq(view.dying_count(), 1)
	assert_lt(view.drawn_scale("razorMoth", 0), whole * 0.5)
	view.update(game, 0.0, null, FlyerDraw.FOLD_SECONDS)
	assert_eq(view.dying_count(), 0)
