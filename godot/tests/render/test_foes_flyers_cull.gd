## A flyer and the culling of what is off screen: its bounds are where it is drawn, at its
## flight height, fallen or lying, and its shadows count. The Scrap Goblin's clips stand in.
extends GutTest

const MODELS := preload("res://render/foes_view.gd").MODELS
const MOTH := "razorMoth"
const RIVER := -1.05
const HIGH := 2.0 * TerrainField.TERRACE_STEP
## Ground far higher than any terrace: a flyer over it has its ground point well out of view.
const TALL := 6.0


func _view(ground: float = Board.ROAD_HEIGHT) -> FoesView:
	var models := MODELS.duplicate(true)
	models[MOTH] = {"path": MODELS.scrapGoblin.path, "height": 0.8, "fly": 1.05}
	var view := FoesView.new(models)
	view.spread_enabled = false
	add_child_autofree(view)
	view.flyers.surface = func(_cell: Vector2i) -> float: return ground
	return view


func _with_flyer() -> GameState:
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, MOTH, 1, 0)
	return game


func _kill(game: GameState) -> void:
	Damage.apply(game, game.foes[0], 1e9, Damage.Kind.PHYSICAL)
	game.foes.clear()
	game.tick_count += 1


func _instances(view: FoesView) -> int:
	return (view.get_node(MOTH) as MultiMeshInstance3D).multimesh.visible_instance_count


## A view of everything at height `y` and more (planes point outwards).
func _above(y: float) -> Array[Plane]:
	return [Plane(Vector3.DOWN, -y)]


## A view of everything at height `y` and less.
func _below(y: float) -> Array[Plane]:
	return [Plane(Vector3.UP, y)]


## A view of everything at world x of `x` and more.
func _from(x: float) -> Array[Plane]:
	return [Plane(Vector3.LEFT, -x)]


func test_a_flyer_whose_body_is_in_view_and_whose_ground_point_is_not_is_drawn() -> void:
	var view := _view(TALL)
	var game := _with_flyer()
	view.update(game, 0.0)
	var body := view.drawn_position(MOTH, 0).y
	assert_gt(body, float(view._models[MOTH].reach), "the ground is far out of view")
	view.frustum = _above(body)
	view.update(game, 0.0)
	assert_eq(_instances(view), 1)


func test_a_flyer_whose_shadow_on_the_river_is_all_that_is_in_view_is_drawn() -> void:
	var view := _view(RIVER)
	var game := _with_flyer()
	view.update(game, 0.0)
	var at := view.drawn_position(MOTH, 0)
	var top: float = view._middles[game.foes[0].id].y + view._models[MOTH].height / 2.0
	var reach: float = view._models[MOTH].reach
	# past where its shadow on ground at the road's height would end
	view.frustum = _from(at.x + FoeCull.SHADOW_PER_HEIGHT.x * top + reach + 0.7)
	view.update(game, 0.0)
	assert_eq(_instances(view), 1)


func test_a_flyer_out_of_view_still_lays_its_soft_shadow() -> void:
	var view := _view()
	view.frustum = _from(1000.0)
	view.update(_with_flyer(), 0.0)
	assert_eq(_instances(view), 0)
	assert_eq(view.flyers.shadow_count(), 1)


func test_a_flyer_that_leaves_the_view_and_returns_is_as_if_it_never_left() -> void:
	var view := _view(HIGH)
	var always := _view(HIGH)
	var game := _with_flyer()
	for each: FoesView in [view, always]:
		each.update(game, 1.0)
	var foe := game.foes[0]
	view.frustum = _from(1000.0)
	for tick in 2:
		# it turns a corner while it is out of view
		foe.y += 0.3
		foe.distance += 0.3
		game.tick_count += 1
		for each: FoesView in [view, always]:
			each.update(game, 1.0, null, 0.1)
		assert_eq(view.dying_count(), 0)
	view.frustum = []
	for each: FoesView in [view, always]:
		each.update(game, 1.0, null, 0.1)
	assert_eq(view.drawn_position(MOTH, 0), always.drawn_position(MOTH, 0))
	assert_eq(view.drawn_yaw(MOTH, 0), always.drawn_yaw(MOTH, 0))
	assert_eq(view.drawn_row(MOTH, 0), always.drawn_row(MOTH, 0))
	assert_eq(view.drawn_tilt(MOTH, 0), always.drawn_tilt(MOTH, 0))


func test_a_flyer_that_dies_in_view_is_drawn_to_the_end_of_its_fall() -> void:
	var view := _view(RIVER)
	var game := _with_flyer()
	view.update(game, 0.0)
	# only the river and what is near it is in view: its flight is above
	view.frustum = _below(RIVER - float(view._models[MOTH].reach) + 0.6)
	view.update(game, 0.0)
	assert_eq(_instances(view), 0)
	_kill(game)
	var frames := 0
	var drawn := 0
	view.update(game, 0.0, null, 0.0)
	while view.dying_count() > 0 and frames < 200:
		drawn = _instances(view)
		view.update(game, 0.0, null, 0.05)
		frames += 1
	assert_between(frames, 5, 199, "the fall ends")
	assert_eq(drawn, 1, "it is drawn on its last frame")


## Its whole fall is inside a view that holds the flight and the river below it.
func test_a_flyer_that_dies_on_screen_plays_its_fall_to_the_end() -> void:
	var view := _view(RIVER)
	var game := _with_flyer()
	view.update(game, 0.0)
	var at := view.drawn_position(MOTH, 0)
	var on_screen := _from(at.x - 2.0)
	on_screen.append(Plane(Vector3.RIGHT, at.x + 2.0))
	on_screen.append_array(_above(RIVER - 0.5))
	on_screen.append_array(_below(at.y + 1.0))
	view.frustum = on_screen
	_kill(game)
	view.update(game, 0.0, null, 0.0)
	var frames := 0
	var row := 0
	while view.dying_count() > 0 and frames < 200:
		assert_eq(_instances(view), 1, "frame %d" % frames)
		row = view.drawn_row(MOTH, 0)
		view.update(game, 0.0, null, 0.05)
		frames += 1
	assert_eq(row, FoeClips.from_file(MODELS.scrapGoblin.path).row("die", 99.0, false))


## Down on the river its sun shadow still reaches along the water, past where one on ground at
## the road's height would end.
func test_a_fallen_flyer_seen_only_by_its_shadow_on_the_river_is_drawn() -> void:
	var view := _view(RIVER)
	var game := _with_flyer()
	view.update(game, 0.0)
	var at := view.drawn_position(MOTH, 0)
	_kill(game)
	view.update(game, 0.0)
	view.frustum = _from(at.x + float(view._models[MOTH].reach) + 0.6)
	# near the end of its death clip: down
	view.update(game, 0.0, null, FoeClips.from_file(MODELS.scrapGoblin.path).seconds("die"))
	assert_eq(view.dying_count(), 1)
	assert_eq(_instances(view), 1)
