## The hero's token in the bottom-right corner, under Whirl: a tap asks to select the hero or
## to let it go. It draws what it is told and never owns the selection; `main.gd` does. A
## second hero would be a second button.
class_name HeroSelectButton
extends Button

signal toggle_requested

const HEROES := preload("res://content/heroes.gd")
const ICONS := {HEROES.KNIGHT: preload("res://assets/icons/hero_knight.png")}
const ICON_SIZE := 64
## The health bar's place, inside the card, above its bottom edge.
const BAR_SIDE := 12.0
const BAR_HEIGHT := 11.0
const BAR_BOTTOM := 9.0
## The bar redraws when health moves by one of these steps (about a pixel).
const HEALTH_STEPS := 64

# what was last drawn, so a frame with nothing new builds no string and no state object
var _key := Vector3i(-1, -1, -1)
var _health := 0.0
var _seconds := Label.new()


func _init() -> void:
	name = "HeroSelect"
	theme = preload("res://ui/hud_theme.tres")
	theme_type_variation = &"HeroToken"
	custom_minimum_size = Vector2(HudLayout.ROW, HudLayout.ROW)
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	var rect := HudLayout.hero_rect(Vector2.ZERO)
	offset_left = rect.position.x
	offset_top = rect.position.y
	offset_right = rect.end.x
	offset_bottom = rect.end.y
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	add_theme_constant_override("icon_max_width", ICON_SIZE)
	# the portrait is drawn well below its size, so it needs its mipmaps
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_seconds.theme_type_variation = &"HeroSeconds"
	_seconds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seconds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seconds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seconds.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_seconds)
	visible = false
	pressed.connect(func() -> void: toggle_requested.emit())


## Keeps the token as wide as `other` draws, so the two in the corner share their left and
## right edges; the ability button's width changes with its words.
func follow_width(other: Control) -> void:
	var fit := func() -> void: offset_left = offset_right - maxf(HudLayout.ROW, other.size.x)
	other.resized.connect(fit)
	fit.call()


## Shows `hero`; `covered` hides it while the build bar or the tower panel is open.
func show_hero(hero: Hero, chosen: bool, covered: bool) -> void:
	var share := 0.0 if hero == null else hero.hp / hero.max_hp
	var flags := (1 if hero != null else 0) + (2 if hero != null and hero.alive else 0)
	flags += (4 if covered else 0) + (8 if chosen else 0)
	var key := Vector3i(int(ceil(share * HEALTH_STEPS)), HeroSelectState.seconds_left(hero), flags)
	if key == _key:
		return
	_key = key
	var state := HeroSelectState.of(hero, chosen)
	visible = state.visible and not covered
	if not state.visible:
		return
	disabled = not state.enabled
	theme_type_variation = &"HeroTokenSelected" if state.selected else &"HeroToken"
	icon = ICONS.get(hero.type)
	var hero_name: String = HEROES.DEFS[hero.type].name
	tooltip_text = ("Let the %s go" if state.selected else "Select the %s") % hero_name
	accessibility_name = tooltip_text
	_seconds.text = state.text
	_health = state.health
	queue_redraw()


## The countdown shown over a fallen hero, for tests.
func seconds_text() -> String:
	return _seconds.text


## The health bar's whole track, inside the token.
func bar_rect() -> Rect2:
	var at := Vector2(BAR_SIDE, size.y - BAR_BOTTOM - BAR_HEIGHT)
	return Rect2(at, Vector2(size.x - 2.0 * BAR_SIDE, BAR_HEIGHT))


## The part of the track drawn full: the hero's share of its health.
func fill_rect() -> Rect2:
	var track := bar_rect()
	return Rect2(track.position, Vector2(track.size.x * _health, track.size.y))


func _draw() -> void:
	draw_rect(bar_rect(), get_theme_color(&"health_back", &"HeroToken"))
	draw_rect(fill_rect(), get_theme_color(&"health", &"HeroToken"))
