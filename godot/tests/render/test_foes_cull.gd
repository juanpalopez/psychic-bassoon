## Foes off screen are not drawn (#707), but everything else about them carries on.
extends GutTest

const FOES := preload("res://content/foes.gd")
const MAIN := preload("res://main.tscn")
const TYPE := "scrapGoblin"
const AT := Vector2(8.5, 6.5)


func _view() -> FoesView:
	var view := FoesView.new()
	view.spread_enabled = false
	add_child_autofree(view)
	return view


func _foe(id: int = 0, x: float = AT.x, y: float = AT.y) -> Foe:
	var foe := Foe.new()
	foe.id = id
	foe.type = TYPE
	foe.x = x
	foe.y = y
	foe.hp = 10
	foe.max_hp = 20
	foe.radius = float(FOES.DEFS[TYPE].radius)
	return foe


func _game_with(foes: Array[Foe], tick: int = 1) -> GameState:
	var game := GameState.new()
	game.tick_count = tick
	game.foes = foes
	return game


func _world_x() -> float:
	return BoardSpace.point_to_world(AT.x, AT.y).x


## A view of everything at world x of `x` and more (planes point outwards).
func _from(x: float) -> Array[Plane]:
	return [Plane(Vector3.LEFT, -x)]


## A view of everything at world x of `x` and less.
func _up_to(x: float) -> Array[Plane]:
	return [Plane(Vector3.RIGHT, x)]


func _instances(view: FoesView) -> int:
	return (view.get_node(TYPE) as MultiMeshInstance3D).multimesh.visible_instance_count


func _far_away() -> Array[Plane]:
	return _from(_world_x() + 100.0)


func test_without_a_frustum_every_foe_is_drawn() -> void:
	var view := _view()
	view.update(_game_with([_foe(0), _foe(1, 30.5)] as Array[Foe]), 1.0)
	assert_eq(view.visible_count(TYPE), 2)


func test_a_foe_out_of_view_is_not_drawn_but_keeps_its_spot_and_has_no_bar() -> void:
	var view := _view()
	view.frustum = _far_away()
	view.update(_game_with([_foe()] as Array[Foe]), 1.0)
	assert_eq(view.visible_count(TYPE), 0)
	assert_eq(view.bar_count(), 0)
	assert_almost_eq(view.drawn_at(0).x, _world_x(), 1e-5)
	assert_almost_eq(view.hit_at(0).x, _world_x(), 1e-5)


func test_only_the_foes_in_view_take_an_instance() -> void:
	var view := _view()
	view.frustum = _from(_world_x() + 10.0)
	var near := _foe(1, AT.x + 15.0)
	view.update(_game_with([_foe(0), near] as Array[Foe]), 1.0)
	assert_eq(view.visible_count(TYPE), 1)
	assert_almost_eq(view.drawn_position(TYPE, 0).x, _world_x() + 15.0, 1e-5)


func test_the_cap_counts_drawn_instances_only() -> void:
	var view := _view()
	view.frustum = _from(_world_x() + 10.0)
	var foes: Array[Foe] = []
	for i in FoesView.MAX_PER_TYPE:
		foes.append(_foe(i))
	foes.append(_foe(FoesView.MAX_PER_TYPE, AT.x + 15.0))
	view.update(_game_with(foes), 1.0)
	assert_eq(view.visible_count(TYPE), 1)


func test_leaving_the_view_plays_no_death_clip_and_the_foe_is_drawn_on_return() -> void:
	var view := _view()
	var foes: Array[Foe] = [_foe()]
	var always := _view()
	view.update(_game_with(foes, 1), 1.0)
	always.update(_game_with(foes, 1), 1.0)
	view.frustum = _far_away()
	# it walks round a corner while it is out of view
	foes[0].y += 0.3
	foes[0].distance += 0.3
	view.update(_game_with(foes, 2), 1.0, null, 0.1)
	always.update(_game_with(foes, 2), 1.0, null, 0.1)
	assert_eq(view.dying_count(), 0)
	assert_eq(_instances(view), 0)
	view.frustum = []
	view.update(_game_with(foes, 3), 1.0, null, 0.1)
	always.update(_game_with(foes, 3), 1.0, null, 0.1)
	assert_eq(view.visible_count(TYPE), 1)
	assert_eq(view.dying_count(), 0)
	# as if it had been drawn all along
	assert_eq(view.drawn_position(TYPE, 0), always.drawn_position(TYPE, 0))
	assert_eq(view.drawn_yaw(TYPE, 0), always.drawn_yaw(TYPE, 0))
	assert_eq(view.drawn_row(TYPE, 0), always.drawn_row(TYPE, 0))


func test_a_foe_just_out_of_view_whose_shadow_falls_into_it_is_drawn() -> void:
	var view := _view()
	# the sun throws shadows towards +x, so the same gap draws on one side only
	var gap := 2.5
	view.frustum = _up_to(_world_x() - gap)
	view.update(_game_with([_foe()] as Array[Foe]), 1.0)
	assert_eq(view.visible_count(TYPE), 0, "the shadow falls away from the view")
	view.frustum = _from(_world_x() + gap)
	view.update(_game_with([_foe()] as Array[Foe]), 1.0)
	assert_eq(view.visible_count(TYPE), 1, "the shadow falls into the view")


func test_the_shadow_reach_follows_the_sun_of_the_main_scene() -> void:
	var main: Node = MAIN.instantiate()
	var sun := main.get_node("Sun") as DirectionalLight3D
	var way := -sun.transform.basis.z
	assert_almost_eq(FoeCull.SHADOW_PER_HEIGHT.x, way.x / -way.y, 0.01)
	assert_almost_eq(FoeCull.SHADOW_PER_HEIGHT.y, way.z / -way.y, 0.01)
	main.free()


func test_a_foe_that_falls_out_of_view_is_not_drawn_but_still_finishes() -> void:
	var view := _view()
	view.update(_game_with([_foe()] as Array[Foe], 1), 1.0)
	view.frustum = _far_away()
	view.update(_game_with([] as Array[Foe], 2), 1.0, null, 0.1)
	assert_eq(view.dying_count(), 1)
	assert_eq(_instances(view), 0)
	assert_eq(view.visible_count(TYPE), 0)
	view.update(_game_with([] as Array[Foe], 3), 1.0, null, 30.0)
	assert_eq(view.dying_count(), 0)


func test_the_fallen_in_view_are_drawn_and_not_counted_as_living() -> void:
	var view := _view()
	view.update(_game_with([_foe()] as Array[Foe], 1), 1.0)
	view.frustum = _from(_world_x() - 5.0)
	view.update(_game_with([] as Array[Foe], 2), 1.0, null, 0.1)
	assert_eq(_instances(view), 1)
	assert_eq(view.visible_count(TYPE), 0)


func test_main_gives_the_view_the_cameras_frustum_after_the_rig_has_moved() -> void:
	var main: Node = MAIN.instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	var camera := (main.get_node("CameraRig") as CameraRig).camera()
	main._process(0.016)
	assert_eq((main.get_node("Foes") as FoesView).frustum, camera.get_frustum())
	assert_lt((main.get_node("CameraRig") as Node).process_priority, main.process_priority)
