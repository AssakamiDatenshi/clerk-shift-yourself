extends Node
## Sound. A file assets/sounds/<name>.ogg, .wav or .mp3 replaces the synthesized placeholder
## (scripts/synth.gd). The placeholders are prepared on a worker thread at the start, so
## nothing stutters when a sound is first needed. Press M to mute.
## One-shots: click, tick, done, fail, promotion, steps, tension, axe (events),
## morning, hurry, thief, lunch, buy, day_end (signals of the day),
## alley_steps, breath, swing, hit (the scene in the alley),
## type, paper, phone (office), laugh, cheer, glass, car, horn (evening street).
## Loops: hum (office), crowd, city, music (evening street), shark_pulse and shark_wind (the
## Shark, scripts/mask.gd; the office is ducked under them). Shark one-shots: shark, shark_off,
## shark_denied, stomach, shark_ready, shark_step.
## Music: assets/audio/music/menu_theme on the menu screens (tools/make_music.py makes the
## placeholder) and work_theme during the working day, quietly under the office
## (tools/make_work_music.py). A track rises when its place opens and dies away when it is
## left. The tracks and the disco of the street go through the "Music" bus, which has a
## volume of its own in the settings (music_volume); the master volume applies to all.

const Synth := preload("res://scripts/synth.gd")
const SoundFile := preload("res://scripts/synth_file.gd")
const SOUNDS := "res://assets/sounds/"
## The placeholders rendered ahead of time for the browser build (tools/web_sounds.tscn): a
## web build has no threads, and synthesizing them at the start would freeze it for seconds.
## Left out of the Windows export; the player's own files in SOUNDS still come first.
const WEB_SOUNDS := "res://assets/sounds_web/"
const MUSIC := "res://assets/audio/music/"
const MENU_THEME := "menu_theme"
const WORK_THEME := "work_theme"
## The Shark's own track (tools/make_shark_music.py): it rises over the slowed office while
## Shift is held and keeps its own tempo, so the world sounds slow and the hero does not.
const SHARK_THEME := "shark_theme"
const MENU_SCREENS := ["menu", "difficulty", "name_input", "stats"]   # where it is heard
## Level of each track at full, dB: the theme of the day stays under the office. The whole mix
## is set for the default volumes (80% and 70%): quieter, and laptop speakers lose it.
const MUSIC_DB := {MENU_THEME: 2.0, WORK_THEME: -6.0, SHARK_THEME: 0.0}
const MUSIC_BUS := "Music"
const MUSIC_SOUNDS := ["music"]   # loops of an ambience that are music too
const MUSIC_IN := 2.5     # seconds from silence to full
const MUSIC_OUT := 1.4    # and back
## The loops of a place cross over when it changes: the new ones rise, the old die away, seconds.
const LOOP_IN := 1.6
const LOOP_OUT := 1.2
const EXTENSIONS := [".ogg", ".wav", ".mp3"]
## Mix levels in dB, applied to placeholders and to the player's files alike. The order is
## the order of preparation: what is heard first comes first.
const VOLUME := {"click": -7.0, "tick": -5.0, "done": -2.0, "fail": -8.0,
	"type": -6.0, "paper": -6.0, "phone": -5.0, "hum": -15.0,
	"promotion": 0.0, "morning": -5.0, "hurry": -5.0, "thief": -3.0, "lunch": -5.0,
	"buy": -5.0, "day_end": -4.0, "rush": -5.0, "stamp": 0.0,
	"shark": -1.0, "shark_off": -5.0, "shark_denied": -3.0, "stomach": -2.0, "shark_ready": -6.0,
	"shark_step": -9.0, "shark_pulse": -9.0, "shark_wind": -11.0,
	"crowd": -4.0, "city": -7.0, "music": -6.0,
	"laugh": -2.0, "cheer": -3.0, "glass": -8.0, "car": -5.0, "horn": -12.0,
	"steps": 0.0, "tension": -3.0, "axe": 0.0,
	"alley_steps": 0.0, "breath": -2.0, "swing": 0.0, "hit": 0.0}
const LOOPS := ["hum", "crowd", "city", "music", "shark_pulse", "shark_wind"]
## The Shark (scripts/mask.gd): its own loops come up fast and go slowly; the office sinks under them.
const SHARK_LOOPS := ["shark_pulse", "shark_wind"]
const SHARK_IN := 0.3
const SHARK_OUT := 0.9
const SHARK_DUCK_DB := 9.0   # how much quieter the office and its music are under the Shark
const SHARK_PITCH := 0.16    # and how much lower and slower they sound: the world is in slow motion
const AMBIENCE_LOOPS := {"office": ["hum"], "street": ["crowd", "city", "music"]}
## Random pitch spread, so that a repeated sound does not sound mechanical.
const PITCH := {"type": 0.15, "paper": 0.12, "phone": 0.06, "laugh": 0.18, "cheer": 0.12,
	"glass": 0.1, "car": 0.12, "horn": 0.1, "shark_step": 0.08, "stomach": 0.08}
## The same sound is not started again sooner than this, seconds (no loud pile-ups).
const MIN_GAP := {"shark": 0.3, "shark_off": 0.3, "shark_denied": 0.5, "stomach": 2.5, "shark_ready": 1.0,
	"shark_step": 0.12, "paper": 0.09, "type": 0.025, "tick": 0.025, "click": 0.025}
## Office: people typing at once on floors 1..5, and how much calmer each floor up is.
const TYPISTS := [3, 3, 2, 2, 1]
const CALM_PER_FLOOR := 0.45
## Sounds of an ambience: [pause from, pause to, first from, first to], seconds.
const OFFICE_EVENTS := {"paper": [1.5, 4.0, 0.4, 1.5], "phone": [4.0, 9.0, 1.5, 4.0]}
const STREET_EVENTS := {"laugh": [1.5, 4.0, 0.2, 0.8], "glass": [2.5, 7.0, 0.8, 2.0],
	"cheer": [7.0, 15.0, 2.5, 5.0], "car": [3.5, 9.0, 1.0, 3.0], "horn": [11.0, 24.0, 5.0, 10.0]}
const EVENT_PLAYERS := 8
const AMBIENT_PLAYERS := 10
## Time for the audio thread to let go of stopped sounds before the game closes, seconds.
const QUIT_DELAY := 0.15

## Every one-shot of an event or of the interface that starts (tests listen to it).
signal played(sound: String)

var current := ""
var volume := 80          # master volume, percent
var music_volume := 70    # the Music bus, percent
var muted := false
var folder := SOUNDS      # where the player's files are looked for
var _cache: Dictionary = {}
var _players: Array = []       # sounds of events and of the interface
var _ambient: Array = []       # background one-shots, silenced with their ambience
var _loops: Dictionary = {}    # loop name -> player
var _loop_level: Dictionary = {}   # loop name -> 0 silent .. 1 full, on its way to what is wanted
var music_player: AudioStreamPlayer
var shark_music: AudioStreamPlayer   # the Shark's track, on the Music bus
var music_wanted := false      # a menu screen is up
var music_track := ""          # the track in music_player
var music_level := 0.0         # 0 silent .. 1 full, on its way to what is wanted
var shark_wanted := false      # the Shark is on in the office
var shark_level := 0.0         # 0 none .. 1 full: the Shark's loops, and how far the office is ducked
var _timers: Dictionary = {}
var _bursts: Dictionary = {}   # typist -> keys left in the current burst
var _last: Dictionary = {}     # sound -> when it was last started, ms
var _built: Dictionary = {}    # placeholders made by the worker thread
var _mutex := Mutex.new()
var _task := -1
var _abort := false
var _quitting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	volume = clampi(int(Config.get_value("volume")), 0, 100)
	music_volume = clampi(int(Config.get_value("music_volume")), 0, 100)
	muted = bool(Config.get_value("muted"))
	_make_music_bus()
	_apply_master()
	_apply_music()
	for _i in EVENT_PLAYERS:
		_players.append(_new_player())
	for _i in AMBIENT_PLAYERS:
		_ambient.append(_new_player())
	for sound in LOOPS:
		_loops[sound] = _new_player()
		if sound in MUSIC_SOUNDS:
			_loops[sound].bus = MUSIC_BUS
	music_player = _new_player()
	music_player.bus = MUSIC_BUS
	shark_music = _new_player()
	shark_music.bus = MUSIC_BUS
	get_tree().root.child_entered_tree.connect(_on_root_child)
	_first_screen.call_deferred()
	get_tree().auto_accept_quit = false  # closing the window goes through quit_game
	prepare()


## The first screen (the main menu at start) entered the tree before this autoload began to
## listen for screens, so _on_root_child never saw it: without this the menu stayed silent.
func _first_screen() -> void:
	var scene := get_tree().current_scene
	if scene and not scene.scene_file_path.is_empty():
		music_wanted = scene.scene_file_path.get_file().get_basename() in MENU_SCREENS


func _exit_tree() -> void:
	_abort = true
	_wait_for_task()
	_release_players()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


## Closes the game: silences everything first, so that no sound is still playing (and
## reported as leaked) when the engine shuts down. The bots in tests/ pass their exit code.
func quit_game(exit_code: int = 0) -> void:
	if _quitting:
		return
	_quitting = true
	_abort = true
	set_process(false)
	_release_players()
	await get_tree().create_timer(QUIT_DELAY, true, false, true).timeout
	get_tree().quit(exit_code)


func _release_players() -> void:
	for player in _players + _ambient + _loops.values() + [music_player, shark_music]:
		player.stop()
		player.stream = null


func _new_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	return player


## Loads the player's files at once and builds the missing placeholders in the background.
func prepare() -> void:
	_wait_for_task()
	var missing: Array = []
	for sound in VOLUME:
		if _cache.has(sound):
			continue
		var own := _from_file(sound)
		if own:
			_cache[sound] = own
		else:
			missing.append(sound)
	_abort = false
	_task = WorkerThreadPool.add_task(_build.bind(missing), false, "sound placeholders")


## Forgets everything loaded; the next request looks at the files again.
func reload() -> void:
	_abort = true
	_wait_for_task()
	_abort = false
	_cache.clear()
	_built.clear()


func _wait_for_task() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Runs on a worker thread.
func _build(sounds: Array) -> void:
	for sound in sounds:
		if _abort:
			return
		_mutex.lock()
		var ready_already := _built.has(sound)
		_mutex.unlock()
		if ready_already:
			continue
		var made: AudioStreamWAV = Synth.new().render(sound, LOOPS.has(sound))
		_mutex.lock()
		_built[sound] = made
		_mutex.unlock()


# ---------------------------------------------------------------- master volume

func set_volume(percent: int) -> void:
	volume = clampi(percent, 0, 100)
	_apply_master()
	Config.set_value("volume", volume)


## 100 -> 80 -> 60 -> 40 -> 20 -> 100
func cycle_volume() -> void:
	set_volume(100 if volume <= 20 else volume - 20)


func toggle_mute() -> void:
	muted = not muted
	_apply_master()
	Config.set_value("muted", muted)


func _apply_master() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume / 100.0, 0.0001)))
	AudioServer.set_bus_mute(0, muted or volume == 0)


# ---------------------------------------------------------------- music volume

## The bus of the music, sent into the master bus; made once, when the game starts.
func _make_music_bus() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) >= 0:
		return
	# the mix is loud: sounds that meet must not crackle (a browser build plays samples past
	# the bus effects, so there it would do nothing)
	if not OS.has_feature("web"):
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, limiter)
	# Not add_bus(): in a browser build it puts the new bus in front of the master one, the
	# master then sends into it, nothing reaches the speakers and the whole game is silent.
	# A larger count appends the bus behind the master on every platform.
	AudioServer.bus_count += 1
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, MUSIC_BUS)
	AudioServer.set_bus_send(index, "Master")


func set_music_volume(percent: int) -> void:
	music_volume = clampi(percent, 0, 100)
	_apply_music()
	Config.set_value("music_volume", music_volume)


## 100 -> 80 -> 60 -> 40 -> 20 -> 0 (off) -> 100
func cycle_music() -> void:
	set_music_volume(100 if music_volume <= 0 else maxi(0, music_volume - 20))


func _apply_music() -> void:
	var index := AudioServer.get_bus_index(MUSIC_BUS)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(music_volume / 100.0, 0.0001)))
	AudioServer.set_bus_mute(index, music_volume == 0)


func music_text() -> String:
	if music_volume == 0:
		return Texts.t("settings.music_off")
	return Texts.t("settings.music", {"n": music_volume})


func mute_text() -> String:
	return Texts.t("settings.sound_off" if muted else "settings.sound_on")


func volume_text() -> String:
	return Texts.t("settings.volume", {"n": volume})


## M mutes everywhere, pause included, but not while a text field is being typed into.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.physical_keycode != KEY_M:
		return
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	toggle_mute()


# ---------------------------------------------------------------- playing

## A sound of an event or of the interface.
func play(sound: String) -> void:
	_start(_players, sound, 0.0)


## Stops every one-shot at once: a scene that wants silence. Loops are left to ambience().
func hush() -> void:
	for player in _players + _ambient:
		player.stop()


## Starts a one-shot on a free player of the pool (or on the one busy the longest).
func _start(pool: Array, sound: String, quieter: float) -> void:
	if _quitting:
		return
	var now := Time.get_ticks_msec()
	if MIN_GAP.has(sound) and _last.has(sound) and now - int(_last[sound]) < float(MIN_GAP[sound]) * 1000.0:
		return
	_last[sound] = now
	var player: AudioStreamPlayer = pool[0]
	for other in pool:
		if not other.playing:
			player = other
			break
		if int(other.get_meta("started", 0)) < int(player.get_meta("started", 0)):
			player = other
	player.set_meta("started", now)
	player.set_meta("sound", sound)
	player.stream = stream(sound)
	player.volume_db = float(VOLUME.get(sound, -12.0)) - quieter
	var spread: float = PITCH.get(sound, 0.0)
	player.pitch_scale = randf_range(1.0 - spread, 1.0 + spread) * (_slow() if pool == _ambient else 1.0)
	player.play()
	if pool == _players:
		played.emit(sound)


## A new screen is about to start: whatever the old one was still playing stops, except
## the click that led here. This comes before the new screen's _ready, so its own sounds stay.
func _on_root_child(node: Node) -> void:
	if node.scene_file_path.is_empty():
		return  # not a screen
	for player in _players + _ambient:
		if player.get_meta("sound", "") != "click":
			player.stop()
	music_wanted = node.scene_file_path.get_file().get_basename() in MENU_SCREENS
	shark_wanted = false


## The track of the place: the menu theme on a menu screen, the theme of the day in the
## office (the morning and the loading screen included), silence elsewhere.
func wanted_track() -> String:
	if music_wanted:
		return MENU_THEME
	if current == "office":
		return WORK_THEME
	return ""


## The wanted track rises; another one dies away first. Volume and mute of the settings
## apply to it through the Music bus and the master bus.
func _fade_music(delta: float) -> void:
	var wanted := wanted_track()
	if not music_player.playing and wanted != "":
		var track := _music_stream(wanted)
		if not track:
			return
		music_player.stream = track
		music_track = wanted
		music_level = 0.0
		music_player.volume_db = -60.0
		music_player.play()
	var rising := wanted != "" and wanted == music_track
	music_level = move_toward(music_level, 1.0 if rising else 0.0,
		delta / (MUSIC_IN if rising else MUSIC_OUT))
	if not music_player.playing:
		return
	if music_level <= 0.0:
		music_player.stop()
		music_track = ""
	else:
		# squared: an even rise to the ear
		music_player.pitch_scale = _slow()
		music_player.volume_db = float(MUSIC_DB.get(music_track, -12.0)) \
			+ linear_to_db(maxf(0.001, music_level * music_level)) - _duck()


## The player's track if there is one, else the placeholder; null without either file.
func _music_stream(track: String) -> AudioStream:
	if not _cache.has(track):
		var found: AudioStream = null
		for extension in EXTENSIONS:
			var path: String = MUSIC + track + extension
			if FileAccess.file_exists(path):
				found = SoundFile.read(path)
			elif not OS.has_feature("editor") and ResourceLoader.exists(path):
				found = load(path) as AudioStream
			if found and found.get_length() > 0.0:
				_set_loop(found, true)
				break
		_cache[track] = found
	return _cache[track]


## "office": hum, keys, paper and phones. "street": a Friday night. "": silence. The loops
## of the old place die away while those of the new one rise (_fade_loops); the one-shots
## of the old place ring out.
func ambience(kind: String) -> void:
	if kind == current or _quitting:
		return
	current = kind
	_timers = {}
	_bursts = {}
	for sound in AMBIENCE_LOOPS.get(kind, []):
		var player: AudioStreamPlayer = _loops[sound]
		if not player.playing:
			player.stream = stream(sound)
			_loop_level[sound] = 0.0
			player.volume_db = -60.0
			player.play()


## The Shark is on or off (the office calls it every frame). Leaving the office turns it off.
func shark_mode(on: bool) -> void:
	shark_wanted = on and current == "office" and not _quitting


## Every loop on its way to full if its place is on, to silence (and stopped) if not.
func _fade_loops(delta: float) -> void:
	var wanted: Array = AMBIENCE_LOOPS.get(current, [])
	shark_level = move_toward(shark_level, 1.0 if shark_wanted else 0.0,
		delta / (SHARK_IN if shark_wanted else SHARK_OUT))
	_fade_shark_music()
	for sound in LOOPS:
		var player: AudioStreamPlayer = _loops[sound]
		var shark := SHARK_LOOPS.has(sound)
		if shark and shark_level > 0.0 and not player.playing:
			player.stream = stream(sound)
			player.volume_db = -60.0
			player.play()
		if not player.playing:
			_loop_level[sound] = 0.0
			continue
		var level := shark_level if shark else move_toward(float(_loop_level.get(sound, 0.0)),
			1.0 if wanted.has(sound) else 0.0, delta / (LOOP_IN if wanted.has(sound) else LOOP_OUT))
		_loop_level[sound] = level
		if level <= 0.0:
			player.stop()
		else:
			player.volume_db = float(VOLUME[sound]) + linear_to_db(maxf(0.001, level * level)) \
				- (0.0 if shark else _duck())
			player.pitch_scale = 1.0 if shark else _slow()


## The Shark's track follows the Shark's loops; it starts from its first beat every time.
func _fade_shark_music() -> void:
	if shark_level <= 0.0:
		if shark_music.playing:
			shark_music.stop()
		return
	if not shark_music.playing:
		var track := _music_stream(SHARK_THEME)
		if not track:
			return
		shark_music.stream = track
		shark_music.play()
	shark_music.volume_db = float(MUSIC_DB[SHARK_THEME]) + linear_to_db(maxf(0.001, shark_level * shark_level))


## How many dB the office and its music sink under the Shark.
func _duck() -> float:
	return SHARK_DUCK_DB * shark_level if current == "office" else 0.0


## The pitch of the office and its music: lower and slower in the Shark's slow motion.
func _slow() -> float:
	return 1.0 - SHARK_PITCH * shark_level if current == "office" else 1.0


func _process(delta: float) -> void:
	_fade_music(delta)
	_fade_loops(delta)
	if current == "office":
		# the lower the floor, the busier it sounds
		var level := clampi(GameState.level(), 0, TYPISTS.size() - 1)
		var calm := 1.0 + level * CALM_PER_FLOOR
		for typist in int(TYPISTS[level]):
			_type(typist, delta, calm)
		_events(OFFICE_EVENTS, delta, calm)
	elif current == "street":
		_events(STREET_EVENTS, delta, 1.0)


func _events(events: Dictionary, delta: float, calm: float) -> void:
	for sound in events:
		var times: Array = events[sound]
		if not _timers.has(sound):
			_timers[sound] = randf_range(times[2], times[3]) * calm
		_timers[sound] -= delta
		if _timers[sound] <= 0.0:
			_timers[sound] = randf_range(times[0], times[1]) * calm
			# some are nearer, some farther away
			_start(_ambient, sound, randf_range(0.0, 6.0) + _duck())


## One colleague at a keyboard: a quick burst of keys, then a pause.
func _type(typist: int, delta: float, calm: float) -> void:
	var timer := "type %d" % typist
	if not _timers.has(timer):
		_timers[timer] = randf_range(0.0, 0.6) * (typist + 1)
	_timers[timer] -= delta
	if _timers[timer] > 0.0:
		return
	var left: int = _bursts.get(typist, 0)
	if left <= 0:
		left = randi_range(4, 16)
	left -= 1
	_bursts[typist] = left
	_timers[timer] = randf_range(0.07, 0.19) if left > 0 else randf_range(0.5, 2.2) * calm
	_start(_ambient, "type", typist * 2.5 + randf_range(0.0, 3.0) + _duck())


# ---------------------------------------------------------------- streams

## The stream of a sound: the player's file if it can be read, else the placeholder.
func stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		var result := _from_file(sound)
		if result == null:
			result = _placeholder(sound)
		_cache[sound] = result
	return _cache[sound]


## Ready from the worker thread, or built right now if it is wanted before that.
func _placeholder(sound: String) -> AudioStream:
	_mutex.lock()
	var made: AudioStream = _built.get(sound)
	_mutex.unlock()
	if made == null:
		made = Synth.new().render(sound, LOOPS.has(sound))
		_mutex.lock()
		_built[sound] = made
		_mutex.unlock()
	return made


func _from_file(sound: String) -> AudioStream:
	var places: Array = [folder]
	if OS.has_feature("web") and folder == SOUNDS:
		places.append(WEB_SOUNDS)
	for place in places:
		for extension in EXTENSIONS:
			var path: String = place + sound + extension
			var result: AudioStream = null
			if FileAccess.file_exists(path):
				# read directly: works for a freshly dropped file the editor has not imported
				result = SoundFile.read(path)
			elif not OS.has_feature("editor") and ResourceLoader.exists(path):
				# an exported game keeps only the imported copy
				result = load(path) as AudioStream
			if result and result.get_length() > 0.0:
				_set_loop(result, LOOPS.has(sound))
				return result
	return null


## Loops must loop and one-shots must end, whatever the file itself says.
func _set_loop(result: AudioStream, looped: bool) -> void:
	if result is AudioStreamOggVorbis or result is AudioStreamMP3:
		result.loop = looped
	elif result is AudioStreamWAV:
		if not looped:
			result.loop_mode = AudioStreamWAV.LOOP_DISABLED
			return
		# one frame is left after the loop point for the engine to read
		var last := maxi(1, roundi(result.get_length() * result.mix_rate) - 1)
		# loop points written into the file are respected
		if result.loop_mode == AudioStreamWAV.LOOP_DISABLED or result.loop_end <= result.loop_begin:
			result.loop_mode = AudioStreamWAV.LOOP_FORWARD
			result.loop_begin = 0
			result.loop_end = last
		else:
			result.loop_end = mini(result.loop_end, last)
