## A shooting tower's shot: over before the next one, back at rest at its end, and hurried
## when shots come faster than it plays.
extends GutTest

const SCENE := preload("res://render/tower_view.tscn")
const TOWERS := preload("res://content/towers.gd")
const HEROES := preload("res://content/heroes.gd")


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


func test_a_shot_is_over_before_the_next_one() -> void:
	var rally: float = 1.0 + HEROES.DEFS[HEROES.KNIGHT].rally_cry.attack_speed
	for id: String in ["spoolGuard", "thimbleMortar"]:
		var length := StopMotion.player_of(_view(0, id)).get_animation("fire").length
		for rate: float in TOWERS.DEFS[id].rate:
			assert_lt(length, 1.0 / rate, "at 1x a shot plays out at its own speed, %s" % id)
			var gap := 1.0 / (rate * rally * 3.0)
			assert_lte(length / TowerView.hurry(length, gap), gap + 1e-4, "at 3x, %s" % id)
		assert_eq(TowerView.hurry(length, INF), 1.0, "the first shot is not hurried")
		assert_eq(TowerView.hurry(length, 0.0), TowerView.MOST_HURRY)


func test_every_shot_ends_where_it_began() -> void:
	for id: String in ["spoolGuard", "thimbleMortar"]:
		var player := StopMotion.player_of(_view(0, id))
		var animation := player.get_animation("fire")
		# both rest as the idle starts; the mortar's shot itself starts on its kick
		var rest := player.get_animation("idle" if id == "thimbleMortar" else "fire")
		for track in animation.get_track_count():
			var last := animation.track_get_key_count(track) - 1
			var same := rest.find_track(
				animation.track_get_path(track), animation.track_get_type(track)
			)
			var began: Variant = rest.track_get_key_value(same, 0)
			var ended: Variant = animation.track_get_key_value(track, last)
			var label := "%s %s" % [id, animation.track_get_path(track)]
			assert_true(began.is_equal_approx(ended), label)


func test_a_stepped_look_hurries_its_shot_too() -> void:
	var view := _view(0, "thimbleMortar")
	var target := view.global_position + Vector3(3, 0, 0)
	view.fire(target)
	view.advance(0.1)
	view.fire(target)
	assert_eq(StopMotion.player_of(view).speed_scale, TowerView.MOST_HURRY)


func test_every_spool_guard_shares_one_sheet_material() -> void:
	var worn := {}
	for level in 2:
		for mesh: MeshInstance3D in _view(level, "spoolGuard").find_children(
			"SpoolGuard_*", "MeshInstance3D", true, false
		):
			worn[mesh.get_active_material(0)] = true
	assert_eq(worn.keys(), [PaperLook.material("craft_sheet")])


func test_quick_shots_hurry_the_clip_and_idling_does_not() -> void:
	var view := _view(0, "spoolGuard")
	var player := StopMotion.player_of(view)
	var target := view.global_position + Vector3(3, 0, 0)
	view.fire(target)
	assert_eq(player.speed_scale, 1.0)
	view.advance(0.1)
	view.fire(target)
	assert_almost_eq(player.speed_scale, player.get_animation("fire").length / 0.1, 1e-3)
	player.advance(2.0)
	view.advance(TowerView.AIM_HOLD + 0.1)
	assert_eq(view.clip(), "idle")
	assert_eq(player.speed_scale, 1.0)


## The exporter once held each pose for five frames of 60, which the tracks' LINEAR flag hides.
func test_the_spool_guards_clips_move_on_every_frame_of_a_ramp() -> void:
	var player := StopMotion.player_of(_view(0, "spoolGuard"))
	var idle := player.get_animation("idle")
	var turn := _track(idle, "SpoolGuard_Head", Animation.TYPE_ROTATION_3D)
	var fire := player.get_animation("fire")
	var draw := _track(fire, "SpoolGuard_Dart", Animation.TYPE_SCALE_3D)
	for frame in range(1, 8):
		var before := idle.rotation_track_interpolate(turn, (frame - 1) / 60.0)
		var after := idle.rotation_track_interpolate(turn, frame / 60.0)
		assert_gt(rad_to_deg(before.angle_to(after)), 0.2, "the head turns at frame %d" % frame)
	for frame in range(5, 10):
		var before := fire.scale_track_interpolate(draw, (frame - 1) / 60.0)
		var after := fire.scale_track_interpolate(draw, frame / 60.0)
		assert_gt(after.distance_to(before), 0.05, "the string is drawn at frame %d" % frame)


func _track(animation: Animation, part: String, type: Animation.TrackType) -> int:
	for track in animation.get_track_count():
		var path := str(animation.track_get_path(track))
		if path.ends_with(part) and animation.track_get_type(track) == type:
			return track
	return -1
