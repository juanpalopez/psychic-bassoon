## What the hero's select button shows, from the hero and whether it is selected (a pure
## function, so it is tested without a scene).
class_name HeroSelectState
extends RefCounted

const RULES := preload("res://content/game_rules.gd")

var visible := false
var enabled := false
var selected := false
## The share of its health the hero has left, 0 to 1.
var health := 0.0
## The seconds until a fallen hero returns, "" while it stands.
var text := ""


## Whole seconds until a fallen hero returns (0 while it stands).
static func seconds_left(hero: Hero) -> int:
	if hero == null or hero.alive:
		return 0
	return int(ceil(hero.respawn_timer - RULES.TIMER_EPSILON))


## The button's state for `hero` (null when the board has none). A pause changes nothing:
## selecting still works, and the order says it waits.
static func of(hero: Hero, chosen: bool) -> HeroSelectState:
	var shown := HeroSelectState.new()
	if hero == null:
		return shown
	shown.visible = true
	if not hero.alive:
		shown.text = "%ds" % seconds_left(hero)
		return shown
	shown.enabled = true
	shown.selected = chosen
	shown.health = clampf(hero.hp / hero.max_hp, 0.0, 1.0)
	return shown
