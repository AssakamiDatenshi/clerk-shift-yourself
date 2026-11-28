"""Makes the placeholder music of the main menu: a calm synthwave loop in the manner of the
eighties, assets/audio/music/menu_theme.wav (16 bit mono, 22050 Hz). Replace that file with
your own track (.ogg, .wav or .mp3 of the same name) at any time.

    python tools/make_music.py

Every note is laid into a ring: what rings past the end continues at the start, so the loop
has no seam. Only the standard library is used; the same file comes out every time.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
BPM = 84.0
BEAT = 60.0 / BPM
BARS = 8
LENGTH = int(round(BARS * 4 * BEAT * RATE))

# two bars each: Am9, Fmaj7, Cmaj7, G6 - (bass note, notes of the pad)
CHORDS = [
    (45, [57, 60, 64, 71]),
    (41, [57, 60, 64, 65]),
    (48, [55, 59, 64, 67]),
    (43, [55, 59, 62, 64]),
]
ARP = [0, 2, 1, 3, 2, 1, 3, 2]    # which note of the chord each eighth takes
# a slow tune over the second half: (beat, beats, note)
TUNE = [(16, 3, 76), (19, 1, 74), (20, 4, 72), (24, 2, 74), (26, 2, 71), (28, 3.5, 67)]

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
    count = int((seconds + 0.9) * RATE)
    voices = [0.0] * count
    for note in notes:
        for detune, shift in ((0.996, 0.0), (1.004, 0.37)):
            step = hz(note) * detune / RATE
            for i in range(count):
                voices[i] += saw(shift + step * i)
    soft = lowpass(lowpass(voices, 900.0), 1400.0)
    add(mix, start, [value * 0.030 * envelope(i, count, 0.7, 1.0) for i, value in enumerate(soft)])


def bass(start, seconds, note):
    count = int(seconds * RATE)
    step = hz(note - 12) / RATE
    raw = [math.sin(2.0 * math.pi * step * i) + 0.35 * (1.0 if (step * 2 * i) % 1.0 < 0.5 else -1.0)
           for i in range(count)]
    soft = lowpass(raw, 420.0)
    add(mix, start, [value * 0.15 * envelope(i, count, 0.01, 0.12) * math.exp(-i / RATE * 1.6)
                     for i, value in enumerate(soft)])


def pluck(start, note):
    count = int(0.55 * RATE)
    step = hz(note + 12) / RATE
    tone = [triangle(step * i) * math.exp(-i / RATE * 7.5) * envelope(i, count, 0.004, 0.05)
            for i in range(count)]
    add(mix, start, [value * 0.075 for value in tone])
    add(echo, start, [value * 0.075 for value in tone])


def lead(start, seconds, note):
    count = int((seconds + 0.25) * RATE)
    phase = 0.0
    tone = []
    for i in range(count):
        t = i / RATE
        wobble = 1.0 + 0.004 * math.sin(2.0 * math.pi * 5.0 * t) * min(1.0, t / 0.6)
        phase += hz(note) * wobble / RATE
        value = math.sin(2.0 * math.pi * phase) + 0.28 * triangle(phase * 2.0)
        tone.append(value * 0.055 * envelope(i, count, 0.09, 0.35))
    add(mix, start, tone)
    add(echo, start, tone)


def kick(start):
    count = int(0.28 * RATE)
    phase = 0.0
    tone = []
    for i in range(count):
        t = i / RATE
        phase += (44.0 + 70.0 * math.exp(-t * 28.0)) / RATE
        tone.append(math.sin(2.0 * math.pi * phase) * 0.20 * math.exp(-t * 13.0) * envelope(i, count, 0.002, 0.05))
    add(mix, start, tone)


def noise(start, seconds, volume, decay, low, high):
    count = int(seconds * RATE)
    raw = [chance.uniform(-1.0, 1.0) for _ in range(count)]
    band = lowpass(raw, high)
    slow = lowpass(band, low)
    add(mix, start, [(band[i] - slow[i]) * volume * math.exp(-i / RATE * decay) * envelope(i, count, 0.002, 0.03)
                     for i in range(count)])


for number, (root, notes) in enumerate(CHORDS):
    first = number * 8 * BEAT
    pad(first, 8 * BEAT, notes)
    for beat in range(8):
        bass(first + beat * BEAT, BEAT * 0.92, root if beat % 4 != 3 else root + 7)
    for eighth in range(16):
        pluck(first + eighth * BEAT / 2.0, notes[ARP[eighth % len(ARP)]])
for beat in range(BARS * 4):
    at = beat * BEAT
    if beat % 2 == 0:
        kick(at)
    else:
        noise(at, 0.30, 0.10, 14.0, 900.0, 5200.0)
    noise(at + BEAT / 2.0, 0.08, 0.075, 55.0, 4800.0, 9800.0)
for beat, beats, note in TUNE:
    lead(beat * BEAT, beats * BEAT, note)

# the echo: three eighths later, again and again, each time darker and softer
tail = list(echo)
for _ in range(4):
    tail = [value * 0.42 for value in lowpass(tail, 2600.0)]
    add(mix, 3 * BEAT / 4.0 * (_ + 1), tail)

peak = max(abs(value) for value in mix)
scale = 0.72 / peak
frames = [int(round(math.tanh(value * scale * 1.1) / math.tanh(1.1 * 0.72) * 0.72 * 32767)) for value in mix]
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
