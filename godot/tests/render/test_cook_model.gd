## The Camp Cook's model follows a hero: which clip, which way, and in step with the blows.
extends GutTest

var _cook: CookModel
var _hero: Hero


func before_each() -> void:
	_cook = add_child_autofree(CookModel.new())
	_hero = Hero.new()
	_hero.interval = 1.2
	_cook.show_hero(_hero, null, 0.0)


func _foe_at(x: float, y: float) -> Foe:
	var foe := Foe.new()
	foe.x = x
	foe.y = y
	return foe


func test_it_idles_runs_and_strikes() -> void:
	assert_true(_cook.loaded())
	assert_eq(_cook.clip, "idle")
	_hero.path = [Vector2i(3, 0)] as Array[Vector2i]
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "run")
	_hero.path = [] as Array[Vector2i]
	_cook.show_hero(_hero, _foe_at(1.0, 0.0), 0.1)
	assert_eq(_cook.clip, "attack")


func _position() -> float:
	return _cook._player.current_animation_position


func test_the_ladle_lands_when_the_blow_falls() -> void:
	var foe := _foe_at(1.0, 0.0)
	_hero.cooldown = 0.6
	_cook.show_hero(_hero, foe, 0.1)
	var half := fposmod(
		CookModel.HIT_SECONDS + 0.5 * _cook.length("attack"), _cook.length("attack")
	)
	assert_almost_eq(_position(), half, 1e-3, "posed by the game's cooldown, between blows")
	_hero.cooldown = 0.0
	_cook.show_hero(_hero, foe, 0.1)
	assert_almost_eq(_position(), CookModel.HIT_SECONDS, 1e-3)


func test_the_finishing_blow_lands_and_follows_through() -> void:
	var foe := _foe_at(1.0, 0.0)
	_hero.cooldown = 0.03
	_cook.show_hero(_hero, foe, 0.03)
	foe.alive = false
	_cook.show_hero(_hero, null, 0.03)
	assert_eq(_cook.clip, "attack", "the swing goes on after the foe is gone")
	assert_almost_eq(_position(), CookModel.HIT_SECONDS, 0.02, "at the blow")
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "attack")
	_cook.show_hero(_hero, null, 2.0)
	assert_eq(_cook.clip, "idle")


func test_a_foe_felled_in_one_blow_gets_one_swing() -> void:
	_cook.strike_down(Vector2(0.0, 2.0))
	_cook.show_hero(_hero, null, 0.05)
	assert_eq(_cook.clip, "attack")
	var looks := Basis(Vector3.UP, _cook.facing) * Vector3.RIGHT
	assert_gt(looks.z, 0.0, "it turns to where the foe stood")
	var before := _position()
	_cook.strike_down(Vector2(0.0, 2.0))
	assert_eq(_cook._time, before, "a second one right after shares the swing")
	_cook.show_hero(_hero, null, 2.0)
	assert_eq(_cook.clip, "idle")


func test_it_turns_to_where_the_foe_is_drawn() -> void:
	_cook.show_hero(_hero, _foe_at(1.0, 0.0), 1.0, Vector2(0.0, 1.0))
	var looks := Basis(Vector3.UP, _cook.facing) * Vector3.RIGHT
	assert_almost_eq(looks.z, 1.0, 1e-4)


func test_it_turns_the_way_it_walks_at_its_pace() -> void:
	var before := _cook.facing
	_hero.path = [Vector2i(3, 0)] as Array[Vector2i]
	_hero.x = 0.1
	_cook.show_hero(_hero, null, 0.05)
	assert_almost_eq(
		absf(angle_difference(before, _cook.facing)), CookModel.TURN_SPEED * 0.05, 1e-4
	)


func test_the_food_leaves_the_ladle_once_a_throw() -> void:
	_hero.ability_cooldown = 25.0
	_cook.show_hero(_hero, null, 0.1)
	assert_false(_cook.threw)
	_hero.ability_cooldown = 24.0
	_cook.show_hero(_hero, null, CookModel.RELEASE_SECONDS - 0.05)
	assert_false(_cook.threw, "not yet")
	_cook.show_hero(_hero, null, 0.1)
	assert_true(_cook.threw)
	_cook.show_hero(_hero, null, 0.1)
	assert_false(_cook.threw, "once")


func test_a_second_throw_starts_again() -> void:
	_hero.ability_cooldown = 25.0
	_cook.show_hero(_hero, null, 0.1)
	_cook.show_hero(_hero, null, 1.0)
	_hero.ability_cooldown = 26.0
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "splash")
	assert_almost_eq(_position(), 0.0, 1e-3)


func test_a_looping_clip_wraps() -> void:
	_cook.pose("idle", _cook.length("idle") + 1.0)
	assert_almost_eq(_position(), 1.0, 1e-3)


func test_the_throw_plays_to_its_end() -> void:
	_hero.ability_cooldown = 25.0
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "splash")
	_hero.ability_cooldown = 24.0
	_cook.show_hero(_hero, _foe_at(1.0, 0.0), 0.5)
	assert_eq(_cook.clip, "splash", "a foe does not cut it short")
	_cook.show_hero(_hero, null, _cook.length("splash"))
	assert_eq(_cook.clip, "idle")


func test_it_turns_to_the_foe() -> void:
	_cook.show_hero(_hero, _foe_at(0.0, 1.0), 1.0)
	var looks := Basis(Vector3.UP, _cook.facing) * Vector3.RIGHT
	assert_almost_eq(looks.z, 1.0, 1e-4)


func test_a_fallen_cook_lies_then_goes_and_rises() -> void:
	_hero.alive = false
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "fall")
	_cook.show_hero(_hero, null, _cook.length("fall") + CookModel.LIE_SECONDS - 0.1)
	assert_true(_cook.visible, "he lies a while")
	_cook.show_hero(_hero, null, 0.2)
	assert_false(_cook.visible)
	_hero.alive = true
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "rise")
	assert_true(_cook.visible)
	_cook.show_hero(_hero, null, 0.5)
	assert_eq(_cook.clip, "rise", "a rise plays to its end")
	_cook.show_hero(_hero, null, 3.0)
	assert_eq(_cook.clip, "idle")


func test_a_walk_cuts_the_rise_short() -> void:
	_hero.alive = false
	_cook.show_hero(_hero, null, 0.1)
	_hero.alive = true
	_cook.show_hero(_hero, null, 0.1)
	_hero.path = [Vector2i(3, 0)] as Array[Vector2i]
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "run")


func test_a_new_games_hero_starts_over() -> void:
	_hero.alive = false
	_cook.show_hero(_hero, null, 0.1)
	_cook.show_hero(Hero.new(), null, 0.1)
	assert_eq(_cook.clip, "idle")
	assert_true(_cook.visible)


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


func test_the_model_says_where_its_pot_is_and_what_colours_it() -> void:
	assert_not_null(_cook.colour_map())
	_cook.pose("idle", 0.0)
	var at := Vector3(-0.39, 0.44, 0.13)
	var first := _cook.carried("pot", at)
	_cook.pose("fall", _cook.length("fall"))
	assert_false(_cook.carried("pot", at).is_equal_approx(first), "it goes with the bone")


func test_a_long_frame_still_throws_the_food() -> void:
	_hero.ability_cooldown = 25.0
	_cook.show_hero(_hero, null, 0.1)
	_hero.ability_cooldown = 24.0
	_cook.show_hero(_hero, null, _cook.length("splash") + 1.0)
	assert_true(_cook.threw)
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "idle")


func test_a_throw_is_not_cut_for_a_swing() -> void:
	_hero.ability_cooldown = 25.0
	_cook.show_hero(_hero, null, 0.1)
	_cook.strike_down(Vector2(0.0, 2.0))
	assert_eq(_cook.clip, "splash")


func test_a_walk_or_a_fall_ends_the_swing() -> void:
	_cook.strike_down(Vector2(0.0, 2.0))
	_hero.path = [Vector2i(3, 0)] as Array[Vector2i]
	_cook.show_hero(_hero, null, 0.05)
	assert_eq(_cook.clip, "run")
	_hero.path = [] as Array[Vector2i]
	_cook.strike_down(Vector2(0.0, 2.0))
	_hero.alive = false
	_cook.show_hero(_hero, null, 0.05)
	_hero.alive = true
	_cook.show_hero(_hero, null, 0.05)
	_cook.show_hero(_hero, null, _cook.length("rise"))
	assert_eq(_cook.clip, "idle", "no swing is left over after he rises")
