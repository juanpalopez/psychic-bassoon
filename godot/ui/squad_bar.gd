## The prototype's heroes on the left edge: a card each (name, health, what it is doing) that
## picks the hero and shows it, and beside it the button of its ability.
class_name SquadBar
extends VBoxContainer

signal hero_chosen(hero: Hero)
signal cast_requested(hero: Hero)

const RULES := preload("res://content/game_rules.gd")
const CARD := Vector2(150.0, 74.0)
const FIRST_WORDS := "Build on the 5 open sites. Tap purple ink to send a hero to clear it."
const ABILITIES := {
	"valleyKnight": "Whirl",
	"campCook": "Feed\ntowers",
	"lanternScribe": "Flare",
}

var _cards: Array[Button] = []
var _casts: Array[Button] = []
var _bars: Array[ProgressBar] = []
var _heroes: Array[Hero] = []


func _init() -> void:
	theme = preload("res://ui/hud_theme.tres")
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = HudLayout.EDGE
	offset_top = -HudLayout.BOTTOM_CLEAR
	offset_bottom = -HudLayout.BOTTOM_CLEAR
	add_theme_constant_override("separation", 6)


func bind(game: GameState) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_cards.clear()
	_casts.clear()
	_bars.clear()
	_heroes = [] as Array[Hero]
	visible = game.reclaim != null
	if not visible:
		return
	_heroes = game.reclaim.heroes
	for hero in _heroes:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var card := _button(CARD)
		card.pressed.connect(func() -> void: hero_chosen.emit(hero))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_left = 14.0
		bar.offset_right = -14.0
		bar.offset_top = -20.0
		bar.offset_bottom = -12.0
		card.add_child(bar)
		var spell := _button(Vector2(92.0, CARD.y))
		spell.pressed.connect(func() -> void: cast_requested.emit(hero))
		row.add_child(card)
		row.add_child(spell)
		add_child(row)
		_cards.append(card)
		_casts.append(spell)
		_bars.append(bar)


func show_state(game: GameState, picked: Hero, covered: bool, paused: bool) -> void:
	if game.reclaim == null:
		return
	visible = not covered
	for i in _heroes.size():
		var hero := _heroes[i]
		_cards[i].text = (
			"%s%s\n%s\n"
			% ["> " if hero == picked else "", SquadView.hero_name(hero), doing(game, hero)]
		)
		_cards[i].button_pressed = hero == picked
		_bars[i].value = 100.0 * hero.hp / hero.max_hp
		var wait := int(ceil(hero.ability_cooldown))
		var word: String = ABILITIES.get(hero.type, "Ability")
		_casts[i].disabled = paused or not hero.alive or wait > 0
		_casts[i].text = word if wait <= 0 else "%ds" % wait


## What a hero is doing, in a word or two.
static func doing(game: GameState, hero: Hero) -> String:
	if not hero.alive:
		return "Back in %ds" % int(ceil(hero.respawn_timer))
	if hero.foe_id != -1:
		return "Fighting"
	if not hero.path.is_empty():
		return "Walking"
	for anchor in game.reclaim.clearing:
		var gap := game.map.socket_centre(anchor).distance_to(Vector2(hero.x, hero.y))
		if gap <= float(game.reclaim.rules.clear_reach):
			return "Clearing ink"
	return "Ready"


func _button(size: Vector2) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ActionButton"
	button.custom_minimum_size = size
	button.add_theme_font_size_override("font_size", 17)
	button.toggle_mode = false
	return button
