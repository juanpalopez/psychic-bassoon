## Plays the music and sound effects it is told to. Browsers block audio before the
## first tap, so nothing starts until `unlock` (called on the first press); music asked
## for before that starts then. It never reads the game; the scene feeds it.
class_name AudioPlayer
extends Node

const DIRECTORY := "res://assets/audio/"
const SFX_VOICES := 11
## The voices that deaths and their grunts have to themselves: they are long, and in a crowd
## they would otherwise cut off shots and warnings.
const DEATH_VOICES := 3
## The same effect inside this many milliseconds plays once (a crowd of kills is one snap).
const SFX_MIN_GAP_MSEC := 60
const MUSIC_VOLUME_DB := -8.0

## Milliseconds since start; tests replace it so they never wait on the wall clock.
var clock: Callable = Time.get_ticks_msec
## The effects a build may carry besides the public ones.
var private_sounds := PrivateSounds.new()

var _unlocked := false
var _muted := false
var _music_key := ""
var _sfx_count := 0
var _music: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _next_death_voice := 0
var _last_msec := {}
var _confirmed := false
var _music_starts := 0
## A tune was chosen while muted and has not been started.
var _music_stale := false


func _ready() -> void:
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_VOLUME_DB
	add_child(_music)
	for i in SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func unlock() -> void:
	if _unlocked:
		return
	_unlocked = true
	_apply_music()


## iOS Safari counts only the end of a touch as a gesture for audio, so the first release
## after the unlock starts the music again, once, in case the first start was refused.
func confirm_unlock() -> void:
	if not _unlocked or _confirmed:
		return
	_confirmed = true
	_apply_music()


func is_unlocked() -> bool:
	return _unlocked


func set_muted(value: bool) -> void:
	_muted = value
	if _music != null:
		_music.stream_paused = value
		# a tune chosen while muted was never started; start it now
		if not value and _music_stale:
			_apply_music()
	if value:
		for voice in _voices:
			voice.stop()


func is_muted() -> bool:
	return _muted


## How many times a tune was started.
func music_starts() -> int:
	return _music_starts


## Whether any effect is sounding now.
func any_voice_playing() -> bool:
	for voice in _voices:
		if voice.playing:
			return true
	return false


## Whether the music is held back by the mute: paused, or chosen and not started yet.
func is_music_paused() -> bool:
	return _music.stream_paused or (_muted and _music_stale)


## How many effects started (the throttled and muted ones do not count).
func sfx_played() -> int:
	return _sfx_count


## The music key playing now, or "" before the first tap.
func playing_music() -> String:
	return _music_key if _unlocked else ""


func set_music(key: String) -> void:
	if key == _music_key:
		return
	_music_key = key
	_apply_music()


## Plays a variation of the private `moment` when the build has one, and otherwise the
## public sound `key`. A `death` takes one of the death voices. Returns whether a sound started.
func play_sfx(key: String, moment: String = "", death: bool = false) -> bool:
	if not _unlocked or _muted:
		return false
	var path := private_sounds.pick(moment)
	# variations of one moment share its gap, as one public key does
	var gap_key := key if path == "" else moment
	if gap_key == "":
		return false
	var now: int = clock.call()
	if _last_msec.has(gap_key) and now - int(_last_msec[gap_key]) < SFX_MIN_GAP_MSEC:
		return false
	_last_msec[gap_key] = now
	var stream: AudioStream = null if path == "" else load(path) as AudioStream
	# a private file that does not load must not silence the event
	if stream == null and key != "":
		stream = _load("sfx/sfx_" + key)
	if stream == null:
		return false
	_sfx_count += 1
	var voice: AudioStreamPlayer
	if death:
		voice = _voices[_next_death_voice]
		_next_death_voice = (_next_death_voice + 1) % DEATH_VOICES
	else:
		voice = _voices[DEATH_VOICES + _next_voice]
		_next_voice = (_next_voice + 1) % (SFX_VOICES - DEATH_VOICES)
	voice.stream = stream
	voice.play()
	return true


## A foe's death, and with some of them its grunt.
func play_death(foe_type: String) -> void:
	var played := play_sfx(
		SoundMap.EVENT_SOUNDS[GameEvent.Kind.FOE_KILLED],
		SoundMap.PRIVATE_DEATHS.get(foe_type, ""),
		true
	)
	if played and private_sounds.comes_up(SoundMap.GRUNT_CHANCE):
		play_sfx("", SoundMap.PRIVATE_GRUNTS.get(foe_type, ""), true)


func _apply_music() -> void:
	if not _unlocked or _music_key == "":
		return
	var stream := _load("music/music_" + _music_key)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if _muted:
		# starting the player even for an instant is audible on the web, so a muted game
		# only remembers the tune and starts it when the sound comes back
		_music.stop()
		_music.stream = stream
		_music.stream_paused = true
		_music_stale = true
		return
	_music_stale = false
	_music.stream = stream
	if stream != null:
		_music_starts += 1
		_music.play()
	_music.stream_paused = false


func _load(name: String) -> AudioStream:
	return load(DIRECTORY + name + ".ogg") as AudioStream
