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


func test_the_ladle_lands_when_the_blow_falls() -> void:
	var at_blow := CookModel.strike_time(0.0, 1.2, 1.2)
	assert_almost_eq(at_blow, CookModel.HIT_SECONDS, 1e-6)
	var half := fposmod(CookModel.HIT_SECONDS + 0.6, 1.2)
	assert_almost_eq(CookModel.strike_time(0.6, 1.2, 1.2), half, 1e-6, "it moves in between")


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
	assert_true(_cook.visible)
	_cook.show_hero(_hero, null, 5.0)
	assert_false(_cook.visible)
	_hero.alive = true
	_cook.show_hero(_hero, null, 0.1)
	assert_eq(_cook.clip, "rise")
	assert_true(_cook.visible)
	_cook.show_hero(_hero, null, 3.0)
	assert_eq(_cook.clip, "idle")
