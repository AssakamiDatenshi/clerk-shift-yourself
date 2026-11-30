extends RefCounted
## Code-made placeholder sounds: 16-bit mono, 22050 Hz. One instance renders one sound and
## touches nothing outside of itself, so it may run on a worker thread.
## Loops are built periodically (events wrap round the end, filters are warmed up on the
## same data), so the last sample flows into the first one without a click.
## Every sound is normalised to the same peak; the mix levels live in autoload/sound.gd.

const RATE := 22050
const PEAK := 0.8                # peak of every placeholder, leaves headroom
const FADE_IN := 0.002           # seconds, one-shots only
const FADE_OUT := 0.012
## Vowels of the babbling voices: two formant frequencies, Hz.
const VOWELS := [[730.0, 1090.0], [530.0, 1840.0], [390.0, 1990.0], [570.0, 840.0], [440.0, 1020.0], [640.0, 1190.0]]

var out := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
var looped := false


## The finished stream of one sound; an unknown name gives a moment of silence.
func render(sound: String, loop: bool) -> AudioStreamWAV:
	return to_wav(samples(sound, loop), loop)


func samples(sound: String, loop: bool) -> PackedFloat32Array:
	looped = loop
	rng.seed = hash("clerk " + sound)  # the same sound on every launch
	var method := "_make_" + sound
	if has_method(method):
		call(method)
		_finish()
	else:
		_length(0.05)
	return out


static func to_wav(data: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var count := data.size()
	# a loop carries its first frame once more at the end: the engine reads one frame past
	# the loop point when it resamples
	var stored := count + 1 if loop else count
	var bytes := PackedByteArray()
	bytes.resize(stored * 2)
	for i in stored:
		bytes.encode_s16(i * 2, int(clampf(data[i % count], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	return wav


## Removes the constant offset, softens the edges of one-shots and normalises.
func _finish() -> void:
	var count := out.size()
	var mean := 0.0
	for value in out:
		mean += value
	mean /= maxi(1, count)
	for i in count:
		out[i] -= mean
	if not looped:
		var rise := mini(count, int(RATE * FADE_IN))
		for i in rise:
			out[i] *= float(i) / rise
		var fall := mini(count, int(RATE * FADE_OUT))
		for i in fall:
			out[count - 1 - i] *= float(i) / fall
	var top := 0.0
	for value in out:
		top = maxf(top, absf(value))
	if top > 0.0:
		var gain := PEAK / top
		for i in count:
			out[i] *= gain


# ---------------------------------------------------------------- building blocks

func _length(seconds: float) -> void:
	out = PackedFloat32Array()
	out.resize(int(RATE * seconds))


## A sliding tone. wave: 0 sine, 1 square, 2 saw. decay: seconds to fall to a third
## (0 keeps the level and only softens both ends).
func _tone(start: float, seconds: float, from: float, to: float, gain: float, wave: int = 0,
		decay: float = 0.0, attack: float = 0.003) -> void:
	var first := int(start * RATE)
	var count := int(seconds * RATE)
	var size := out.size()
	var phase := 0.0
	var step := from / RATE
	var slide := (to - from) / RATE / maxi(1, count)
	var rise := maxf(1.0, attack * RATE)
	var release := maxf(1.0, minf(0.012, seconds * 0.3) * RATE)
	var fading := exp(-1.0 / (decay * RATE)) if decay > 0.0 else 1.0
	var level := gain
	for i in count:
		var to_frame := first + i
		if to_frame >= size:
			if not looped:
				break
			to_frame %= size
		phase += step
		step += slide
		if phase >= 1.0:
			phase -= 1.0
		var value := 0.0
		if wave == 1:
			value = 1.0 if phase < 0.5 else -1.0
		elif wave == 2:
			value = phase * 2.0 - 1.0
		else:
			value = sin(TAU * phase)
		if i < rise:
			value *= i / rise
		if count - i < release:
			value *= (count - i) / release
		out[to_frame] += value * level
		level *= fading


## A burst of noise between two cut-off frequencies. swell: rises and falls smoothly
## instead of starting at once and dying away.
func _burst(start: float, seconds: float, low: float, high: float, gain: float,
		decay: float = 0.0, swell: bool = false) -> void:
	var first := int(start * RATE)
	var count := int(seconds * RATE)
	var smooth_high := 1.0 - exp(-TAU * high / RATE)
	var smooth_low := 1.0 - exp(-TAU * low / RATE)
	var size := out.size()
	var upper := 0.0
	var lower := 0.0
	for i in count:
		var to_frame := first + i
		if to_frame >= size:
			if not looped:
				break
			to_frame %= size
		upper += (rng.randf_range(-1.0, 1.0) - upper) * smooth_high
		lower += (upper - lower) * smooth_low
		var envelope := minf(1.0, i / 20.0) * minf(1.0, (count - i) / 60.0)
		if swell:
			envelope = pow(sin(PI * float(i) / count), 2.0)
		elif decay > 0.0:
			envelope *= exp(-float(i) / (decay * RATE))
		out[to_frame] += (upper - lower) * envelope * gain


## A steady noise bed over the whole buffer that joins itself: two low-pass filters are run
## over the same noise twice and only the second pass is kept. waves: slow swells per loop.
func _bed(low: float, high: float, gain: float, waves: int = 0, depth: float = 0.0) -> void:
	var count := out.size()
	var noise := PackedFloat32Array()
	noise.resize(count)
	for i in count:
		noise[i] = rng.randf_range(-1.0, 1.0)
	var smooth_high := 1.0 - exp(-TAU * high / RATE)
	var smooth_low := 1.0 - exp(-TAU * low / RATE)
	var first := 0.0
	var second := 0.0
	var lower := 0.0
	var shift := rng.randf() * TAU
	for turn in 2:
		for i in count:
			first += (noise[i] - first) * smooth_high
			second += (first - second) * smooth_high
			lower += (second - lower) * smooth_low
			if turn == 1:
				var level := 1.0 + depth * sin(TAU * waves * float(i) / count + shift)
				out[i] += (second - lower) * gain * level


## A human voice: a buzzing source (and some breath) through two formant resonators.
func _voice(start: float, seconds: float, from: float, to: float, vowel: Array, gain: float,
		breath: float = 0.05) -> void:
	var first := int(start * RATE)
	var count := int(seconds * RATE)
	var r1 := exp(-PI * 110.0 / RATE)
	var r2 := exp(-PI * 160.0 / RATE)
	var b1 := 2.0 * r1 * cos(TAU * float(vowel[0]) / RATE)
	var b2 := 2.0 * r2 * cos(TAU * float(vowel[1]) / RATE)
	var y1 := 0.0
	var y2 := 0.0
	var z1 := 0.0
	var z2 := 0.0
	var in1 := 1.0 - r1
	var in2 := 1.0 - r2
	var c1 := r1 * r1
	var c2 := r2 * r2
	var noisy := breath * 6.0
	var size := out.size()
	var phase := 0.0
	var step := from / RATE
	var slide := (to - from) / RATE / maxi(1, count)
	for i in count:
		var to_frame := first + i
		if to_frame >= size:
			if not looped:
				break
			to_frame %= size
		phase += step
		step += slide
		if phase >= 1.0:
			phase -= 1.0
		var source := phase * 2.0 - 1.0 + (rng.randf() * 2.0 - 1.0) * noisy
		var y := source * in1 + b1 * y1 - c1 * y2
		y2 = y1
		y1 = y
		var z := source * in2 + b2 * z1 - c2 * z2
		z2 = z1
		z1 = z
		# a quick rise and a slower fall
		var part := float(i) / count
		var envelope := gain
		if part < 0.1667:
			envelope *= part * 6.0
		elif part > 0.6667:
			envelope *= (1.0 - part) * 3.0
		out[to_frame] += (y + z * 0.6) * envelope


## A gentle low-pass over the whole buffer (warmed up first when the sound is a loop).
func _muffle(cutoff: float) -> void:
	var smooth := 1.0 - exp(-TAU * cutoff / RATE)
	var value := 0.0
	if looped:
		for i in out.size():
			value += (out[i] - value) * smooth
	for i in out.size():
		value += (out[i] - value) * smooth
		out[i] = value


# ---------------------------------------------------------------- interface and events

func _make_click() -> void:
	_length(0.045)
	_tone(0.0, 0.045, 950.0, 640.0, 0.5, 1, 0.012)
	_muffle(3500.0)


## The roulette: a wooden peg hitting the pointer.
func _make_tick() -> void:
	_length(0.04)
	_tone(0.0, 0.04, 1750.0, 1500.0, 0.6, 0, 0.007, 0.001)
	_burst(0.0, 0.008, 2000.0, 7000.0, 0.7, 0.002)


## A task is done: three rising notes.
func _make_done() -> void:
	_length(0.42)
	var notes := [523.25, 659.25, 783.99]
	for i in 3:
		var seconds := 0.22 if i == 2 else 0.1
		_tone(i * 0.09, seconds, notes[i], notes[i], 0.22, 1, 0.09)
		_tone(i * 0.09, seconds + 0.04, notes[i] * 2.0, notes[i] * 2.0, 0.18, 0, 0.08)
	_muffle(4500.0)


## Too late or a mistake: two falling buzzes.
func _make_fail() -> void:
	_length(0.46)
	_tone(0.0, 0.15, 207.0, 196.0, 0.4, 1)
	_tone(0.18, 0.27, 155.0, 117.0, 0.4, 1, 0.3)
	_tone(0.18, 0.27, 158.0, 119.0, 0.25, 2, 0.3)
	_muffle(1400.0)


## An eighties brass fanfare.
func _make_promotion() -> void:
	_length(1.5)
	var notes := [392.0, 523.25, 659.25]
	for i in 3:
		_tone(i * 0.13, 0.12, notes[i], notes[i], 0.25, 2, 0.0, 0.008)
		_tone(i * 0.13, 0.12, notes[i] * 1.005, notes[i] * 1.005, 0.15, 1, 0.0, 0.008)
	for note in [523.25, 659.25, 783.99, 1046.5]:
		_tone(0.41, 1.05, note, note, 0.13, 2, 0.7, 0.012)
		_tone(0.41, 1.05, note * 1.006, note * 1.006, 0.09, 2, 0.7, 0.012)
	for i in 4:  # a roll of the drum into the chord
		_burst(0.27 + i * 0.035, 0.03, 200.0, 3000.0, 0.2 + i * 0.06, 0.012)
	_burst(0.41, 0.5, 3000.0, 9000.0, 0.25, 0.14)
	_muffle(3800.0)


## The assistant walks in: steps that come closer.
func _make_steps() -> void:
	_length(3.4)
	for i in 8:
		var near := 0.3 + i * 0.1
		var at := 0.05 + i * 0.43
		_tone(at, 0.12, 120.0, 60.0, 0.6 * near, 0, 0.03)
		_burst(at, 0.07, 150.0, 900.0 + i * 150.0, 1.4 * near, 0.014)
		_burst(at + 0.07, 0.04, 400.0, 2000.0, 0.5 * near, 0.008)


## The axe goes up: a low drone that grows.
func _make_tension() -> void:
	_length(2.0)
	for part in [[55.0, 82.0, 0.5], [58.0, 87.0, 0.4], [110.0, 175.0, 0.15]]:
		_tone(0.0, 2.0, part[0], part[1], part[2], 0, 0.0, 1.6)
	_tone(0.4, 1.6, 220.0, 466.0, 0.08, 2, 0.0, 1.5)
	_muffle(900.0)


## The finale: a swing and one dull blow. Nothing else is heard.
func _make_axe() -> void:
	_length(1.1)
	_burst(0.0, 0.24, 500.0, 2600.0, 0.7, 0.0, true)
	_tone(0.2, 0.9, 105.0, 34.0, 0.9, 0, 0.24)
	_burst(0.2, 0.5, 40.0, 500.0, 2.0, 0.07)
	_burst(0.2, 0.05, 800.0, 5000.0, 0.6, 0.012)


# ---------------------------------------------------------------- signals of the day
# Short and soft: they come many times a day and must not grate.

## An assignment's deadline is running short: two soft wooden knocks, the second lower.
func _make_hurry() -> void:
	_length(0.4)
	for knock in [[0.0, 784.0], [0.17, 659.25]]:
		_tone(knock[0], 0.2, knock[1], knock[1] * 0.98, 0.35, 0, 0.045, 0.002)
		_tone(knock[0], 0.2, knock[1] * 2.0, knock[1] * 1.96, 0.08, 0, 0.025, 0.002)
		_burst(knock[0], 0.02, 1200.0, 4000.0, 0.15, 0.005)
	_muffle(3200.0)


## A thief is at the hero's work: a low "uh-oh" over a rustle of papers.
func _make_thief() -> void:
	_length(0.6)
	_tone(0.0, 0.2, 494.0, 494.0, 0.3, 0, 0.14, 0.01)
	_tone(0.0, 0.2, 494.0, 494.0, 0.08, 1, 0.1, 0.01)
	_tone(0.2, 0.36, 392.0, 370.0, 0.3, 0, 0.22, 0.01)
	_tone(0.2, 0.36, 392.0, 370.0, 0.08, 1, 0.16, 0.01)
	_burst(0.05, 0.4, 1500.0, 5000.0, 0.1, 0.0, true)
	_muffle(2400.0)


## The canteen opens: a bell over the counter, ding-dong.
func _make_lunch() -> void:
	_length(1.4)
	for hit in [[0.0, 783.99, 1.0], [0.4, 659.25, 0.85]]:
		for part in [[1.0, 0.3, 0.45], [2.0, 0.1, 0.3], [2.76, 0.05, 0.16], [5.4, 0.02, 0.08]]:
			var pitch: float = hit[1] * part[0]
			_tone(hit[0], 0.95, pitch, pitch, part[1] * hit[2], 0, part[2], 0.003)
	_muffle(5000.0)


## A purchase: coins on the counter and a soft ding of the till.
func _make_buy() -> void:
	_length(0.55)
	for coin in [[0.0, 2637.0, 1.0], [0.06, 3136.0, 0.7]]:
		_tone(coin[0], 0.25, coin[1], coin[1], 0.14 * coin[2], 0, 0.05, 0.001)
		_tone(coin[0], 0.25, coin[1] * 1.51, coin[1] * 1.51, 0.06 * coin[2], 0, 0.035, 0.001)
	_tone(0.13, 0.4, 1568.0, 1568.0, 0.3, 0, 0.14, 0.004)
	_tone(0.13, 0.4, 3136.0, 3136.0, 0.07, 0, 0.09, 0.004)
	_muffle(6000.0)


## The working day is over: the office chime, three notes going down.
func _make_day_end() -> void:
	_length(1.7)
	var notes := [783.99, 659.25, 523.25]
	for i in 3:
		var at := i * 0.3
		_tone(at, 1.7 - at, notes[i], notes[i], 0.3, 0, 0.32 + i * 0.1, 0.01)
		_tone(at, 1.0 - at * 0.3, notes[i] * 2.0, notes[i] * 2.0, 0.06, 0, 0.15, 0.01)
	_muffle(4000.0)


## A rush assignment has come in: three quick soft plucks going up, ti-ti-ding.
func _make_rush() -> void:
	_length(0.6)
	var notes := [880.0, 1108.73, 1318.51]
	for i in 3:
		var at := i * 0.075
		var ring := 0.06 if i < 2 else 0.2
		_tone(at, 0.6 - at, notes[i], notes[i], 0.28, 0, ring, 0.002)
		_tone(at, 0.3, notes[i] * 2.0, notes[i] * 2.0, 0.05, 0, ring * 0.6, 0.002)
	_muffle(4200.0)


## The Shark mask goes on (Shift): a heavy bass drop with a rising synth chord and a rush of
## air over it, all under half a second.
func _make_shark() -> void:
	_length(0.6)
	_tone(0.0, 0.5, 120.0, 46.0, 0.55, 0, 0.18, 0.002)       # the drop
	_tone(0.0, 0.08, 1400.0, 300.0, 0.18, 1, 0.02, 0.001)    # the click of the hit
	for note in [220.0, 277.18, 329.63]:                      # A minor, sawtooth, sliding up
		_tone(0.03, 0.45, note * 0.94, note, 0.08, 2, 0.22, 0.01)
	_burst(0.0, 0.42, 900.0, 4800.0, 0.32, 0.0, true)
	_muffle(4200.0)


## The mask comes off: the same chord falling and a soft breath out.
func _make_shark_off() -> void:
	_length(0.5)
	for note in [329.63, 277.18, 220.0]:
		_tone(0.0, 0.42, note, note * 0.7, 0.07, 2, 0.16, 0.01)
	_tone(0.0, 0.35, 90.0, 55.0, 0.25, 0, 0.14, 0.01)
	_burst(0.0, 0.4, 400.0, 2200.0, 0.18, 0.0, true)
	_muffle(2600.0)


## Shift while hungry: a dull, muffled thud, nothing rises.
func _make_shark_denied() -> void:
	_length(0.26)
	_tone(0.0, 0.22, 85.0, 60.0, 0.6, 0, 0.05, 0.002)
	_burst(0.0, 0.12, 80.0, 600.0, 0.4, 0.04)
	_muffle(700.0)


## A rumbling stomach: a low, wobbling growl in two parts.
func _make_stomach() -> void:
	_length(0.9)
	for part in [[0.0, 0.38, 70.0, 95.0], [0.42, 0.45, 90.0, 62.0]]:
		_voice(part[0], part[1], part[2], part[3], [300.0, 700.0], 0.5, 0.25)
	_bed(40.0, 220.0, 0.08, 3, 0.6)
	_muffle(900.0)


## Fed again: the mask may come back - two quick bright notes up.
func _make_shark_ready() -> void:
	_length(0.36)
	_tone(0.0, 0.16, 659.25, 659.25, 0.2, 1, 0.05, 0.002)
	_tone(0.09, 0.26, 987.77, 987.77, 0.22, 1, 0.08, 0.002)
	_muffle(3200.0)


## One hard step of the Shark: a short heel click.
func _make_shark_step() -> void:
	_length(0.08)
	_burst(0.0, 0.07, 900.0, 6000.0, 0.7, 0.012)
	_tone(0.0, 0.04, 220.0, 120.0, 0.35, 0, 0.012, 0.001)


## The Shark's pulse: a four-on-the-floor bass at 120 beats a minute with an off-beat hat.
## 2 s loop (four beats).
func _make_shark_pulse() -> void:
	_length(2.0)
	for beat in 4:
		var at := beat * 0.5
		_tone(at, 0.3, 95.0, 48.0, 0.6, 0, 0.09, 0.002)
		_tone(at + 0.25, 0.2, 55.0, 55.0, 0.25, 2, 0.08, 0.004)   # the off-beat bass
		_burst(at + 0.25, 0.04, 6000.0, 12000.0, 0.12, 0.01)
	_muffle(5200.0)


## Wind of the stride: airy noise rising and falling twice a loop. 4 s loop.
func _make_shark_wind() -> void:
	_length(4.0)
	_bed(500.0, 3200.0, 0.6, 2, 0.6)
	_bed(1500.0, 7000.0, 0.12, 3, 0.7)


## A new morning: a slow, soft arpeggio going up.
func _make_morning() -> void:
	_length(1.6)
	var notes := [587.33, 739.99, 880.0, 1174.66]
	for i in 4:
		var at := i * 0.13
		_tone(at, 1.6 - at, notes[i], notes[i], 0.22, 0, 0.35, 0.02)
		_tone(at, 0.6, notes[i] * 2.0, notes[i] * 2.0, 0.04, 0, 0.12, 0.02)
	_muffle(3800.0)

# ---------------------------------------------------------------- the scene in the alley

## Two people on wet asphalt: slow heels, a splash of the sole after each.
func _make_alley_steps() -> void:
	_length(3.0)
	for i in 6:
		var at := 0.06 + i * 0.47 + (0.09 if i % 2 else 0.0)
		var near := 0.5 + i * 0.09
		_tone(at, 0.09, 150.0, 70.0, 0.5 * near, 0, 0.022)
		_burst(at, 0.05, 700.0, 3200.0, 0.8 * near, 0.01)
		_burst(at + 0.03, 0.16, 2200.0, 7000.0, 0.22 * near, 0.04)


## Slow breathing close by: in, out, in, out.
func _make_breath() -> void:
	_length(2.6)
	for i in 2:
		var at := 0.05 + i * 1.3
		_burst(at, 0.5, 500.0, 2100.0, 0.7, 0.0, true)
		_burst(at + 0.62, 0.6, 250.0, 1100.0, 1.0, 0.0, true)


## The swing: air rushing past, rising.
func _make_swing() -> void:
	_length(0.34)
	_burst(0.0, 0.3, 700.0, 2600.0, 0.8, 0.0, true)
	_burst(0.1, 0.22, 2000.0, 7000.0, 0.7, 0.0, true)
	_tone(0.02, 0.28, 280.0, 900.0, 0.12, 0, 0.0, 0.18)


## One heavy blow and its short tail; the scene is silent after it.
func _make_hit() -> void:
	_length(0.8)
	_tone(0.0, 0.7, 120.0, 30.0, 1.0, 0, 0.17)
	_burst(0.0, 0.4, 40.0, 420.0, 2.2, 0.06)
	_burst(0.0, 0.04, 900.0, 5200.0, 0.8, 0.01)
	_burst(0.05, 0.3, 300.0, 1500.0, 0.5, 0.07)


# ---------------------------------------------------------------- office

## A heavy rubber stamp slammed onto paper on a wooden desk: the knock of the wood, the dull
## thump of the desk and the smack of the rubber.
func _make_stamp() -> void:
	_length(0.5)
	_tone(0.0, 0.45, 150.0, 45.0, 1.0, 0, 0.11)
	_burst(0.0, 0.03, 600.0, 4200.0, 1.2, 0.008)
	_burst(0.0, 0.25, 60.0, 380.0, 1.6, 0.05)
	_tone(0.004, 0.08, 520.0, 300.0, 0.35, 0, 0.025)
	_burst(0.012, 0.06, 1500.0, 6000.0, 0.35, 0.02)


## One key of a mechanical keyboard: the press, the thud and the release.
func _make_type() -> void:
	_length(0.07)
	_burst(0.0, 0.02, 1500.0, 6500.0, 1.0, 0.004)
	_tone(0.0, 0.035, 210.0, 150.0, 0.25, 0, 0.01, 0.001)
	_burst(0.038, 0.015, 2500.0, 8000.0, 0.35, 0.003)


## Sheets sliding over each other: a rustle made of many small crackles.
func _make_paper() -> void:
	_length(0.34)
	_burst(0.0, 0.34, 1200.0, 5500.0, 0.35, 0.0, true)
	var at := 0.01
	while at < 0.29:
		var loud := sin(PI * at / 0.31)
		_burst(at, rng.randf_range(0.008, 0.03), 1800.0, 8000.0, rng.randf_range(0.2, 0.9) * loud, 0.008)
		at += rng.randf_range(0.008, 0.025)


## An old desk telephone: two rings of a bell struck by a clapper.
func _make_phone() -> void:
	_length(1.35)
	for ring in [0.0, 0.62]:
		for strike in 10:
			var at: float = ring + strike * 0.045
			var last := strike == 9
			var seconds := 0.22 if last else 0.09
			for part in [[1046.0, 0.3], [1397.0, 0.22], [2217.0, 0.12], [3135.0, 0.05]]:
				_tone(at, seconds, part[0], part[0], part[1], 0, 0.07 if last else 0.035, 0.002)


## The room tone of the office: mostly the soft air of the ventilation, with the lamps
## humming far under it. 6 s loop, nothing in it stands out when heard for an hour.
func _make_hum() -> void:
	_length(6.0)
	# whole numbers of cycles per loop, so the tones join themselves
	for part in [[100.0, 0.025], [200.0, 0.008]]:
		for i in out.size():
			out[i] += sin(TAU * part[0] * i / RATE) * part[1]
	_bed(40.0, 320.0, 0.8, 2, 0.1)
	_bed(250.0, 1000.0, 0.1, 3, 0.25)
	_muffle(900.0)


# ---------------------------------------------------------------- Friday night

## Many people talking at once behind the music, nobody is understandable: soft, far away
## and without a single voice standing out. 6 s loop.
func _make_crowd() -> void:
	_length(6.0)
	for person in 8:
		var pitch := rng.randf_range(110.0, 240.0)
		var loud := rng.randf_range(0.4, 0.8)
		var at := rng.randf_range(0.0, 0.6)
		var end := at + 5.8
		while at < end:
			var seconds := rng.randf_range(0.1, 0.26)
			var from := pitch * rng.randf_range(0.9, 1.2)
			_voice(at, seconds, from, from * rng.randf_range(0.85, 1.1), VOWELS[rng.randi() % VOWELS.size()], loud, 0.08)
			at += seconds * rng.randf_range(0.85, 1.1)
			if rng.randf() < 0.2:  # a breath between phrases
				at += rng.randf_range(0.2, 0.8)
	_muffle(1600.0)
	_bed(150.0, 700.0, 0.1, 3, 0.3)


## Traffic far away: rumble and the hiss of tyres rising and falling. 6 s loop.
func _make_city() -> void:
	_length(6.0)
	_bed(30.0, 160.0, 1.0, 1, 0.25)
	_bed(300.0, 1100.0, 0.22, 2, 0.5)
	_bed(2000.0, 5000.0, 0.03, 5, 0.6)


## Disco through the door of the bar: four bars of an eighties beat, 120 beats a minute,
## heard muffled from the pavement. The fourth bar turns round, so the 8 s loop does not
## nag like two bars over and over.
func _make_music() -> void:
	_length(8.0)
	for beat in 16:
		var at := beat * 0.5
		_tone(at, 0.2, 95.0, 48.0, 0.7, 0, 0.07, 0.004)
		if beat % 2 == 1:  # a soft snare
			_burst(at, 0.14, 400.0, 3000.0, 0.4, 0.06)
		_burst(at + 0.25, 0.04, 3000.0, 7000.0, 0.12, 0.012)
	var bass := [55.0, 55.0, 110.0, 55.0, 43.65, 43.65, 87.3, 43.65, 49.0, 49.0, 98.0, 49.0, 41.2, 41.2, 82.4, 49.0]
	for bar in 4:
		for i in 4:
			var note: float = bass[(bar * 4 + i) % bass.size()]
			_tone(bar * 2.0 + i * 0.5, 0.45, note, note, 0.26, 1, 0.25)
			_tone(bar * 2.0 + i * 0.5 + 0.25, 0.2, note * 2.0, note * 2.0, 0.14, 2, 0.1)
	var chords := [[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [196.0, 246.94, 293.66], [164.81, 207.65, 246.94]]
	for bar in 4:
		for note in chords[bar]:
			for at in [0.5, 1.25]:
				_tone(bar * 2.0 + at, 0.3, note * 2.0, note * 2.0, 0.06, 2, 0.12, 0.01)
				_tone(bar * 2.0 + at, 0.3, note * 2.012, note * 2.012, 0.04, 2, 0.12, 0.01)
	_muffle(1100.0)
	_muffle(1800.0)


## A couple of people chuckling: short, soft and a little apart from each other.
func _make_laugh() -> void:
	_length(0.95)
	for person in [[0.0, 260.0, 1.0, 5], [0.13, 180.0, 0.7, 4]]:
		var at: float = person[0]
		var pitch: float = person[1]
		for i in int(person[3]):
			var loud: float = person[2] * (1.0 - i * 0.14)
			_burst(at, 0.035, 500.0, 2200.0, 0.04 * loud, 0.012)  # "h"
			_voice(at + 0.02, 0.09, pitch * 1.08, pitch * 0.92, VOWELS[0], loud, 0.14)
			at += 0.14 + i * 0.01 + rng.randf_range(-0.01, 0.01)
			pitch *= 0.96
	_muffle(2000.0)


## A table of friends cheering at the bar: a short, soft "hey!" of a few voices.
func _make_cheer() -> void:
	_length(0.9)
	for person in 6:
		var at := rng.randf_range(0.0, 0.15)
		var pitch := rng.randf_range(170.0, 290.0)
		var vowel: Array = VOWELS[3 + person % 3]
		_voice(at, 0.16, pitch, pitch * 1.3, vowel, 0.7, 0.1)
		_voice(at + 0.15, rng.randf_range(0.3, 0.5), pitch * 1.3, pitch * 1.05, VOWELS[0], 0.8, 0.1)
	_muffle(1900.0)


## Glasses clinking.
func _make_glass() -> void:
	_length(0.6)
	for hit in [[0.0, 1.0], [0.09, 0.7]]:
		for part in [[2350.0, 0.45, 0.13], [3720.0, 0.3, 0.08], [5230.0, 0.15, 0.04]]:
			var pitch: float = part[0] * (1.0 if hit[0] == 0.0 else 1.07)
			_tone(hit[0], 0.5, pitch, pitch, part[1] * hit[1], 0, part[2], 0.001)


## A car driving past.
func _make_car() -> void:
	_length(2.2)
	_burst(0.0, 2.2, 150.0, 1300.0, 1.0, 0.0, true)
	_tone(0.15, 1.0, 92.0, 86.0, 0.12, 2, 0.0, 0.8)
	_tone(1.12, 0.95, 86.0, 64.0, 0.12, 2, 0.6, 0.03)
	_muffle(1800.0)


## Somebody honks twice.
func _make_horn() -> void:
	_length(0.62)
	for beep in [[0.0, 0.13], [0.19, 0.4]]:
		_tone(beep[0], beep[1], 392.0, 392.0, 0.35, 1, 0.0, 0.01)
		_tone(beep[0], beep[1], 494.0, 494.0, 0.3, 1, 0.0, 0.01)
	_muffle(1700.0)
