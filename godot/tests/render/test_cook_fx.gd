## The Camp Cook's effects: a few instanced draws, and the ladle the model reports.
extends GutTest

const TARGET := Vector3(6.0, 0.0, 0.0)
const STAY := 4.0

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


func test_a_throw_runs_out_and_ends() -> void:
	_fx.set_road(PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)]))
	_cook.pose("splash", CookModel.RELEASE_SECONDS)
	_fx.toss(_cook, TARGET, STAY)
	assert_true(_fx.throwing())
	for i in 160:
		_fx.advance(_cook, 1.0 / 30.0)
	assert_false(_fx.throwing())


func test_without_a_road_nothing_is_thrown() -> void:
	_fx.toss(_cook, TARGET, STAY)
	assert_false(_fx.throwing())


func _spot() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(3.0, 0.0, 1.0))


func _throw(seconds: float) -> void:
	_fx.set_road(PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)]))
	_cook.pose("splash", CookModel.RELEASE_SECONDS)
	_fx.toss(_cook, TARGET, STAY)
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


func test_a_pool_spreads_and_settles_then_fades_at_the_end_of_its_stay() -> void:
	var first := CookFx.splash_shape(0.0, STAY, false)
	var settled := CookFx.splash_shape(0.5, STAY, false)
	assert_lt(first.x, settled.x, "it spreads")
	assert_gt(first.y, settled.y, "it lands heaped")
	assert_eq(settled.z, 1.0)
	assert_eq(CookFx.splash_shape(STAY - CookFx.FADE_SECONDS, STAY, false).z, 1.0)
	assert_eq(CookFx.splash_shape(STAY, STAY, false).z, 0.0)
	assert_eq(CookFx.splash_shape(0.0, STAY, true), settled, "whole and flat at once")


func test_drops_and_chunks_fly_out_unless_motion_is_reduced() -> void:
	for piece: Callable in [CookFx.drop_at, CookFx.chunk_at]:
		var early: Transform3D = piece.call(_spot(), 0, 1, 0.05, STAY, false)
		var late: Transform3D = piece.call(_spot(), 0, 1, 0.8, STAY, false)
		var still: Transform3D = piece.call(_spot(), 0, 1, 0.05, STAY, true)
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
	for i in 160:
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
	_fx.toss(_cook, TARGET, STAY)
	_fx.advance(_cook, 0.1)
	assert_false(_fx.throwing())


func test_the_pools_lie_on_the_target_for_as_long_as_they_are_told() -> void:
	_throw(CookFx.FLIGHT_SECONDS + 3.0)
	var pool: Transform3D = _fx._placed[_fx._puddles][1]
	assert_almost_eq(pool.origin.x, TARGET.x, 1e-4)
	assert_true(_fx.throwing())
	_fx.advance(_cook, 1.5)
	assert_false(_fx.throwing())


func test_under_reduced_motion_the_placed_pieces_lie_whole_at_once() -> void:
	_fx.reduced_motion = true
	_throw(CookFx.FLIGHT_SECONDS + 0.05)
	var spot: Transform3D = _fx._spots[0]
	var after := 0.05
	var shape := CookFx.splash_shape(after, STAY, true)
	var want := {
		_fx._puddles: CookLanding.pool(spot, 0, shape.x, shape.y),
		_fx._drops: CookFx.drop_at(spot, 0, 0, after, STAY, true),
		_fx._chunks: CookFx.chunk_at(spot, 0, 0, after, STAY, true),
	}
	for many: MultiMesh in want:
		var placed: Transform3D = _fx._placed[many][0]
		assert_true(placed.is_equal_approx(want[many]))


func test_under_reduced_motion_a_bowl_does_not_tip() -> void:
	_fx.reduced_motion = true
	_throw(0.3)
	var bowl: Transform3D = _fx._placed[_fx._bowls][0]
	var turn := CookFx.bowl_turn(_fx._spots[0].basis.x, 0.3 / CookFx.FLIGHT_SECONDS, true)
	assert_true(bowl.basis.is_equal_approx(turn.scaled(Vector3.ONE * 2.0)))


func test_a_short_stay_ends_the_throw_sooner() -> void:
	_fx.set_road(PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)]))
	_cook.pose("splash", CookModel.RELEASE_SECONDS)
	_fx.toss(_cook, TARGET, 1.0)
	_fx.advance(_cook, CookFx.FLIGHT_SECONDS + 0.5)
	assert_true(_fx.throwing())
	_fx.advance(_cook, 1.0)
	assert_false(_fx.throwing())
