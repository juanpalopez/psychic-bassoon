## The real Razor Moth in the view: its flap rate and where its body comes to rest.
extends GutTest

const MOTH := "res://assets/models/enemies/razor_moth.glb"
const FOES := preload("res://content/foes.gd")
const LAYOUT := preload("res://content/valley/layout_rules.gd")


## One round of its flight at the pace the game board gives it takes as long as the clip.
func test_the_moth_flaps_at_the_rate_it_was_keyed_at() -> void:
	var clips := FoeClips.from_file(MOTH)
	var speed: float = FOES.DEFS["razorMoth"].speed * LAYOUT.FOE_PACE
	var stride: float = FoesView.MODELS["razorMoth"].stride
	assert_almost_eq(stride / speed, clips.seconds("walk"), 0.05)


## Its death clip carries the body away from the foe's point, so the ground it lands on is the
## ground under the body: here only that cell is a terrace.
func test_the_dead_moth_lies_on_the_ground_under_its_body() -> void:
	var view := FoesView.new()
	view.spread_enabled = false
	add_child_autofree(view)
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, "razorMoth", 1, 0)
	var foe: Foe = game.foes[0]
	# near the edge of its cell: the body drifts ahead (+x) into the next one
	foe.x = 5.9
	foe.y = 4.5
	view.update(game, 0.0)
	var clips := FoeClips.from_file(MOTH)
	var scale := view.drawn_scale("razorMoth", 0)
	var turn := Basis(Vector3.UP, view.drawn_yaw("razorMoth", 0))
	var drift := turn * clips.end_centre("die") * scale
	var point := view.drawn_position("razorMoth", 0)
	var body := _cell(point + drift)
	assert_ne(body, _cell(point), "the body lies in another cell than the foe's point")
	view.flyers.surface = func(cell: Vector2i) -> float:
		return TerrainField.TERRACE_STEP if cell == body else Board.ROAD_HEIGHT
	Damage.apply(game, foe, 1e9, Damage.Kind.PHYSICAL)
	game.foes.clear()
	view.update(game, 0.0)
	view.update(game, 0.0, null, clips.seconds("die"))
	var low := INF
	for at in clips.posed(clips.row("die", 99.0, false)):
		low = minf(low, at.y)
	var rests := view.drawn_position("razorMoth", 0).y + low * scale
	assert_almost_eq(rests, TerrainField.TERRACE_STEP, 0.02)


## The culling's sphere holds the Moth wherever its clips and its fall put it, over the road, a
## terrace and the river.
func test_the_culling_holds_every_pose_of_the_moth_flying_falling_and_lying() -> void:
	var clips := FoeClips.from_file(MOTH)
	for ground: float in [Board.ROAD_HEIGHT, 2.0 * TerrainField.TERRACE_STEP, -1.05]:
		var view := FoesView.new()
		view.spread_enabled = false
		add_child_autofree(view)
		view.flyers.surface = func(_cell_of: Vector2i) -> float: return ground
		var game := Game.create(42, 16, 11)
		FoeSpawner.spawn(game, "razorMoth", 1, 0)
		view.update(game, 0.0)
		var model: Dictionary = view._models["razorMoth"]
		var turn := Basis(Vector3.UP, view.drawn_yaw("razorMoth", 0))
		var basis := turn.scaled(Vector3.ONE * float(model.scale))
		var flying := FlyerDraw.leaned_to_camera(
			basis,
			view.drawn_position("razorMoth", 0),
			model.middle,
			FlyerDraw.toward_camera(view),
			FlyerDraw.LEAN
		)
		var far := 0.0
		for clip: String in ["walk", "hit"]:
			for row in range(clips.row(clip, 0.0, false), clips.row(clip, 99.0, false) + 1):
				far = maxf(far, _farthest(clips, row, flying, view._middles[game.foes[0].id]))
		assert_lt(far, float(model.reach), "flying over %.2f" % ground)
		Damage.apply(game, game.foes[0], 1e9, Damage.Kind.PHYSICAL)
		game.foes.clear()
		view.update(game, 0.0)
		far = 0.0
		while view.dying_count() > 0:
			var fallen: Dictionary = view._dying[0]
			var lies := view._fallen_flyer(fallen, basis)
			var row := clips.row("die", fallen.age, false)
			far = maxf(far, _farthest(clips, row, lies, view._fallen_middle(fallen, lies)))
			view.update(game, 0.0, null, 0.05)
		assert_lt(far, float(model.reach), "falling and lying on %.2f" % ground)


## How far from `middle` the farthest point of one pose drawn at `at` is.
func _farthest(clips: FoeClips, row: int, at: Transform3D, middle: Vector3) -> float:
	var far := 0.0
	for point in clips.posed(row):
		far = maxf(far, (at * point).distance_to(middle))
	return far


func _cell(at: Vector3) -> Vector2i:
	return Vector2i((Vector2(at.x, at.z) + BoardSpace.size() / 2.0).floor())
