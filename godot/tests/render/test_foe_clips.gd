## The Scrap Goblin's clips: poses baked from the model, and the crowd drawn from them (#157).
extends GutTest

const GOBLIN := "res://assets/models/enemies/scrap_goblin.glb"
const SEED := 42


func _with_goblin() -> GameState:
	var game := Game.create(SEED, 16, 11)
	var foe := FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	foe.distance = 2.0
	return game


func test_the_model_has_its_clips_and_a_pose_a_row() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	assert_not_null(clips)
	for clip: String in ["walk", "attack", "hit", "die"]:
		assert_true(clips.has_clip(clip), clip)
		assert_lt(clips.row(clip, 99.0, false), clips.poses.get_height(), clip)


func test_a_model_without_a_skeleton_has_no_clips() -> void:
	assert_null(FoeClips.from_file("res://assets/models/enemies/corrugated_orc.glb"))
	assert_null(FoeClips.from_file("res://no/such.glb"))


func test_clips_step_twelve_times_a_second() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	var first := clips.row("walk", 0.0, true)
	assert_eq(clips.row("walk", 0.07, true), first)
	assert_eq(clips.row("walk", 0.09, true), first + 2)


## The first pose put on by hand: every vertex stays near the body and the feet on the ground.
func test_a_pose_keeps_the_body_together() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	var arrays := clips.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var custom: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var image := clips.poses.get_image()
	var row := clips.row("walk", 0.0, true)
	var low := INF
	var high := -INF
	for v in points.size():
		var at := Vector3.ZERO
		for slot in 2:
			var share := custom[v * 4 + 2] if slot == 0 else 1.0 - custom[v * 4 + 2]
			for axis in 3:
				var t := image.get_pixel(int(custom[v * 4 + slot]) * 3 + axis, row)
				var p := points[v]
				at[axis] += share * (t.r * p.x + t.g * p.y + t.b * p.z + t.a)
		low = minf(low, at.y)
		high = maxf(high, at.y)
	assert_almost_eq(low, 0.0, 0.02)
	assert_between(high, 0.8, 1.1)


func test_a_killed_goblin_plays_its_death_and_goes() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := _with_goblin()
	view.update(game, 0.0)
	game.foes.clear()
	view.update(game, 0.0)
	assert_eq(view.dying_count(), 1)
	assert_eq(view.visible_count("scrapGoblin"), 0, "it is not among the living")
	game.tick_count += 60
	view.update(game, 0.0)
	assert_eq(view.dying_count(), 0)


func test_a_goblin_that_got_through_does_not_fall() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := _with_goblin()
	view.update(game, 0.0)
	view.forget(game.foes[0].id)
	game.foes.clear()
	view.update(game, 0.0)
	assert_eq(view.dying_count(), 0)
