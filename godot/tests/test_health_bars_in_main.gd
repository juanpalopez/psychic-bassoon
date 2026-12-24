## The health bars as the game draws them: through the real camera, wired in main.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")
## The two window shapes the bars are checked at: a laptop's and a phone's.
const SHAPES: Array[Vector2i] = [Vector2i(1278, 720), Vector2i(1558, 720)]


func _main(size: Vector2i) -> Node:
	var port := SubViewport.new()
	port.size = size
	add_child_autofree(port)
	var main := MAIN_SCENE.instantiate()
	port.add_child(main)
	await get_tree().process_frame
	return main


func _camera(main: Node) -> Camera3D:
	return main.get_viewport().get_camera_3d()


## Canvas pixels one cell across the screen covers at `at`.
func _pixels_per_cell(camera: Camera3D, at: Vector3) -> float:
	var right := camera.global_transform.basis.x
	return camera.unproject_position(at).distance_to(camera.unproject_position(at + right))


## The screen rect of bar `index`.
func _rect(camera: Camera3D, bars: FoeBars, index: int) -> Rect2:
	var at := bars.drawn_position(index)
	var size := bars.drawn_size_of(index) * _pixels_per_cell(camera, at)
	return Rect2(camera.unproject_position(at) - size / 2.0, size)


func test_a_bar_is_held_to_its_pixel_limits_through_the_real_camera() -> void:
	var main: Node = await _main(SHAPES[0])
	var rig := main.get_node("CameraRig") as CameraRig
	var bars := FoeBars.new()
	main.add_child(bars)
	var want := {1.0: FoeBars.MAX_PIXELS, 0.0: FoeBars.MIN_PIXELS}
	for zoom: float in want:
		rig.set_zoom(zoom)
		var head := Vector3(rig.pan.x, 1.0, rig.pan.y)
		bars.begin()
		bars.add(head, 0.5, "scrapGoblin")
		bars.finish()
		var drawn := _rect(_camera(main), bars, 0).size
		assert_almost_eq(drawn.x, (want[zoom] as Vector2).x, 1.0, "width at zoom %s" % zoom)
		assert_almost_eq(drawn.y, (want[zoom] as Vector2).y, 0.5, "height at zoom %s" % zoom)


func test_the_hero_bar_is_wired_over_the_hero_and_teal() -> void:
	var main: Node = await _main(SHAPES[0])
	await get_tree().process_frame
	var bars := main.get_node("Guards/HealthBars") as FoeBars
	assert_eq(bars.bar_count(), 1, "the game board starts with the Knight")
	assert_eq(bars.drawn_colour(0), FoeBars.ALLY_COLOUR)
	var hero: Hero = main.game().hero
	var feet := BoardSpace.point_to_world(hero.x, hero.y)
	var ground: float = (main.get_node("Board") as Board).surface_height(hero.cell)
	assert_eq(bars.drawn_share(0), 1.0, "unhurt")
	var at := bars.drawn_position(0)
	assert_almost_eq(at.x, feet.x, 0.5)
	assert_almost_eq(at.z, feet.z, 0.5)
	assert_gt(at.y, ground + KnightModel.SCALE, "over the head, not at the feet")


func test_two_guards_of_a_tent_show_two_bars_apart_at_the_overview() -> void:
	for shape in SHAPES:
		var main: Node = await _main(shape)
		var game: GameState = main.game()
		var socket: Vector2i = game.map.sockets[0]
		GameTestKit.run(game, [Command.build("guardTent", socket.x, socket.y)])
		var rig := main.get_node("CameraRig") as CameraRig
		rig.set_zoom(0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		var bars := main.get_node("Guards/HealthBars") as FoeBars
		assert_eq(game.guards.size(), 2, "the tent has its guards")
		assert_eq(bars.bar_count(), 3, "the hero and two guards")
		for i in bars.bar_count():
			for j in i:
				var a := _rect(_camera(main), bars, i)
				var b := _rect(_camera(main), bars, j)
				assert_false(a.grow(-0.1).intersects(b), "%s: bars %d and %d" % [shape, i, j])


func test_a_stacked_bar_moves_up_the_screen() -> void:
	var main: Node = await _main(SHAPES[0])
	var rig := main.get_node("CameraRig") as CameraRig
	var head := Vector3(rig.pan.x, 1.0, rig.pan.y)
	var bars := FoeBars.new()
	bars.stacked = true
	main.add_child(bars)
	bars.begin()
	bars.add(head, 0.5, FoeBars.GUARD)
	bars.add(head, 0.5, FoeBars.GUARD)
	bars.finish()
	var camera := _camera(main)
	assert_lt(_rect(camera, bars, 1).end.y, _rect(camera, bars, 0).position.y, "above it")


func test_a_guards_bar_stays_still_when_the_heros_comes_near() -> void:
	var main: Node = await _main(SHAPES[0])
	main.set_process(false)
	var game: GameState = main.game()
	var socket: Vector2i = game.map.sockets[0]
	GameTestKit.run(game, [Command.build("guardTent", socket.x, socket.y)])
	game.guards[0].hp = game.guards[0].max_hp / 4.0
	var view := main.get_node("Guards") as GuardsView
	var bars := view.get_node("HealthBars") as FoeBars
	view.update(game)
	assert_eq(bars.drawn_share(0), 0.25, "the hurt guard")
	var before := [bars.drawn_position(0), bars.drawn_position(1)]
	var head: Vector3 = view.position_of(game.guards[0].id)
	head += Vector3.UP * GuardsView.BODY_HEIGHT * UnitSize.DRAWN
	view.update(game, head)
	assert_eq(bars.bar_count(), 3)
	assert_eq([bars.drawn_position(0), bars.drawn_position(1)], before)
	assert_eq(bars.drawn_share(2), 1.0, "the hero's bar is last")
