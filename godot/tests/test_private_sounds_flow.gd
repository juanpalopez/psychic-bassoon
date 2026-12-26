## The private sounds through the main scene, with public files standing in for them: each
## unlike the public sound of its event.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")
const MORTAR_STAND_IN := "res://assets/audio/sfx/sfx_cardstock_fold.ogg"
const ORC_STAND_IN := "res://assets/audio/sfx/sfx_paper_tear.ogg"


func _main() -> Node:
	var main := MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await get_tree().process_frame
	main.set_process(false)
	return main


## Seconds after its shot when the first drawn dart lands.
func _first_landing(main: Node) -> float:
	var shots := main.get_node("Shots") as ShotsView
	return ShotsView.landing_of(shots.shot_kind(0), shots.drawn_from(0), shots.drawn_to(0))


func _main_with_private_sounds() -> Node:
	var main := await _main()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	main._input(press)
	var audio: AudioPlayer = main._audio
	audio.private_sounds._variations = {
		"thimble_mortar_fire": PackedStringArray([MORTAR_STAND_IN]),
		"corrugated_orc_death": PackedStringArray([ORC_STAND_IN]),
	}
	return main


## The sound files the voices were last given.
func _given(main: Node) -> Array:
	var paths := []
	for child in (main._audio as AudioPlayer).get_children():
		var voice := child as AudioStreamPlayer
		if voice.stream != null:
			paths.append(voice.stream.resource_path)
	return paths


func test_a_mortar_shot_plays_its_private_sound() -> void:
	var main := await _main_with_private_sounds()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("thimbleMortar", 1, false, game)
	TowerFireKit.foe(game, scene.near, "cardboardGolem")
	main._process(0.05)
	assert_has(_given(main), MORTAR_STAND_IN)


func test_a_held_kill_sounds_as_its_foe_when_the_dart_lands() -> void:
	var main := await _main_with_private_sounds()
	var game: GameState = main.game()
	var scene := TowerFireKit.scene("spoolGuard", 1, false, game)
	TowerFireKit.foe(game, scene.near, "corrugatedOrc").hp = 1.0
	main._process(0.0)
	main._process(0.05)
	var lands := _first_landing(main)
	assert_does_not_have(_given(main), ORC_STAND_IN, "not before the dart lands")
	main._process(lands)
	assert_has(_given(main), ORC_STAND_IN)


func test_a_kill_with_nothing_in_flight_sounds_at_once() -> void:
	var main := await _main_with_private_sounds()
	var game: GameState = main.game()
	# a beam draws no shot, so nothing holds its kill back
	var scene := TowerFireKit.scene("prismSpire", 1, false, game)
	TowerFireKit.foe(game, scene.near, "corrugatedOrc").hp = 0.01
	main._process(0.05)
	assert_true(game.foes.is_empty(), "the sim has killed it")
	assert_has(_given(main), ORC_STAND_IN)
