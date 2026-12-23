## The Scrap Goblin's clips: poses baked from the model, and the crowd drawn from them (#157).
extends GutTest

const GOBLIN := "res://assets/models/enemies/scrap_goblin.glb"
const SEED := 42


func _with_goblin() -> GameState:
	var game := Game.create(SEED, 16, 11)
	var foe := FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	foe.distance = 2.0
	return game


func test_the_model_has_its_clips_one_after_another() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	assert_not_null(clips)
	var used := {}
	for clip: String in ["walk", "attack", "hit", "die"]:
		assert_gt(clips.seconds(clip), 0.2, clip)
		for row in range(clips.row(clip, 0.0, false), clips.row(clip, 99.0, false) + 1):
			assert_false(used.has(row), clip)
			used[row] = true
	assert_eq(used.size(), clips.poses.get_height())


func test_a_model_without_a_skeleton_has_no_clips() -> void:
	assert_null(FoeClips.from_file("res://assets/models/enemies/corrugated_orc.glb"))
	assert_null(FoeClips.from_file("res://no/such.glb"))


func test_clips_step_twelve_times_a_second() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	var first := clips.row("walk", 0.0, true)
	assert_eq(clips.row("walk", 0.07, true), first)
	assert_eq(clips.row("walk", 0.09, true), first + 2)


## The first pose of a clip, put on by hand as the shader does.
func _posed(clips: FoeClips, clip: String) -> PackedVector3Array:
	var arrays := clips.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var custom: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var image := clips.poses.get_image()
	var row := clips.row(clip, 0.0, true)
	var out := PackedVector3Array()
	for v in points.size():
		var at := Vector3.ZERO
		for slot in 2:
			var share := custom[v * 4 + 2] if slot == 0 else 1.0 - custom[v * 4 + 2]
			for axis in 3:
				var t := image.get_pixel(int(custom[v * 4 + slot]) * 3 + axis, row)
				var p := points[v]
				at[axis] += share * (t.r * p.x + t.g * p.y + t.b * p.z + t.a)
		out.append(at)
	return out


func test_a_pose_keeps_the_body_together() -> void:
	var low := INF
	var high := -INF
	for at in _posed(FoeClips.from_file(GOBLIN), "walk"):
		low = minf(low, at.y)
		high = maxf(high, at.y)
	assert_almost_eq(low, 0.0, 0.02)
	assert_between(high, 0.8, 1.1)


func _in_clip(row: int, clip: String) -> bool:
	var clips := FoeClips.from_file(GOBLIN)
	return row >= clips.row(clip, 0.0, false) and row <= clips.row(clip, 99.0, false)


func test_the_colour_map_has_mipmaps() -> void:
	var paint := FoeClips.from_file(GOBLIN).mesh.surface_get_material(0) as ShaderMaterial
	var map := paint.get_shader_parameter("colour_map") as Texture2D
	assert_true(map.get_image().has_mipmaps())


## The nose and the scraper lead: the model looks along +Z at yaw 0, like every foe.
func test_the_posed_goblin_looks_along_z() -> void:
	var points := _posed(FoeClips.from_file(GOBLIN), "walk")
	var ahead := -INF
	var behind := INF
	for at in points:
		ahead = maxf(ahead, at.z)
		behind = minf(behind, at.z)
	assert_gt(ahead, -behind + 0.1)


func test_a_goblin_walks_and_strikes_the_guard_that_holds_it() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := _with_goblin()
	view.update(game, 0.0)
	assert_true(_in_clip(view.drawn_row("scrapGoblin", 0), "walk"))
	game.foes[0].engaged_guard_id = 3
	game.foes[0].attack_interval = 1.0
	view.update(game, 0.0)
	assert_true(_in_clip(view.drawn_row("scrapGoblin", 0), "attack"))


func test_a_killed_goblin_plays_its_death_and_goes_also_when_the_game_is_won() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := _with_goblin()
	view.update(game, 0.0)
	game.foes.clear()
	game.won = true  # no tick runs any more
	view.update(game, 0.0, null, 0.1)
	assert_eq(view.dying_count(), 1)
	assert_eq(view.visible_count("scrapGoblin"), 0, "it is not among the living")
	assert_true(_in_clip(view.drawn_row("scrapGoblin", 0), "die"))
	view.update(game, 0.0, null, 5.0)
	assert_eq(view.dying_count(), 0)


func test_a_goblin_that_got_through_does_not_fall() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := _with_goblin()
	view.update(game, 0.0)
	view.forget(game.foes[0].id)
	game.foes.clear()
	view.update(game, 0.0)
	assert_eq(view.dying_count(), 0)


func test_a_new_game_has_no_fallen() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := _with_goblin()
	view.update(game, 0.0)
	game.foes.clear()
	view.update(game, 0.0)
	assert_eq(view.dying_count(), 1)
	view.reset()
	view.update(_with_no_foe(), 0.0)
	assert_eq(view.dying_count(), 0, "not the one that lay there")
	view.update(_with_goblin(), 0.0)
	view.reset()
	view.update(_with_no_foe(), 0.0)
	assert_eq(view.dying_count(), 0, "nor the one that stood there")


## A goblin shot down keeps the way it walked while its shot flies (it stands as a ghost).
func test_a_ghost_keeps_its_heading() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var hold := HitHold.new()
	var game := _with_goblin()
	var foe := game.foes[0]
	view.update(game, 1.0, hold)
	foe.y += 0.5
	game.tick_count += 1
	view.update(game, 1.0, hold)
	assert_almost_eq(view.drawn_yaw("scrapGoblin", 0), 0.0, 1e-6)
	hold.before_tick(game)
	var shot := GameEvent.new()
	shot.kind = GameEvent.Kind.TOWER_FIRED
	foe.hp = 0.0
	foe.alive = false
	hold.hold(shot, 0.3)
	assert_true(hold.hold_kill(foe.id))
	game.foes.clear()
	game.tick_count += 1
	hold.after_tick(game)
	view.update(game, 1.0, hold)
	assert_eq(view.visible_count("scrapGoblin"), 1, "still standing")
	assert_almost_eq(view.drawn_yaw("scrapGoblin", 0), 0.0, 1e-6)


func _with_no_foe() -> GameState:
	return Game.create(SEED, 16, 11)
