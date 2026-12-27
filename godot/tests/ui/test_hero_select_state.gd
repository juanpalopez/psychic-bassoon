## What the hero's select button shows, from the hero and whether it is selected.
extends GutTest


func _hero() -> Hero:
	var hero := Hero.new()
	hero.max_hp = 320.0
	hero.hp = 320.0
	return hero


func test_no_hero_hides_it() -> void:
	assert_false(HeroSelectState.of(null, true).visible)


func test_a_standing_hero_can_be_selected() -> void:
	var state := HeroSelectState.of(_hero(), false)
	assert_true(state.visible)
	assert_true(state.enabled)
	assert_false(state.selected)
	assert_eq(state.health, 1.0)
	assert_eq(state.text, "")


func test_it_shows_the_selection_and_the_health_share() -> void:
	var hero := _hero()
	hero.hp = 80.0
	var state := HeroSelectState.of(hero, true)
	assert_true(state.selected)
	assert_eq(state.health, 0.25)


func test_a_fallen_hero_shows_the_seconds_until_return() -> void:
	var hero := _hero()
	hero.alive = false
	hero.hp = 0.0
	hero.respawn_timer = 11.2
	var state := HeroSelectState.of(hero, true)
	assert_true(state.visible)
	assert_false(state.enabled)
	assert_false(state.selected)
	assert_eq(state.health, 0.0)
	assert_eq(state.text, "12s")
