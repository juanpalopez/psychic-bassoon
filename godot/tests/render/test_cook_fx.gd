## The Camp Cook's effects: a few instanced draws, and the ladle the model reports.
extends GutTest

var _cook: CookModel
var _fx: CookFx


func before_each() -> void:
	_cook = add_child_autofree(CookModel.new())
	_fx = add_child_autofree(CookFx.new(_cook))


func test_it_draws_with_five_multimeshes_at_most() -> void:
	var made := _fx.find_children("*", "MultiMeshInstance3D", false, false)
	assert_eq(made.size(), 5)
	assert_eq(_fx.get_child_count(), 5, "nothing else is drawn")


func test_the_food_shares_the_heros_texture() -> void:
	assert_not_null(_cook.colour_map())
	for many: MultiMesh in [_fx._puddles, _fx._drops, _fx._chunks]:
		for node in _fx.find_children("*", "MultiMeshInstance3D", false, false):
			if node.multimesh == many:
				var paint := (node as MultiMeshInstance3D).material_override as StandardMaterial3D
				assert_eq(paint.albedo_texture, _cook.colour_map())
				assert_eq(paint.emission_texture, _cook.colour_map())
	for node in _fx.find_children("*", "MultiMeshInstance3D", false, false):
		if node.multimesh == _fx._bowls:
			var paint := (node as MultiMeshInstance3D).material_override as ShaderMaterial
			assert_eq(paint.get_shader_parameter("colour_map"), _cook.colour_map())


func test_the_ladle_holds_stew_for_the_taste_and_is_empty_after_it() -> void:
	_cook.pose("idle", 3.0)
	assert_almost_eq(_cook.soup_level(), 1.0, 0.05)
	_cook.pose("idle", 5.0)
	assert_lt(_cook.soup_level(), 0.05)
	for clip: String in ["run", "attack"]:
		_cook.pose(clip, 0.2)
		assert_lt(_cook.soup_level(), 0.05, clip)


func test_the_ladle_is_empty_once_the_food_leaves_it() -> void:
	_cook.pose("splash", CookModel.RELEASE_SECONDS - 0.1)
	assert_gt(_cook.soup_level(), 0.9)
	_cook.pose("splash", CookModel.RELEASE_SECONDS + 0.05)
	assert_lt(_cook.soup_level(), 0.05)


func test_a_throw_runs_out_and_ends() -> void:
	_fx.set_road(PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)]))
	_cook.pose("splash", CookModel.RELEASE_SECONDS)
	_fx.toss(_cook)
	assert_true(_fx.throwing())
	for i in 90:
		_fx.advance(_cook, 1.0 / 30.0)
	assert_false(_fx.throwing())


func test_without_a_road_nothing_is_thrown() -> void:
	_fx.toss(_cook)
	assert_false(_fx.throwing())


func _spot() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(3.0, 0.0, 1.0))


func _throw(seconds: float) -> void:
	_fx.set_road(PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)]))
	_cook.pose("splash", CookModel.RELEASE_SECONDS)
	_fx.toss(_cook)
	_fx.advance(_cook, seconds)


func _is_drawn(many: MultiMesh, i: int) -> bool:
	return _fx._placed[many][i] != CookFx.HIDDEN


func _food_shows() -> int:
	var shown := 0
	for node in _fx.find_children("*", "MultiMeshInstance3D", false, false):
		shown += 1 if node.visible and node.multimesh != _fx._steam else 0
	return shown


func test_the_bowl_flies_a_high_arc_to_its_spot() -> void:
	var to := Vector3(4.0, 0.0, 0.0)
	assert_eq(CookFx.bowl_at(Vector3.ZERO, to, 0.0), Vector3.ZERO)
	assert_eq(CookFx.bowl_at(Vector3.ZERO, to, 1.0), to)
	assert_almost_eq(CookFx.bowl_at(Vector3.ZERO, to, 0.5).y, CookFx.ARC, 1e-5)
	var still := CookFx.bowl_turn(Vector3.RIGHT, 0.5, true)
	assert_true(still.is_equal_approx(Basis.IDENTITY), "no tipping under Reduce motion")
	assert_false(CookFx.bowl_turn(Vector3.RIGHT, 0.5, false).is_equal_approx(still))


func test_a_pool_spreads_and_settles_then_fades() -> void:
	var first := CookFx.splash_shape(0.0, false)
	var settled := CookFx.splash_shape(0.5, false)
	assert_lt(first.x, settled.x, "it spreads")
	assert_gt(first.y, settled.y, "it lands heaped")
	assert_eq(settled.z, 1.0)
	assert_eq(CookFx.splash_shape(CookFx.SPLASH_SECONDS, false).z, 0.0)
	assert_eq(CookFx.splash_shape(0.0, true), settled, "whole and flat at once")


func test_drops_and_chunks_fly_out_unless_motion_is_reduced() -> void:
	for piece: Callable in [CookFx.drop_at, CookFx.chunk_at]:
		var early: Transform3D = piece.call(_spot(), 0, 1, 0.05, false)
		var late: Transform3D = piece.call(_spot(), 0, 1, 0.8, false)
		var still: Transform3D = piece.call(_spot(), 0, 1, 0.05, true)
		assert_false(early.origin.is_equal_approx(late.origin), "it moves")
		assert_true(still.origin.is_equal_approx(late.origin), "it lies there at once")
		assert_lt(Vector2(late.origin.x - 3.0, late.origin.z - 1.0).length(), 0.7)


func test_the_bowls_fly_and_then_the_stew_lies_where_they_landed() -> void:
	_throw(0.3)
	assert_true(_is_drawn(_fx._bowls, 0))
	assert_false(_is_drawn(_fx._puddles, 0))
	_fx.advance(_cook, CookFx.FLIGHT_SECONDS)
	assert_false(_is_drawn(_fx._bowls, 0))
	for many: MultiMesh in [_fx._puddles, _fx._drops, _fx._chunks]:
		assert_true(_is_drawn(many, 0))
	var pool: Transform3D = _fx._placed[_fx._puddles][0]
	var spot: Transform3D = _fx._spots[0]
	assert_almost_eq(pool.origin.x, spot.origin.x, 1e-4)
	assert_true(_is_drawn(_fx._steam, CookFx.PUFFS_POT + CookFx.PUFFS_LADLE))


func test_under_reduced_motion_no_steam_bursts_from_the_splash() -> void:
	_fx.reduced_motion = true
	_throw(1.0)
	assert_false(_is_drawn(_fx._steam, CookFx.PUFFS_POT + CookFx.PUFFS_LADLE))
	assert_true(_is_drawn(_fx._steam, 0), "one puff stands over the pot")
	assert_false(_is_drawn(_fx._steam, 1))


func test_the_food_is_drawn_only_during_a_throw() -> void:
	assert_eq(_food_shows(), 0)
	_throw(0.3)
	assert_eq(_food_shows(), 4)
	for i in 90:
		_fx.advance(_cook, 1.0 / 30.0)
	assert_eq(_food_shows(), 0)
	assert_false(_is_drawn(_fx._puddles, 0))


func test_a_new_game_takes_the_throw_away() -> void:
	_cook.show_hero(Hero.new(), null, 0.1)
	_fx.advance(_cook, 0.1)
	_throw(1.0)
	_cook.show_hero(Hero.new(), null, 0.1)
	_fx.advance(_cook, 0.1)
	assert_false(_fx.throwing())
	assert_eq(_food_shows(), 0)
	assert_false(_is_drawn(_fx._puddles, 0))


func test_with_no_hero_model_nothing_is_thrown_or_broken() -> void:
	_cook._player = null
	_cook._skeleton = null
	assert_eq(_cook.carried("pot", Vector3.ONE), Vector3.ONE)
	_fx.set_road(PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)]))
	_fx.toss(_cook)
	_fx.advance(_cook, 0.1)
	assert_false(_fx.throwing())
