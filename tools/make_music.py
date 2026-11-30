"""Makes the placeholder music of the main menu: a synthwave theme in the manner of the
eighties built round one short hook that is heard at once and comes back, so it stays in the
head. assets/audio/music/menu_theme.wav (16 bit mono, 32000 Hz). Replace that file with your own
track (.ogg, .wav or .mp3 of the same name) at any time.

    python tools/make_music.py

The loop, 16 bars in A minor at 100 beats a minute (about 38 s):
  bars 1-4    the hook over Am F C G, drums without the snare yet
  bars 5-8    the hook again with the full drums, its last bar answers upwards
  bars 9-12   the middle: Dm F G E, a rising line that pulls back to the hook, a snare fill
  bars 13-16  the hook an octave higher over both octaves, back to the start

Every note is laid into a ring: what rings past the end continues at the start, so the loop
has no seam. Only the standard library is used; the same file comes out every time.
"""

import math
import os
import random
import struct
import wave

RATE = 32000
BPM = 100.0
BEAT = 60.0 / BPM
BAR = 4 * BEAT
BARS = 16
LENGTH = int(round(BARS * BAR * RATE))

# one chord a bar: (bass note, notes of the pad and the arpeggio)
AM, F, C, G = (45, [57, 60, 64, 69]), (41, [57, 60, 65, 69]), (48, [55, 60, 64, 67]), (43, [55, 59, 62, 67])
DM, E = (50, [57, 62, 65, 69]), (40, [56, 59, 64, 68])
CHORDS = [AM, F, C, G] * 2 + [DM, F, G, E] + [AM, F, C, G]

# the hook: four bars, (beat in the bar, beats, note); the rhythm of its first three bars is
# the same - short, short, long, short, long - and that is what is remembered
HOOK = [
    [(0, 0.5, 69), (0.5, 0.5, 72), (1, 1.5, 76), (2.5, 0.5, 74), (3, 1, 72)],
    [(0, 0.5, 69), (0.5, 0.5, 72), (1, 1.5, 77), (2.5, 0.5, 76), (3, 1, 72)],
    [(0, 0.5, 67), (0.5, 0.5, 72), (1, 1.5, 79), (2.5, 0.5, 76), (3, 1, 74)],
    [(0, 0.5, 71), (0.5, 0.5, 74), (1, 2.5, 74)],
]
ANSWER = [(0, 0.5, 71), (0.5, 0.5, 74), (1, 1, 74), (2, 0.5, 76), (2.5, 0.5, 79), (3, 1, 81)]
MIDDLE = [
    [(0, 1, 77), (1, 0.5, 76), (1.5, 0.5, 74), (2, 2, 69)],
    [(0, 1, 77), (1, 0.5, 79), (1.5, 0.5, 81), (2, 2, 72)],
    [(0, 1, 79), (1, 0.5, 77), (1.5, 0.5, 76), (2, 2, 74)],
    [(0, 1, 76), (1, 1, 68), (2, 1, 71), (3, 1, 74)],
]

mix = [0.0] * LENGTH
echo = [0.0] * LENGTH            # what also goes into the echo
chance = random.Random(1984)


def hz(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def add(buffer, start, samples):
    first = int(round(start * RATE))
    for i, value in enumerate(samples):
        buffer[(first + i) % LENGTH] += value


def lowpass(samples, cutoff):
    alpha = 1.0 - math.exp(-2.0 * math.pi * cutoff / RATE)
    state = 0.0
    out = []
    for value in samples:
        state += alpha * (value - state)
        out.append(state)
    return out


def envelope(i, count, attack, release):
    t = i / RATE
    rest = (count - i) / RATE
    level = min(1.0, t / attack) if attack > 0 else 1.0
    if rest < release:
        level *= max(0.0, rest / release)
    return level


def saw(phase):
    return 2.0 * (phase % 1.0) - 1.0


def triangle(phase):
    return 4.0 * abs((phase % 1.0) - 0.5) - 1.0


def pad(start, seconds, notes):
    count = int((seconds + 0.6) * RATE)
    voices = [0.0] * count
    for note in notes:
        for detune, shift in ((0.995, 0.0), (1.005, 0.37)):
            step = hz(note) * detune / RATE
            for i in range(count):
                voices[i] += saw(shift + step * i)
    soft = lowpass(lowpass(voices, 700.0), 1200.0)
    add(mix, start, [value * 0.020 * envelope(i, count, 0.25, 0.6) for i, value in enumerate(soft)])


def bass(start, seconds, note):
    """A plucked saw an octave down, opening and closing like a filter."""
    count = int(seconds * RATE)
    step = hz(note - 12) / RATE
    raw = [saw(step * i) + 0.5 * math.sin(2.0 * math.pi * step * i) for i in range(count)]
    alpha_open = 1.0 - math.exp(-2.0 * math.pi * 1400.0 / RATE)
    state, out = 0.0, []
    for i, value in enumerate(raw):
        alpha = alpha_open * (0.25 + 0.75 * math.exp(-i / RATE * 18.0))
        state += alpha * (value - state)
        out.append(state * 0.13 * envelope(i, count, 0.003, 0.03))
    add(mix, start, out)


def pluck(start, note, volume):
    count = int(0.3 * RATE)
    step = hz(note + 12) / RATE
    tone = [(triangle(step * i) + 0.3 * saw(step * i)) * math.exp(-i / RATE * 14.0) * envelope(i, count, 0.002, 0.04)
            for i in range(count)]
    add(mix, start, [value * volume for value in tone])
    add(echo, start, [value * volume * 0.6 for value in tone])


def lead(start, seconds, note, volume=0.085):
    """Two detuned saws through a soft filter, the vibrato coming in on long notes."""
    count = int((seconds + 0.12) * RATE)
    phases = [0.0, 0.31]
    tone = []
    for i in range(count):
        t = i / RATE
        wobble = 1.0 + 0.006 * math.sin(2.0 * math.pi * 5.5 * t) * min(1.0, max(0.0, t - 0.25) / 0.4)
        value = 0.0
        for k, detune in enumerate((0.997, 1.003)):
            phases[k] += hz(note) * detune * wobble / RATE
            value += saw(phases[k])
        value += 0.6 * math.sin(2.0 * math.pi * phases[0])
        tone.append(value * envelope(i, count, 0.012, 0.1))
    tone = lowpass(lowpass(tone, 3200.0), 4200.0)
    add(mix, start, [value * volume for value in tone])
    add(echo, start, [value * volume for value in tone])


def kick(start):
    count = int(0.3 * RATE)
    phase = 0.0
    tone = []
    for i in range(count):
        t = i / RATE
        phase += (48.0 + 110.0 * math.exp(-t * 30.0)) / RATE
        tone.append(math.sin(2.0 * math.pi * phase) * 0.19 * math.exp(-t * 11.0) * envelope(i, count, 0.001, 0.04))
    add(mix, start, tone)


def noise(start, seconds, volume, decay, low, high):
    count = int(seconds * RATE)
    raw = [chance.uniform(-1.0, 1.0) for _ in range(count)]
    band = lowpass(raw, high)
    slow = lowpass(band, low)
    add(mix, start, [(band[i] - slow[i]) * volume * math.exp(-i / RATE * decay) * envelope(i, count, 0.001, 0.03)
                     for i in range(count)])


def snare(start, volume=1.0):
    """A body that drops in pitch and a burst of noise with a long, cut-off room behind it."""
    count = int(0.18 * RATE)
    phase, body = 0.0, []
    for i in range(count):
        t = i / RATE
        phase += (190.0 + 60.0 * math.exp(-t * 40.0)) / RATE
        body.append(math.sin(2.0 * math.pi * phase) * 0.12 * volume * math.exp(-t * 26.0))
    add(mix, start, body)
    noise(start, 0.16, 0.32 * volume, 22.0, 1200.0, 7000.0)
    noise(start, 0.42, 0.09 * volume, 4.0, 900.0, 4500.0)    # the gated room of the eighties


def melody(bar, notes, shift=0, volume=0.085):
    for beat, beats, note in notes:
        lead(bar * BAR + beat * BEAT, beats * BEAT * 0.95, note + shift, volume)


# harmony: a pad, an eighth-note bass that jumps to the octave, a sixteenth arpeggio
ARP = [0, 1, 2, 3, 2, 1, 2, 3]
for number, (root, notes) in enumerate(CHORDS):
    first = number * BAR
    pad(first, BAR, notes)
    for eighth in range(8):
        bass(first + eighth * BEAT / 2.0, BEAT / 2.0 * 0.9, root + (12 if eighth % 2 == 1 else 0))
    for sixteenth in range(16):
        accent = 0.065 if sixteenth % 4 == 0 else 0.042
        pluck(first + sixteenth * BEAT / 4.0, notes[ARP[sixteenth % len(ARP)]], accent)

# drums: a kick on every beat, open hats between, the snare from bar 5 on, a fill before the end
# of the middle
for beat in range(BARS * 4):
    at = beat * BEAT
    bar = beat // 4
    kick(at)
    noise(at + BEAT / 2.0, 0.12, 0.08, 26.0, 5200.0, 12000.0)
    noise(at, 0.04, 0.035, 80.0, 6000.0, 12000.0)
    if bar >= 4 and beat % 2 == 1:
        snare(at)
for k in range(4):
    snare(11 * BAR + 3 * BEAT + k * BEAT / 4.0, 0.45 + k * 0.18)

# the tune
for k in range(4):
    melody(k, HOOK[k])
for k in range(3):
    melody(4 + k, HOOK[k])
melody(7, ANSWER)
for k in range(4):
    melody(8 + k, MIDDLE[k])
for k in range(4):
    melody(12 + k, HOOK[k], 12, 0.065)
    melody(12 + k, HOOK[k], 0, 0.05)

# the echo: three sixteenths later, again and again, each time darker and softer
tail = list(echo)
for k in range(4):
    tail = [value * 0.38 for value in lowpass(tail, 2400.0)]
    add(mix, 3 * BEAT / 4.0 * (k + 1), tail)

peak = max(abs(value) for value in mix)
scale = 0.8 / peak
frames = [int(round(math.tanh(value * scale * 1.2) / math.tanh(1.2 * 0.8) * 0.8 * 32767)) for value in mix]
frames.append(frames[0])   # one frame past the loop point, for the engine to read

target = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "music")
os.makedirs(target, exist_ok=True)
path = os.path.join(target, "menu_theme.wav")
with wave.open(path, "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(struct.pack("<%dh" % len(frames), *frames))
print("%s: %.1f s, peak %.2f" % (os.path.normpath(path), LENGTH / RATE, max(map(abs, frames)) / 32767))
