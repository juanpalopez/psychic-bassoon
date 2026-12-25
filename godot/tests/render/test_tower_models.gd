## Towers are drawn with the owner's papercraft models (`assets-src/papercraft/`), scaled a
## little bigger each tier, wearing the papercraft looks and playing their stop-motion clips;
## a missing file leaves the box.
extends GutTest

const SCENE := preload("res://render/tower_view.tscn")
const TOWERS := preload("res://content/towers.gd")
## The clip each tower plays when the game asks it to act. The Prism Spire has no clips: its
## top turns for as long as its beam holds a foe (`SpireMotion`).
const ACTIONS := {
	"spoolGuard": "fire", "thimbleMortar": "fire", "guardTent": "deploy", "messTent": "serve"
}


func _tower(level: int, type: String) -> Tower:
	var tower := Tower.new()
	tower.id = 1
	tower.type = type
	tower.col = 3
	tower.row = 6
	tower.level = level
	return tower


func _view(level: int, type: String, look: TowerLook = null, footprint: int = 2) -> TowerView:
	var view := SCENE.instantiate() as TowerView
	add_child_autofree(view)
	view.setup(
		_tower(level, type), look if look != null else TowerLooks.for_type(type), 0.3, footprint
	)
	return view


## The meshes that came with the model; the Spire's halo is light, not a part, and is hidden asleep.
func _meshes(node: Node, found: Array[MeshInstance3D] = []) -> Array[MeshInstance3D]:
	if node is MeshInstance3D and node.name != &"Halo":
		found.append(node)
	for child in node.get_children():
		_meshes(child, found)
	return found


func test_every_tower_look_names_an_existing_model() -> void:
	for id in TOWERS.TOWER_IDS:
		var look := TowerLooks.for_type(id)
		assert_ne(look.model_path, "", id)
		assert_true(ResourceLoader.exists(look.model_path), look.model_path)
		assert_gt(look.model_scale, 0.0, id)


func test_a_tower_is_drawn_with_its_model_and_not_the_box() -> void:
	for id in TOWERS.TOWER_IDS:
		var view := _view(0, id)
		assert_true(view.has_model(), id)
		assert_not_null(view.get_node_or_null("Model"), id)
		assert_null((view.get_node("Body") as MeshInstance3D).mesh, "no box for %s" % id)


func test_a_model_is_at_most_three_animated_parts() -> void:
	for id in TOWERS.TOWER_IDS:
		var parts := _meshes(_view(0, id).get_node("Model"))
		# the Thimble Mortar also moves its two paper balls, which share one mesh
		assert_between(parts.size(), 1, 5 if id == "thimbleMortar" else 3, id)


func test_every_part_wears_a_papercraft_shader_in_one_surface() -> void:
	for id in TOWERS.TOWER_IDS:
		for part in _meshes(_view(0, id).get_node("Model")):
			var surfaces := part.mesh.get_surface_count()
			# one craft surface a part, and the glass marble's shell beside it
			assert_between(surfaces, 1, 2, "%s %s" % [id, part.name])
			for i in surfaces:
				var material := part.mesh.surface_get_material(i)
				assert_true(material is ShaderMaterial, "%s %s surface %d" % [id, part.name, i])


func test_only_the_base_of_a_tower_casts_a_shadow() -> void:
	for id in TOWERS.TOWER_IDS:
		for part in _meshes(_view(0, id).get_node("Model")):
			var casts := part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			assert_eq(casts, String(part.name).ends_with("_Base"), "%s %s" % [id, part.name])


func test_every_tower_idles_and_has_its_action_clip() -> void:
	for id: String in ACTIONS:
		var view := _view(0, id)
		assert_eq(view.clip(), "idle", id)
		var player := StopMotion.player_of(view)
		assert_true(player.has_animation(ACTIONS[id]), "%s has %s" % [id, ACTIONS[id]])
		assert_eq(player.get_animation("idle").loop_mode, Animation.LOOP_LINEAR, id)
		assert_eq(player.get_animation(ACTIONS[id]).loop_mode, Animation.LOOP_NONE, id)


func test_the_clips_step_like_stop_motion_unless_the_look_is_smooth() -> void:
	for id: String in ACTIONS:
		var smooth := TowerLooks.for_type(id).smooth
		var between := Animation.INTERPOLATION_LINEAR if smooth else Animation.INTERPOLATION_NEAREST
		var player := StopMotion.player_of(_view(0, id))
		for clip in player.get_animation_list():
			var animation := player.get_animation(clip)
			for track in animation.get_track_count():
				assert_eq(
					animation.track_get_interpolation_type(track),
					between,
					"%s %s track %d" % [id, clip, track]
				)


func test_the_stepped_clips_are_keyed_on_whole_frames() -> void:
	for id: String in ACTIONS:
		if TowerLooks.for_type(id).smooth:
			continue
		# the mortar reloads within 21 frames, so its shot needs a finer step
		var fps := 24.0 if id == "thimbleMortar" else 12.0
		var player := StopMotion.player_of(_view(0, id))
		for clip in player.get_animation_list():
			var animation := player.get_animation(clip)
			for track in animation.get_track_count():
				for k in animation.track_get_key_count(track):
					var frames := animation.track_get_key_time(track, k) * fps
					assert_almost_eq(frames, roundf(frames), 1e-3, "%s %s key %d" % [id, clip, k])


func test_every_clip_keys_the_same_tracks() -> void:
	# a clip without a track that another clip has would leave that part wherever the last
	# clip put it (or reset it), so every clip keys every channel any clip moves
	for id: String in ACTIONS:
		var player := StopMotion.player_of(_view(0, id))
		var union := {}
		var sets := {}
		for clip in player.get_animation_list():
			var animation := player.get_animation(clip)
			var tracks := {}
			for track in animation.get_track_count():
				var key := (
					"%s %d" % [animation.track_get_path(track), animation.track_get_type(track)]
				)
				tracks[key] = true
				union[key] = true
			sets[clip] = tracks
		for clip in sets:
			assert_eq(
				sets[clip].size(), union.size(), "%s %s keys every moving channel" % [id, clip]
			)


func test_the_parts_stand_where_the_model_puts_them_when_a_clip_starts() -> void:
	# a part a clip leaves alone must not drop to the model's origin (Godot resets channels
	# that some clip keys when the playing clip has no track for them)
	for id: String in ACTIONS:
		var look := TowerLooks.for_type(id)
		var fresh := ModelLoader.scene(look.model_path).instantiate()
		var view := _view(0, id)
		var player := StopMotion.player_of(view)
		for clip in ["idle", ACTIONS[id]]:
			player.play(clip)
			# the mortar's shot starts on its kick, and comes back to rest
			var kicks: bool = id == "thimbleMortar" and clip == "fire"
			player.seek(player.get_animation(clip).length if kicks else 0.0, true)
			for part in _meshes(view.get_node("Model")):
				var rest := fresh.find_child(part.name) as Node3D
				assert_almost_eq(
					part.position.distance_to(rest.position),
					0.0,
					1e-3,
					"%s %s %s" % [id, clip, part.name]
				)
		fresh.free()


func test_a_shooting_tower_plays_its_shot_then_idles_again() -> void:
	var view := _view(0, "thimbleMortar")
	view.fire(view.global_position + Vector3(3, 0, 0))
	assert_eq(view.clip(), "fire")
	view.advance(0.5)
	assert_eq(view.clip(), "fire", "the shot plays out")
	StopMotion.player_of(view).advance(2.0)
	view.advance(TowerView.AIM_HOLD + 0.1)
	assert_eq(view.clip(), "idle")


func test_an_aiming_tower_turns_to_what_it_shot_and_keeps_its_aim_while_it_fires() -> void:
	for id in ["spoolGuard", "thimbleMortar"]:
		var view := _view(0, id)
		var aim := StopMotion.part(view, "_Aim")
		assert_not_null(aim, id)
		var player := StopMotion.player_of(view)
		view.fire(view.global_position + Vector3(4, 0, 0))
		player.advance(1.0 / 12.0)
		assert_almost_eq(aim.rotation.y, PI / 2.0, 1e-4, "%s faces +x while it fires" % id)
		view.fire(view.global_position + Vector3(0, 0, -4))
		player.advance(3.0 / 12.0)
		assert_almost_eq(absf(aim.rotation.y), PI, 1e-4, "%s faces -z" % id)


func test_a_tower_that_does_not_aim_has_no_aim_pivot() -> void:
	for id in ["prismSpire", "guardTent", "messTent"]:
		assert_null(StopMotion.part(_view(0, id), "_Aim"), id)
		assert_false(TowerLooks.for_type(id).aims, id)


func test_the_model_grows_a_little_each_tier() -> void:
	for id in TOWERS.TOWER_IDS:
		var look := TowerLooks.for_type(id)
		var raw := ModelLoader.bounds(look.model_path).end.y
		var last := 0.0
		for level in 3:
			var view := _view(level, id)
			var expected := raw * look.model_scale * (1.0 + TowerView.TIER_GROWTH * float(level))
			assert_almost_eq(view.body_height(), expected, 1e-5, "%s level %d" % [id, level])
			assert_almost_eq(TowerView.height_of(level, look), expected, 1e-5, id)
			assert_gt(view.body_height(), last)
			last = view.body_height()


func test_a_top_tier_model_still_fits_its_two_by_two_block() -> void:
	for id in TOWERS.TOWER_IDS:
		var look := TowerLooks.for_type(id)
		var box := ModelLoader.bounds(look.model_path)
		var scale := look.model_scale * (1.0 + TowerView.TIER_GROWTH * 2.0)
		for axis in [0, 2]:
			var far := maxf(absf(box.position[axis]), absf(box.end[axis]))
			assert_lte(far * scale, 1.0, "%s stays on its block (axis %d)" % [id, axis])


func test_the_pips_sit_above_the_model() -> void:
	var view := _view(2, "prismSpire")
	for pip in view.get_node("Pips").get_children():
		assert_gte((pip as Node3D).position.y, view.body_height(), "a pip above the top")
	assert_eq(view.pip_count(), 3)


func test_a_missing_model_file_leaves_the_box() -> void:
	var look := TowerLooks.for_type("spoolGuard").duplicate() as TowerLook
	look.model_path = "res://assets/models/towers/none.glb"
	var view := _view(1, "spoolGuard", look)
	assert_false(view.has_model())
	assert_not_null((view.get_node("Body") as MeshInstance3D).mesh)
	assert_almost_eq(view.body_height(), look.base_height + look.height_per_level, 1e-6)
	view.fire(Vector3.ZERO)
	assert_eq(view.clip(), "", "a box has no clips")


func test_the_camp_cook_model_has_the_heros_clips() -> void:
	var packed := ModelLoader.scene("res://assets/models/heroes/camp_cook.glb")
	var cook := packed.instantiate()
	var player := StopMotion.player_of(cook)
	for clip in ["idle", "walk", "attack", "splash", "fall", "rise"]:
		assert_true(player.has_animation(clip), clip)
	assert_lte(_meshes(cook).size(), 3)
	cook.free()


func test_the_prism_spire_turns_and_lights_up_only_while_its_beam_holds_a_foe() -> void:
	var view := _view(2, "prismSpire")
	view.set_process(false)
	var head := StopMotion.part(view.get_node("Model"), "_Head") as MeshInstance3D
	var crystal := StopMotion.part(view.get_node("Model"), "_Crystal") as MeshInstance3D
	var rest := head.basis
	view.advance(1.0)
	assert_true(head.basis.is_equal_approx(rest), "still while no foe is near")
	assert_eq(crystal.get_instance_shader_parameter("lit"), 0.0)
	var sunk := crystal.position.y
	view.locked = true
	for i in 10:
		view.advance(0.1)
	assert_false(head.basis.is_equal_approx(rest), "it turns at work")
	assert_eq(crystal.get_instance_shader_parameter("lit"), 1.0)
	assert_gt(crystal.position.y, sunk, "the crystal is up")
	assert_almost_eq(crystal.rotation, Vector3.ZERO, Vector3.ONE * 1e-4, "and never turns")
	assert_ne(head.get_instance_shader_parameter("reel"), 0.0, "the bobbins turn on their pegs")
	view.locked = false
	for i in 60:
		view.advance(0.1)
	assert_eq(crystal.get_instance_shader_parameter("lit"), 0.0, "asleep again")
	assert_almost_eq(crystal.position.y, sunk, 1e-4)


func test_the_spires_halo_is_drawn_only_at_work_and_casts_no_shadow() -> void:
	var view := _view(0, "prismSpire")
	view.set_process(false)
	var halo := view.get_node("Model/Halo") as MeshInstance3D
	assert_eq(halo.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_true(halo.material_override is ShaderMaterial)
	assert_false(halo.visible, "no draw while it sleeps")
	view.locked = true
	view.advance(0.1)
	assert_true(halo.visible)
	assert_eq(halo.get_instance_shader_parameter("lit"), 1.0)
	view.locked = false
	for i in 60:
		view.advance(0.1)
	assert_false(halo.visible, "dark again")
