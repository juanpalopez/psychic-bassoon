## The intro wave as a sequence of steps. Each step waits for something the player does:
## read the goal (Next), tap a socket, build a tower, select the hero and send them, start a
## wave, watch it clear. Skip ends it from anywhere. It holds no nodes; the scene tells it
## what happened and shows its words.
class_name IntroFlow
extends RefCounted

signal finished(skipped: bool)

enum Step { IDLE, GOAL, PICK_SOCKET, PICK_TOWER, SELECT_HERO, SEND_HERO, START_WAVE, WATCH, DONE }
enum Event {
	NEXT,
	SOCKET_SELECTED,
	TOWER_BUILT,
	WAVE_LAUNCHED,
	WAVE_CLEARED,
	HERO_SELECTED,
	HERO_LET_GO,
	HERO_ORDERED,
	HERO_ROSE,
}

const GUIDE := preload("res://content/guide.gd")
const KEYS := {
	Step.GOAL: "goal",
	Step.PICK_SOCKET: "pick_socket",
	Step.PICK_TOWER: "pick_tower",
	Step.SELECT_HERO: "select_hero",
	Step.SEND_HERO: "send_hero",
	Step.START_WAVE: "start_wave",
	Step.WATCH: "watch",
	Step.DONE: "done",
}

var _step := Step.IDLE
var _has_hero := true
# followed in every step, so the hero steps know it when they begin
var _hero_selected := false
# a fallen hero cannot be tapped, so no step asks for it
var _hero_fallen := false


## `has_hero`: there is a standing one (without, the hero steps are left out).
## `hero_selected`: it is selected already.
func start(has_hero: bool = true, hero_selected: bool = false) -> void:
	_step = Step.GOAL
	_has_hero = has_hero
	_hero_selected = hero_selected
	_hero_fallen = false


func step() -> Step:
	return _step


func is_active() -> bool:
	return _step != Step.IDLE


## What happened in the game. An event that does not belong to the step is ignored, except
## that a tower built or a wave launched early jumps ahead (the player knew what to do).
func notify(event: Event) -> void:
	if event == Event.HERO_SELECTED or event == Event.HERO_LET_GO:
		_hero_selected = event == Event.HERO_SELECTED
	elif event == Event.HERO_ROSE:
		_hero_fallen = false
	match _step:
		Step.GOAL:
			if event == Event.NEXT:
				_step = Step.PICK_SOCKET
		Step.PICK_SOCKET:
			if event == Event.SOCKET_SELECTED:
				_step = Step.PICK_TOWER
			elif event == Event.TOWER_BUILT:
				_step = _after_tower()
			elif event == Event.WAVE_LAUNCHED:
				_step = Step.WATCH
		Step.PICK_TOWER:
			if event == Event.TOWER_BUILT:
				_step = _after_tower()
			elif event == Event.WAVE_LAUNCHED:
				_step = Step.WATCH
		Step.SELECT_HERO, Step.SEND_HERO:
			_notify_hero_step(event)
		Step.START_WAVE:
			if event == Event.WAVE_LAUNCHED:
				_step = Step.WATCH
		Step.WATCH:
			if event == Event.WAVE_CLEARED:
				_step = Step.DONE
		Step.DONE:
			if event == Event.NEXT:
				_finish(false)


## The hero fell: a hero step is left for the wave, or for starting one when none runs.
func hero_fell(wave_running: bool) -> void:
	_hero_fallen = true
	if _step == Step.SELECT_HERO or _step == Step.SEND_HERO:
		_step = Step.WATCH if wave_running else Step.START_WAVE


func skip() -> void:
	if is_active():
		_finish(true)


## The words of the step, or "" when the intro is not running.
func text() -> String:
	return GUIDE.INTRO[KEYS[_step]].text if KEYS.has(_step) else ""


## The name of the HUD control the step points at, or "".
func target() -> String:
	return GUIDE.INTRO[KEYS[_step]].target if KEYS.has(_step) else ""


## Whether the sockets glow: while the player is asked to tap one.
func highlights_sockets() -> bool:
	return _step == Step.PICK_SOCKET


## Whether the bubble offers Next: only where the player has nothing to do on the map.
func offers_next() -> bool:
	return _step == Step.GOAL or _step == Step.DONE


## Whether the bubble is the small one, to leave the map free while the player acts on it.
func compact() -> bool:
	return is_active() and _step != Step.GOAL and _step != Step.DONE


## The step after the first tower: the hero's, when there is one.
func _after_tower() -> Step:
	if not _has_hero or _hero_fallen:
		return Step.START_WAVE
	return Step.SEND_HERO if _hero_selected else Step.SELECT_HERO


func _notify_hero_step(event: Event) -> void:
	match event:
		Event.HERO_SELECTED:
			_step = Step.SEND_HERO
		Event.HERO_LET_GO:
			_step = Step.SELECT_HERO
		Event.HERO_ORDERED:
			_step = Step.START_WAVE
		Event.WAVE_LAUNCHED:
			_step = Step.WATCH


func _finish(skipped: bool) -> void:
	_step = Step.IDLE
	finished.emit(skipped)
