## The Knight's model follows the hero the game holds: which clip, which way, and in step with
## the game's blows.
extends GutTest

var _knight: KnightModel
var _hero: Hero


func before_each() -> void:
	_knight = add_child_autofree(KnightModel.new())
	_hero = Hero.new()
	_hero.interval = 1.0
	_knight.show_hero(_hero, null, 0.0)


func _foe_at(x: float, y: float) -> Foe:
	var foe := Foe.new()
	foe.x = x
	foe.y = y
	return foe


func test_every_clip_is_in_the_model() -> void:
	assert_true(_knight.loaded())
	for clip: String in ["idle", "run", "attack", "whirl", "fall", "rise"]:
		assert_true(_knight._player.has_animation(clip), clip)


func test_it_idles_runs_and_strikes() -> void:
	assert_eq(_knight.clip, "idle")
	_hero.path = [Vector2i(3, 0)] as Array[Vector2i]
	_knight.show_hero(_hero, null, 0.1)
	assert_eq(_knight.clip, "run")
	_hero.path = [] as Array[Vector2i]
	_knight.show_hero(_hero, _foe_at(1.0, 0.0), 0.1)
	assert_eq(_knight.clip, "attack")


func test_the_blade_lands_when_the_blow_falls() -> void:
	assert_almost_eq(KnightModel.strike_time(1.0, 1.0, 1.0), KnightModel.HIT_SECONDS, 1e-6)
	assert_almost_eq(KnightModel.strike_time(0.0, 1.0, 1.0), KnightModel.HIT_SECONDS, 1e-6)
	var half := fposmod(KnightModel.HIT_SECONDS + 0.5, 1.0)
	assert_almost_eq(KnightModel.strike_time(0.5, 1.0, 1.0), half, 1e-6, "it moves in between")


func test_the_finishing_blow_lands_and_follows_through() -> void:
	var foe := _foe_at(1.0, 0.0)
	_hero.cooldown = 0.03
	_knight.show_hero(_hero, foe, 0.03)
	foe.alive = false
	_knight.show_hero(_hero, null, 0.03)
	assert_eq(_knight.clip, "attack", "the swing goes on after the foe is gone")
	assert_almost_eq(_knight._time, KnightModel.HIT_SECONDS, 0.02, "at the blow")
	_knight.show_hero(_hero, null, 0.1)
	assert_eq(_knight.clip, "attack")
	_knight.show_hero(_hero, null, 2.0)
	assert_eq(_knight.clip, "idle")


func test_a_whirl_that_fells_the_held_foe_stays_a_whirl() -> void:
	var foe := _foe_at(1.0, 0.0)
	_knight.show_hero(_hero, foe, 0.03)
	foe.alive = false
	_hero.ability_cooldown = 15.0
	_knight.show_hero(_hero, null, 0.03)
	assert_eq(_knight.clip, "whirl")


func test_a_foe_let_go_alive_ends_the_swing() -> void:
	_knight.show_hero(_hero, _foe_at(1.0, 0.0), 0.03)
	_knight.show_hero(_hero, null, 0.03)
	assert_eq(_knight.clip, "idle")


func test_it_turns_to_the_foe() -> void:
	_knight.show_hero(_hero, _foe_at(0.0, 1.0), 1.0)
	var looks := Basis(Vector3.UP, _knight.facing) * Vector3.RIGHT
	assert_almost_eq(looks.z, 1.0, 1e-4)


func test_the_whirl_plays_once() -> void:
	_hero.ability_cooldown = 15.0
	_knight.show_hero(_hero, null, 0.1)
	assert_eq(_knight.clip, "whirl")
	_hero.ability_cooldown = 14.0
	_knight.show_hero(_hero, null, 1.0)
	assert_eq(_knight.clip, "idle")


func test_a_fallen_knight_lies_then_goes_and_rises() -> void:
	_hero.alive = false
	_knight.show_hero(_hero, null, 0.1)
	assert_eq(_knight.clip, "fall")
	assert_true(_knight.visible)
	_knight.show_hero(_hero, null, 5.0)
	assert_false(_knight.visible)
	_hero.alive = true
	_knight.show_hero(_hero, null, 0.1)
	assert_eq(_knight.clip, "rise")
	assert_true(_knight.visible)
	_knight.show_hero(_hero, null, 1.0)
	assert_eq(_knight.clip, "idle")


func test_a_foe_felled_in_one_blow_gets_one_swing() -> void:
	_knight.strike_down(Vector2(2.0, 0.0))
	_knight.show_hero(_hero, null, 0.05)
	assert_eq(_knight.clip, "attack")
	_knight.show_hero(_hero, null, 0.2)
	assert_almost_eq(_knight.step_in.x, 2.0 - KnightModel.STAND_OFF, 1e-4, "it steps in to it")
	_knight.show_hero(_hero, null, 1.0)
	_knight.show_hero(_hero, null, 0.5)
	assert_eq(_knight.clip, "idle")
	assert_eq(_knight.step_in, Vector2.ZERO, "and back to where the game has it")
