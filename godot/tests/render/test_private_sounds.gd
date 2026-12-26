## The private effects when a build has them, and the public ones when it does not. The
## files' presence is faked, so these pass with or without a fetch.
extends GutTest

const SFX := "res://assets/audio/sfx/sfx_%s.ogg"
const PUBLIC := "res://assets/audio/sfx/sfx_scissor_snap.ogg"
## Public files standing in for private ones (`load` needs a real file), each unlike the
## fallback of the moment it stands for.
const DEATH := "res://assets/audio/sfx/sfx_metal_snap.ogg"
const OTHER_DEATH := "res://assets/audio/sfx/sfx_cardstock_fold.ogg"
const GRUNT := "res://assets/audio/sfx/sfx_thimble_clink.ogg"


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


func test_the_private_variation_plays_instead_of_the_public_sound() -> void:
	var player := _player([])
	player.private_sounds._variations = {"scrap_goblin_death": PackedStringArray([DEATH])}
	assert_true(player.play_sfx("scissor_snap", "scrap_goblin_death"))
	assert_eq(_playing(player), [DEATH])


func test_private_moments_throttle_apart_and_variations_together() -> void:
	var player := _player([])
	player.private_sounds._variations = {
		"scrap_goblin_death": PackedStringArray([DEATH, GRUNT]),
		"corrugated_orc_death": PackedStringArray([OTHER_DEATH]),
	}
	assert_true(player.play_sfx("scissor_snap", "scrap_goblin_death"))
	assert_false(player.play_sfx("scissor_snap", "scrap_goblin_death"))
	assert_true(player.play_sfx("scissor_snap", "corrugated_orc_death"))


func test_a_private_file_that_does_not_load_falls_back_to_the_public_sound() -> void:
	var player := _player([])
	# a resource that is there and is no sound
	player.private_sounds._variations = {
		"scrap_goblin_death": PackedStringArray(["res://render/private_sounds.gd"])
	}
	assert_true(player.play_sfx("scissor_snap", "scrap_goblin_death"))
	assert_eq(_playing(player), [PUBLIC])


func test_a_missing_number_does_not_drop_the_later_ones() -> void:
	var sounds := PrivateSounds.new()
	sounds.exists = func(path: String) -> bool:
		return path.ends_with("_2.ogg") or path.ends_with("_4.ogg")
	assert_eq(sounds.variations("scrap_goblin_death").size(), 2)


func test_many_deaths_cut_neither_a_warning_nor_a_shot() -> void:
	var player := _player([])
	var now := [0]
	player.clock = func() -> int: return now[0]
	player.private_sounds._variations = {"scrap_goblin_death": PackedStringArray([DEATH])}
	player.play_sfx("paper_tear_short")
	player.play_sfx("twang_spool_guard")
	for i in 20:
		now[0] += 1000
		player.play_death("scrapGoblin")
	var playing := _playing(player)
	assert_has(playing, SFX % "paper_tear_short")
	assert_has(playing, SFX % "twang_spool_guard")
	assert_eq(playing.count(DEATH), AudioPlayer.DEATH_VOICES)
	# and a crowd of shots leaves the deaths alone
	for i in 20:
		now[0] += 1000
		player.play_sfx("twang_spool_guard")
	assert_eq(_playing(player).count(DEATH), AudioPlayer.DEATH_VOICES)


func test_a_warning_survives_seven_later_non_death_sounds() -> void:
	var player := _player([])
	var now := [0]
	player.clock = func() -> int: return now[0]
	player.play_sfx("paper_tear_short")
	for i in 7:
		now[0] += 1000
		player.play_sfx("twang_spool_guard")
	assert_has(_playing(player), SFX % "paper_tear_short")


func test_a_goblin_grunts_on_about_one_death_in_three() -> void:
	var player := _player([])
	player.private_sounds._variations = {
		"scrap_goblin_death": PackedStringArray([DEATH]),
		"scrap_goblin_grunt": PackedStringArray([GRUNT]),
	}
	player.private_sounds.dice.seed = 7
	var now := [0]
	player.clock = func() -> int: return now[0]
	# later deaths take the grunt's voice again, so listen after each one
	var grunted := false
	for i in 300:
		now[0] += 1000
		player.play_death("scrapGoblin")
		grunted = grunted or _playing(player).has(GRUNT)
	assert_between(player.sfx_played() - 300, 70, 130, "about 100 grunts")
	assert_true(grunted, "with the grunt's own file")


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
