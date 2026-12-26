## The Scrap Goblin's clips: poses baked from the model, and the crowd drawn from them (#157).
extends GutTest

const GOBLIN := "res://assets/models/enemies/scrap_goblin.glb"
const ORC := "res://assets/models/enemies/corrugated_orc.glb"
const SEED := 42
const FOES := preload("res://content/foes.gd")
const LAYOUT := preload("res://content/valley/layout_rules.gd")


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
	# the Heartstone never gets a skeleton (a still foe may, once its clips come)
	var heartstone := Board.HEARTSTONE_MODEL
	assert_not_null(ModelLoader.mesh(heartstone), "a model that is there")
	assert_null(FoeClips.from_file(heartstone))
	assert_null(FoeClips.from_file("res://no/such.glb"))


func test_clips_play_every_keyed_pose_at_twenty_four_a_second() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	var first := clips.row("walk", 0.0, true)
	assert_eq(clips.row("walk", 0.04, true), first, "held, not blended")
	for frame in 16:
		assert_eq(clips.row("walk", frame / 24.0, true), first + frame)


## The first pose of a clip, put on by hand as the shader does.
func _posed(clips: FoeClips, clip: String) -> PackedVector3Array:
	return _posed_row(clips, clips.row(clip, 0.0, true))


func _posed_row(clips: FoeClips, row: int) -> PackedVector3Array:
	var arrays := clips.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var custom: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var image := clips.poses.get_image()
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


## The pose `frame` of a clip, as the shader puts it on (every keyed frame, not only the stepped).
func _frame(clips: FoeClips, clip: String, frame: int) -> PackedVector3Array:
	return _posed_row(clips, clips.row(clip, 0.0, false) + frame)


## A goblin's size on the board, per model metre.
func _drawn_scale(clips: FoeClips) -> float:
	return (
		float(FoesView.MODELS["scrapGoblin"].height) * UnitSize.DRAWN / clips.mesh.get_aabb().size.y
	)


## The stride in the view's table is the one the clip was keyed for, so a sole on the road
## stays where it was put while the body walks on over it.
func test_the_planted_feet_of_the_walk_do_not_slide() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	var frames := int(round(clips.seconds("walk") * FoeClips.RATE))
	var stride: float = FoesView.MODELS["scrapGoblin"].stride
	var travel := stride / frames / _drawn_scale(clips)
	var drifts: Array[float] = []
	var before := _frame(clips, "walk", 0)
	for frame in range(1, frames + 1):
		var now := _frame(clips, "walk", frame)
		for v in now.size():
			if before[v].y < 0.006 and now[v].y < 0.006:
				drifts.append(absf(now[v].z - before[v].z + travel))
		before = now
	drifts.sort()
	assert_gt(drifts.size(), frames, "a sole is on the road most of the walk")
	assert_lt(drifts[drifts.size() / 2], travel * 0.1, "median slip a frame, model metres")


## One walk round at the pace the game board gives a goblin takes as long as the clip.
func test_the_walk_plays_at_the_speed_it_was_keyed_at() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	var speed: float = FOES.DEFS["scrapGoblin"].speed * LAYOUT.FOE_PACE
	var stride: float = FoesView.MODELS["scrapGoblin"].stride
	assert_almost_eq(stride / speed, clips.seconds("walk"), 0.05)


## The scraper is furthest out on the pose the view shows when the game deals the blow.
func test_the_blade_lands_where_the_view_expects_it() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	var frames := int(round(clips.seconds("attack") * FoeClips.RATE))
	var rest: PackedVector3Array = clips.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var reach: Array[float] = []
	for frame in frames:
		var points := _frame(clips, "attack", frame)
		var ahead := -INF
		for v in points.size():
			if rest[v].z > 0.48:  # the scraper, held out to the right in the rest pose
				ahead = maxf(ahead, points[v].z)
		reach.append(ahead)
	var strike := int(round(FoesView.STRIKE_AT * frames))
	assert_gt(reach[strike], reach.max() - 0.02)
	assert_lt(reach[strike - 2], reach[strike] - 0.15, "and it got there fast")


func _height(points: PackedVector3Array) -> float:
	var high := -INF
	for at in points:
		high = maxf(high, at.y)
	return high


func test_a_dead_goblin_ends_flat_on_the_road_and_soon_goes() -> void:
	var clips := FoeClips.from_file(GOBLIN)
	var frames := int(round(clips.seconds("die") * FoeClips.RATE))
	var last := _frame(clips, "die", frames)
	assert_lt(_height(last), 0.6 * _height(_frame(clips, "die", 0)))
	for frame in frames + 1:
		for at in _frame(clips, "die", frame):
			assert_gt(at.y, -0.02, "nothing under the road at frame %d" % frame)
	assert_between(clips.seconds("die") + FoesView.LIE_SECONDS, 0.7, 1.2)
	# it is already down half a second in
	var seen := clips.row("die", 0.5, false) - clips.row("die", 0.0, false)
	assert_lt(_height(_frame(clips, "die", seen)), 0.6 * _height(_frame(clips, "die", 0)))


## Poses are held, so an import at another rate would show an earlier one at the blow.
func test_foes_are_imported_at_the_rate_their_poses_are_baked_at() -> void:
	# the frames each clip is keyed at in Blender
	var keyed := {
		GOBLIN: {"walk": 16, "attack": 20, "hit": 8, "die": 20},
		ORC: {"walk": 48, "attack": 40, "hit": 10, "die": 30},
	}
	for model: String in keyed:
		var config := ConfigFile.new()
		assert_eq(config.load(model + ".import"), OK)
		assert_eq(float(config.get_value("params", "animation/fps")), FoeClips.RATE)
		var clips := FoeClips.from_file(model)
		for clip: String in keyed[model]:
			var frames := clips.seconds(clip) * FoeClips.RATE
			assert_almost_eq(frames, float(keyed[model][clip]), 0.001, model + " " + clip)


## A model metre of the orc is this many cells on the board.
func _orc_scale(clips: FoeClips) -> float:
	return (
		float(FoesView.MODELS["corrugatedOrc"].height)
		* UnitSize.DRAWN
		/ clips.mesh.get_aabb().size.y
	)


func test_the_orc_has_its_clips_and_walks_at_its_pace() -> void:
	var clips := FoeClips.from_file(ORC)
	assert_not_null(clips)
	for clip: String in ["walk", "attack", "hit", "die"]:
		assert_gt(clips.seconds(clip), 0.2, clip)
	var speed: float = FOES.DEFS["corrugatedOrc"].speed * LAYOUT.FOE_PACE
	var stride: float = FoesView.MODELS["corrugatedOrc"].stride
	# the clip plays by distance, so a faster orc turns it over sooner with no slide; past about
	# 1.4 times the keyed pace the steps would look hurried and the walk should be keyed again
	assert_between(clips.seconds("walk") * speed / stride, 0.9, 1.4)
	assert_almost_eq(clips.seconds("attack"), FOES.DEFS["corrugatedOrc"].attack_interval, 0.1)


func test_the_orcs_soles_do_not_slide() -> void:
	var clips := FoeClips.from_file(ORC)
	var frames := int(round(clips.seconds("walk") * FoeClips.RATE))
	var travel: float = FoesView.MODELS["corrugatedOrc"].stride / frames / _orc_scale(clips)
	var drifts: Array[float] = []
	var before := _frame(clips, "walk", 0)
	for frame in range(1, frames + 1):
		var now := _frame(clips, "walk", frame)
		for v in now.size():
			if before[v].y < 0.006 and now[v].y < 0.006:
				drifts.append(absf(now[v].z - before[v].z + travel))
		before = now
	drifts.sort()
	assert_gt(drifts.size(), frames, "a sole is on the road most of the walk")
	assert_lt(drifts[drifts.size() / 2], travel * 0.1, "median slip a frame, model metres")


func test_a_dead_orc_ends_low_on_the_road_and_soon_goes() -> void:
	var clips := FoeClips.from_file(ORC)
	var frames := int(round(clips.seconds("die") * FoeClips.RATE))
	var standing := _height(_frame(clips, "die", 0))
	assert_lt(_height(_frame(clips, "die", frames)), 0.75 * standing)
	for frame in frames + 1:
		for at in _frame(clips, "die", frame):
			# the fall as approved dips 2.5 cm of a 1 m model at frame 17, inside the road
			assert_gt(at.y, -0.03, "nothing under the road at frame %d" % frame)
	assert_between(clips.seconds("die") + FoesView.LIE_SECONDS, 0.7, 1.6)


func test_the_orcs_blow_lands_where_the_view_expects_it() -> void:
	var clips := FoeClips.from_file(ORC)
	var frames := int(round(clips.seconds("attack") * FoeClips.RATE))
	var reach: Array[float] = []
	for frame in frames:
		var ahead := -INF
		for at in _frame(clips, "attack", frame):
			ahead = maxf(ahead, at.z)
		reach.append(ahead)
	var strike := int(round(FoesView.STRIKE_AT * frames))
	assert_gt(reach[strike], reach.max() - 0.05)
	assert_lt(reach[strike - 1], reach[strike] - 0.15, "and it got there fast")
