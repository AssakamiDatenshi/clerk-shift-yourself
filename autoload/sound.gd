extends Node
## Sound. A file assets/sounds/<name>.wav or .ogg replaces the synthesized placeholder.
## One-shots: click, type, paper, phone, done, fail, tick, axe, laugh, car.
## Loops: crowd, city, music. Press M to mute.

const RATE := 22050
const SOUNDS := "res://assets/sounds/"
const VOLUME := {"click": -16.0, "type": -17.0, "paper": -14.0, "phone": -20.0, "done": -12.0,
	"fail": -14.0, "tick": -16.0, "axe": -6.0, "laugh": -15.0, "car": -16.0,
	"crowd": -14.0, "city": -16.0, "music": -17.0}
const LOOPS := ["crowd", "city", "music"]

var current := ""
var volume := 80          # master volume, percent
var muted := false
var _cache: Dictionary = {}
var _players: Array = []
var _loops: Array = []
var _next := 0
var _timers: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	volume = int(Config.get_value("volume"))
	muted = bool(Config.get_value("muted"))
	AudioServer.set_bus_volume_db(0, linear_to_db(volume / 100.0))
	AudioServer.set_bus_mute(0, muted)
	for _i in 8:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	for _i in LOOPS.size():
		var player := AudioStreamPlayer.new()
		add_child(player)
		_loops.append(player)


func set_volume(percent: int) -> void:
	volume = clampi(percent, 0, 100)
	AudioServer.set_bus_volume_db(0, linear_to_db(volume / 100.0))
	Config.set_value("volume", volume)


## 100 -> 80 -> 60 -> 40 -> 20 -> 100
func cycle_volume() -> void:
	set_volume(100 if volume <= 20 else volume - 20)


func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	Config.set_value("muted", muted)


func mute_text() -> String:
	return Texts.t("settings.sound_off" if muted else "settings.sound_on")


func volume_text() -> String:
	return Texts.t("settings.volume", {"n": volume})


func play(sound: String) -> void:
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream(sound)
	player.volume_db = VOLUME.get(sound, -12.0)
	player.pitch_scale = randf_range(0.9, 1.1) if sound in ["type", "paper", "laugh"] else 1.0
	player.play()


## "office": keys, paper and phones. "street": a Friday night. "": silence.
func ambience(kind: String) -> void:
	if kind == current:
		return
	current = kind
	_timers = {}
	for i in LOOPS.size():
		var player: AudioStreamPlayer = _loops[i]
		if kind == "street":
			player.stream = stream(LOOPS[i])
			player.volume_db = VOLUME[LOOPS[i]]
			player.play()
		else:
			player.stop()


func _process(delta: float) -> void:
	if current == "office":
		# the lower the floor, the busier it sounds
		var quiet := 1.0 + GameState.level() * 0.35
		_every("type", delta, 0.05, 0.45 * quiet)
		_every("paper", delta, 1.5, 4.0 * quiet)
		_every("phone", delta, 5.0 * quiet, 12.0 * quiet)
	elif current == "street":
		_every("laugh", delta, 1.5, 4.5)
		_every("car", delta, 3.0, 8.0)


func _every(sound: String, delta: float, from: float, to: float) -> void:
	_timers[sound] = float(_timers.get(sound, randf_range(from, to))) - delta
	if _timers[sound] <= 0.0:
		_timers[sound] = randf_range(from, to)
		play(sound)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_M:
		toggle_mute()


func stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		var result: AudioStream = null
		for extension in [".ogg", ".wav"]:
			if result == null and ResourceLoader.exists(SOUNDS + sound + extension):
				result = load(SOUNDS + sound + extension)
		if result == null:
			result = _synthesize(sound)
		elif LOOPS.has(sound):
			if result is AudioStreamOggVorbis:
				result.loop = true
			elif result is AudioStreamWAV:
				result.loop_mode = AudioStreamWAV.LOOP_FORWARD
				result.loop_end = int(result.get_length() * result.mix_rate)
		_cache[sound] = result
	return _cache[sound]


# ---------------------------------------------------------------- placeholders

func _synthesize(sound: String) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	match sound:
		"click":
			samples = _tone(0.04, 700.0, 700.0, true)
		"type":
			samples = _noise(0.025, 0.8, 4.0)
		"paper":
			samples = _noise(0.28, 0.45, 1.0, true)
		"phone":
			for part in [true, false, true]:
				var ring := _tone(0.35, 440.0, 440.0, false)
				var second := _tone(0.35, 480.0, 480.0, false)
				for i in ring.size():
					ring[i] = (ring[i] + second[i]) * 0.5 if part else 0.0
				if not part:
					ring.resize(int(RATE * 0.2))
				samples.append_array(ring)
		"done":
			for note in [523.0, 659.0, 784.0]:
				samples.append_array(_tone(0.09, note, note, true))
		"fail":
			samples = _tone(0.32, 220.0, 90.0, true)
		"tick":
			samples = _tone(0.02, 1200.0, 1200.0, false)
		"axe":
			samples = _noise(0.35, 0.3, 1.0, true)
			samples.append_array(_tone(0.5, 110.0, 35.0, true))
		"laugh":
			var pitch := randf_range(220.0, 360.0)
			for i in 5:
				samples.append_array(_tone(0.09, pitch - i * 14.0, pitch - i * 18.0 - 20.0, false, 3))
				samples.append_array(_silence(0.05))
		"car":
			samples = _noise(1.8, 0.08, 1.0, true)
		"crowd":
			samples = _crowd(4.0)
		"city":
			samples = _noise(4.0, 0.03, 0.0)
		"music":
			# an eighties bass line
			for note in [55.0, 55.0, 82.4, 55.0, 65.4, 65.4, 98.0, 65.4, 49.0, 49.0, 73.4, 49.0, 73.4, 73.4, 110.0, 82.4]:
				samples.append_array(_tone(0.25, note, note, true))
		_:
			samples = _silence(0.05)
	return _wav(samples, LOOPS.has(sound))


func _silence(seconds: float) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * seconds))
	return samples


## A decaying tone sliding between two pitches.
func _tone(seconds: float, from: float, to: float, square: bool, harmonics: int = 1) -> PackedFloat32Array:
	var samples := _silence(seconds)
	var phase := 0.0
	var count := samples.size()
	for i in count:
		var part := float(i) / count
		phase += TAU * lerpf(from, to, part) / RATE
		var value := 0.0
		if square:
			value = 0.35 if sin(phase) > 0.0 else -0.35
		else:
			for h in range(1, harmonics + 1):
				value += sin(phase * h) / h * 0.6
		samples[i] = value * minf(1.0, part * 20.0) * (1.0 - part)
	return samples


## Filtered noise. smoothing 0..1: lower is duller. decay 0 keeps it constant (for loops).
func _noise(seconds: float, smoothing: float, decay: float, swell: bool = false) -> PackedFloat32Array:
	var samples := _silence(seconds)
	var value := 0.0
	var count := samples.size()
	for i in count:
		var part := float(i) / count
		value += (randf_range(-1.0, 1.0) - value) * smoothing
		var envelope := 1.0
		if swell:
			envelope = sin(PI * part)
		elif decay > 0.0:
			envelope = pow(1.0 - part, decay)
		samples[i] = value * envelope
	return samples


## Murmur of voices: a few tones that change like syllables.
func _crowd(seconds: float) -> PackedFloat32Array:
	var samples := _silence(seconds)
	var syllable := int(RATE * 0.14)
	for voice in 5:
		var phase := 0.0
		var pitch := 150.0
		var loudness := 0.0
		for i in samples.size():
			if i % syllable == 0:
				pitch = randf_range(130.0, 420.0)
				loudness = randf_range(0.0, 0.22) if randf() < 0.75 else 0.0
			phase += TAU * pitch / RATE
			var envelope := sin(PI * float(i % syllable) / syllable)
			samples[i] += (sin(phase) + sin(phase * 2.7) * 0.4) * loudness * envelope
	return samples


func _wav(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = samples.size()
	return wav
