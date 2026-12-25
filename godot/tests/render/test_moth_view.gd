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


func _cell(at: Vector3) -> Vector2i:
	return Vector2i((Vector2(at.x, at.z) + BoardSpace.size() / 2.0).floor())
