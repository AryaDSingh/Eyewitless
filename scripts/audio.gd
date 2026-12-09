extends Node
## Plays music, background ambience and sound effects from res://audio/<id>.ogg
## (or .wav / .mp3). A missing file is skipped, so the game runs before the
## sound is in. Only one sound effect plays at a time: a new one cuts the old
## one off, so sounds never pile up. The list of sounds is in docs/AUDIO_LIST.md.
##
## Also owns the click cooldown: hotspots, buttons and dialogue ignore clicks
## on the same thing that come less than CLICK_COOLDOWN seconds after the last
## one, so players can't spam them. Clicking something different only waits
## SWITCH_COOLDOWN (e.g. the last dialogue line, then the person again).

const AUDIO_DIR := "res://audio/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const FADE_SECONDS := 1.0
const SILENT_DB := -40.0
const CLICK_COOLDOWN := 1.0
## Overall volume (1.0 = the files as they are).
const MASTER_VOLUME := 1.0
## Where the Music and Sounds sliders in Options start (0..1), so there's room to turn up.
const DEFAULT_SLIDER := 0.5

## Gibberish voices: each bank is one file of syllables, audio/voice_bank_<bank>.ogg,
## with where each syllable starts and ends (seconds) in this file.
const VOICE_BANKS_FILE := "res://resources/voice_banks.json"
## People talking: the gibberish and recorded voices, about 33% louder than
## the files (playtest, 2026-11-29).
const BABBLE_DB := -3.5
const VOICE_DB := 2.5
## Clicking a different thing than last time only waits this long.
const SWITCH_COOLDOWN := 0.25

## Tests set this to 0 so they can click as fast as they like.
var click_cooldown := CLICK_COOLDOWN

var _last_click_msec := -100000
var _last_click_target: Object = null
var _missing: Dictionary = {}
var _fades: Dictionary = {}  # player -> Tween
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _tick: AudioStreamPlayer
var _babble: AudioStreamPlayer
var _banks: Dictionary = {}  # bank -> [[start, end], ...]
var _babble_voice: Dictionary = {}  # who's talking: {bank, pitch, drunk, shout}
var _babbling := false
var _syllable_end := 0.0
var _babble_gap := 0.0
var _babble_clock := 0.0
var _takes: Dictionary = {}  # sound id -> its numbered takes (id_1, id_2...)


func _ready() -> void:
	# The Music and Sounds buses are in default_bus_layout.tres: buses made in
	# code don't work in web builds.
	set_volume(MASTER_VOLUME, "Master")
	set_volume(DEFAULT_SLIDER, "Music")
	set_volume(DEFAULT_SLIDER, "Sounds")
	_music = _add_player("Music")
	_ambience = _add_player("Sounds")
	_sfx = _add_player("Sounds")
	_voice = _add_player("Sounds")
	_voice.volume_db = VOICE_DB
	_tick = _add_player("Sounds")
	_tick.volume_db = -14.0
	_babble = _add_player("Sounds")
	if FileAccess.file_exists(VOICE_BANKS_FILE):
		var banks = JSON.parse_string(FileAccess.get_file_as_string(VOICE_BANKS_FILE))
		if banks is Dictionary:
			_banks = banks


## True if enough time has passed since the last click that counted. `target`
## is what was clicked (a hotspot, the dialogue box, a screen...).
func try_click(target: Object = null) -> bool:
	var now := Time.get_ticks_msec()
	var wait := click_cooldown if target == _last_click_target else minf(click_cooldown, SWITCH_COOLDOWN)
	if now - _last_click_msec < wait * 1000.0:
		return false
	_last_click_msec = now
	_last_click_target = target
	return true


## pitch: e.g. 1.3 for a small dog's bark, 0.8 for a big one.
## An id with numbered takes instead of its own file (pigeon_accent_rafa ->
## pigeon_accent_rafa_1, _2...) plays one of them at random.
func play_sfx(id: String, pitch := 1.0) -> void:
	var stream := find_stream(_random_take(id))
	if stream == null:
		return
	# Swapping the stream stops the effect that was playing.
	_sfx.stream = stream
	_sfx.pitch_scale = pitch
	_sfx.play()


## Plays a recorded line (`~ voice` in a story, before the line it goes with).
## Its own player, so a sound effect doesn't cut the voice off.
func play_voice(id: String) -> void:
	_voice.stream = find_stream(id)
	if _voice.stream:
		_voice.play()


func is_voice_playing() -> bool:
	return _voice.playing


## The quiet tick while dialogue types out. Its own player, so it never cuts
## off a sound effect; the pitch wobbles a little so it doesn't drone.
func play_tick() -> void:
	if _tick.stream == null:
		_tick.stream = find_stream("sfx_text_tick")
	_tick.pitch_scale = randf_range(0.9, 1.15)
	_tick.play()


## The gibberish voice banks there are (names, sorted).
func voice_banks() -> Array:
	var names := _banks.keys()
	names.sort()
	return names


## Starts someone talking gibberish while their line types: one whole syllable
## after another from their bank, at their pitch (see GameState.voice_for).
func start_babble(voice: Dictionary) -> void:
	if not _banks.has(voice.get("bank", "")):
		return
	var stream := find_stream("voice_bank_" + voice.bank)
	if stream == null:
		return
	if _babble.stream != stream:
		_babble.stream = stream
	_babble_voice = voice
	_babbling = true
	_babble_gap = 0.0
	_next_syllable()


## The line has finished typing: the syllable that's playing finishes, then quiet.
func stop_babble() -> void:
	_babbling = false


func is_babbling() -> bool:
	return _babbling


func _process(delta: float) -> void:
	_babble_clock += delta
	if _babble.playing:
		if _babble.get_playback_position() >= _syllable_end:
			_babble.stop()
			_babble_gap = 0.04 if _babble_voice.get("drunk", false) else 0.015
	elif _babbling:
		_babble_gap -= delta
		if _babble_gap <= 0.0:
			_next_syllable()


func _next_syllable() -> void:
	var syllable: Array = _banks[_babble_voice.bank].pick_random()
	var pitch: float = _babble_voice.get("pitch", 1.0)
	if _babble_voice.get("shout", false):
		pitch *= 1.12
	if _babble_voice.get("drunk", false):
		pitch *= 0.85 * (1.0 + 0.12 * sin(_babble_clock * 4.0))  # slow and wobbly
	else:
		pitch *= randf_range(0.95, 1.05)
	_babble.pitch_scale = pitch
	_babble.volume_db = BABBLE_DB + (2.3 if _babble_voice.get("shout", false) else 0.0)
	_syllable_end = syllable[1]
	_babble.play(syllable[0])


## The n-th take of a sound (id_1, id_2, ... in turn), so one pigeon steps through
## its voice's takes on each click. A sound with no numbered takes is just itself.
func take(id: String, n: int) -> String:
	_random_take(id)  # fills _takes[id]
	var takes: Array = _takes[id]
	return id if takes.is_empty() else takes[n % takes.size()]


func _random_take(id: String) -> String:
	if not _takes.has(id):
		var takes: Array[String] = []
		if not _has_sound(id):
			while _has_sound("%s_%d" % [id, takes.size() + 1]):
				takes.append("%s_%d" % [id, takes.size() + 1])
		_takes[id] = takes
	return id if _takes[id].is_empty() else _takes[id].pick_random()


func _has_sound(id: String) -> bool:
	for extension in EXTENSIONS:
		if ResourceLoader.exists("%s%s.%s" % [AUDIO_DIR, id, extension]):
			return true
	return false


## Called when the player moves on, so a line's voice never talks over the next.
func stop_voice() -> void:
	_voice.stop()


## Fades to a new music track. An empty id keeps the current music.
func play_music(id: String) -> void:
	if id != "":
		_crossfade(_music, id)


## Fades to a new background loop. An empty id fades the ambience out.
func play_ambience(id: String) -> void:
	_crossfade(_ambience, id)


## Makes the music sound like it's coming through a wall (the bar). The
## cutoff is on the Music bus's Muffle effect (Audio tab). Desktop only: web
## builds skip audio effects.
func set_muffled(muffled: bool) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, muffled)


func set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)


func is_muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index("Master"))


## Volume from 0.0 to 1.0, for the "Music" or "Sounds" slider.
func get_volume(bus_name: String) -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus_name)))


func set_volume(linear: float, bus_name: String) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus_name), linear_to_db(linear))


func find_stream(id: String) -> AudioStream:
	if id.is_empty():
		return null
	for extension in EXTENSIONS:
		var path := "%s%s.%s" % [AUDIO_DIR, id, extension]
		if ResourceLoader.exists(path):
			return load(path)
	if not _missing.has(id):
		_missing[id] = true
		push_warning("No sound file for '%s' in %s (skipped)" % [id, AUDIO_DIR])
	return null


func _crossfade(player: AudioStreamPlayer, id: String) -> void:
	if player.get_meta("id", "") == id:
		return
	player.set_meta("id", id)
	if _fades.has(player):
		_fades[player].kill()
	var tween := create_tween()
	_fades[player] = tween
	# Back to the same sound before its fade-out finished (A, B, back to A): just fade it up again.
	if id != "" and player.playing and player.stream != null and player.stream == find_stream(id):
		tween.tween_property(player, "volume_db", 0.0, FADE_SECONDS / 2)
		return
	if player.playing:
		tween.tween_property(player, "volume_db", SILENT_DB, FADE_SECONDS / 2)
	tween.tween_callback(_start_loop.bind(player, id))
	tween.tween_property(player, "volume_db", 0.0, FADE_SECONDS / 2).from(SILENT_DB)


func _start_loop(player: AudioStreamPlayer, id: String) -> void:
	var stream := find_stream(id)
	# shortcut: only .ogg and .mp3 loop; a .wav loop needs its loop points set in the import dock.
	if stream and "loop" in stream:
		stream.loop = true
	player.stream = stream
	if stream:
		player.play()
	else:
		player.stop()




func _add_player(bus_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	add_child(player)
	return player
