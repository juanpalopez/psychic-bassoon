## The private effects when a build has them, and the public ones when it does not. The
## files' presence is faked, so these pass with or without a fetch.
extends GutTest

const PUBLIC := "res://assets/audio/sfx/sfx_scissor_snap.ogg"


## A player whose build has `count` variations of each of `moments`, all sounding like
## the public snap (`load` needs a real file).
func _player(moments: Array[String], count: int = 2) -> AudioPlayer:
	var player := AudioPlayer.new()
	add_child_autofree(player)
	player.private_sounds = PrivateSounds.new()
	player.private_sounds.exists = func(path: String) -> bool:
		for moment in moments:
			for number in range(1, count + 1):
				if path.ends_with("/sfx_%s_%d.ogg" % [moment, number]):
					return true
		return false
	player.clock = func() -> int: return 1000
	player.unlock()
	return player


func test_variations_are_the_numbered_files_that_exist() -> void:
	var sounds := _player(["scrap_goblin_death"], 3).private_sounds
	var paths := sounds.variations("scrap_goblin_death")
	assert_eq(paths.size(), 3)
	assert_eq(paths[0], "res://private_sounds/sfx_scrap_goblin_death_1.ogg")
	assert_eq(sounds.variations("corrugated_orc_death").size(), 0)
	assert_eq(sounds.pick("corrugated_orc_death"), "")
	assert_eq(sounds.pick(""), "")


func test_every_variation_gets_picked() -> void:
	var sounds := _player(["scrap_goblin_death"], 4).private_sounds
	sounds.dice.seed = 1
	var picked := {}
	for i in 100:
		picked[sounds.pick("scrap_goblin_death")] = true
	assert_eq(picked.size(), 4)


func test_without_the_files_the_public_sound_plays() -> void:
	var player := _player([])
	assert_true(player.play_sfx("scissor_snap", "scrap_goblin_death"))
	assert_eq(_playing(player), [PUBLIC])
	assert_false(player.play_sfx("scissor_snap", "corrugated_orc_death"), "one snap for a crowd")
	assert_false(player.play_sfx("", "scrap_goblin_grunt"), "and nothing has no fallback")


func test_private_moments_throttle_apart_and_variations_together() -> void:
	var player := _player([])
	# fake paths cannot be loaded, so the public file stands in for the private ones
	player.private_sounds._variations = {
		"scrap_goblin_death": PackedStringArray([PUBLIC, PUBLIC]),
		"corrugated_orc_death": PackedStringArray([PUBLIC]),
	}
	assert_true(player.play_sfx("scissor_snap", "scrap_goblin_death"))
	assert_false(player.play_sfx("scissor_snap", "scrap_goblin_death"))
	assert_true(player.play_sfx("scissor_snap", "corrugated_orc_death"))


func test_a_goblin_grunts_on_about_one_death_in_three() -> void:
	var player := _player([])
	player.private_sounds._variations = {
		"scrap_goblin_death": PackedStringArray([PUBLIC]),
		"scrap_goblin_grunt": PackedStringArray([PUBLIC]),
	}
	player.private_sounds.dice.seed = 7
	var now := [0]
	player.clock = func() -> int: return now[0]
	for i in 300:
		now[0] += 1000
		player.play_death("scrapGoblin")
	assert_between(player.sfx_played() - 300, 70, 130, "about 100 grunts")


func test_a_death_names_its_moment_by_the_foe() -> void:
	var game := Game.create(1)
	var event := GameEvent.of(GameEvent.Kind.FOE_KILLED)
	event.foe_type = "corrugatedOrc"
	assert_eq(SoundMap.private_for(event, game), "corrugated_orc_death")
	event.foe_type = "razorMoth"
	assert_eq(SoundMap.private_for(event, game), "")


func test_the_mortar_has_its_own_shot() -> void:
	var game := Game.create(1)
	var tower := Tower.new()
	tower.id = 7
	tower.type = "thimbleMortar"
	game.towers.append(tower)
	var event := GameEvent.of(GameEvent.Kind.TOWER_FIRED)
	event.tower_id = 7
	assert_eq(SoundMap.private_for(event, game), "thimble_mortar_fire")
	tower.type = "spoolGuard"
	assert_eq(SoundMap.private_for(event, game), "")


func _playing(player: AudioPlayer) -> Array:
	var paths := []
	for child in player.get_children():
		var voice := child as AudioStreamPlayer
		if voice.stream != null:
			paths.append(voice.stream.resource_path)
	return paths
