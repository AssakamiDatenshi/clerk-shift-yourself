"""Makes the placeholder music of the working day: a quiet, slow electric piano loop,
assets/audio/music/work_theme.wav (16 bit mono, 22050 Hz). It plays under the office hum,
so it has no drums and no sharp attacks: soft chords, a round bass and a few bell notes.
Replace that file with your own track (.ogg, .wav or .mp3 of the same name) at any time.

    python tools/make_work_music.py

Every note is laid into a ring: what rings past the end continues at the start, so the loop
has no seam. Only the standard library is used; the same file comes out every time.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
BPM = 72.0
BEAT = 60.0 / BPM
BARS = 8
LENGTH = int(round(BARS * 4 * BEAT * RATE))

# two bars each: Fmaj7, Em7, Dm9, Cmaj7 - (bass note, notes of the chord)
CHORDS = [
    (41, [57, 60, 64, 65]),
    (40, [55, 59, 62, 64]),
    (38, [57, 60, 64, 65]),
    (36, [55, 59, 62, 64]),
]
# where in a bar of four beats the chord is struck: (beat, loudness)
COMP = [(0.0, 1.0), (1.5, 0.55), (2.5, 0.7)]
# a few bell notes over the second half: (beat, note)
BELLS = [(16.0, 76), (17.5, 74), (19.0, 72), (24.0, 74), (25.5, 72), (27.0, 67), (29.0, 69)]

mix = [0.0] * LENGTH
chance = random.Random(1987)


def hz(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def add(start, samples):
    first = int(round(start * RATE))
    for i, value in enumerate(samples):
        mix[(first + i) % LENGTH] += value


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


def piano(start, note, seconds, volume):
    """A soft electric piano: a sine with a fading second partial and a slow tremolo."""
    count = int((seconds + 0.6) * RATE)
    step = hz(note) / RATE
    tone = []
    for i in range(count):
        t = i / RATE
        bright = math.exp(-t * 6.0)
        value = math.sin(2.0 * math.pi * step * i) + 0.25 * bright * math.sin(4.0 * math.pi * step * i)
        value *= 1.0 + 0.08 * math.sin(2.0 * math.pi * 4.5 * t)
        tone.append(value * volume * math.exp(-t * 1.1) * envelope(i, count, 0.012, 0.4))
    add(start, tone)


def bass(start, seconds, note):
    count = int(seconds * RATE)
    step = hz(note) / RATE
    tone = [math.sin(2.0 * math.pi * step * i) * envelope(i, count, 0.03, 0.25) * math.exp(-i / RATE * 0.5)
            for i in range(count)]
    add(start, [value * 0.13 for value in tone])


def bell(start, note):
    count = int(1.6 * RATE)
    step = hz(note) / RATE
    tone = []
    for i in range(count):
        t = i / RATE
        value = math.sin(2.0 * math.pi * step * i) + 0.2 * math.sin(2.0 * math.pi * step * 3.01 * i) * math.exp(-t * 4.0)
        tone.append(value * 0.045 * math.exp(-t * 2.2) * envelope(i, count, 0.006, 0.3))
    add(start, tone)


def brush(start, volume):
    """A brush on a snare far away: a short puff of dark noise, no click."""
    count = int(0.22 * RATE)
    raw = [chance.uniform(-1.0, 1.0) for _ in range(count)]
    band = lowpass(raw, 3200.0)
    slow = lowpass(band, 700.0)
    add(start, [(band[i] - slow[i]) * volume * math.sin(math.pi * i / count) ** 2 for i in range(count)])


for number, (root, notes) in enumerate(CHORDS):
    first = number * 8 * BEAT
    for bar in range(2):
        at = first + bar * 4 * BEAT
        bass(at, 2.9 * BEAT, root)
        bass(at + 3 * BEAT, 0.9 * BEAT, root + 7)
        for beat, loud in COMP:
            for note in notes:
                piano(at + beat * BEAT, note, BEAT * 0.9, 0.024 * loud)
for beat in range(BARS * 4):
    brush(beat * BEAT + BEAT / 2.0, 0.05 if beat % 2 else 0.03)
for beat, note in BELLS:
    bell(beat * BEAT, note)

# a soft room: the whole mix once more, a little later and darker
room = lowpass(mix, 1800.0)
for i, value in enumerate(room):
    mix[(i + int(0.11 * RATE)) % LENGTH] += value * 0.25

peak = max(abs(value) for value in mix)
scale = 0.6 / peak
frames = [int(round(value * scale * 32767)) for value in mix]
frames.append(frames[0])   # one frame past the loop point, for the engine to read

target = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "music")
os.makedirs(target, exist_ok=True)
path = os.path.join(target, "work_theme.wav")
with wave.open(path, "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(struct.pack("<%dh" % len(frames), *frames))
print("%s: %.1f s, peak %.2f" % (os.path.normpath(path), LENGTH / RATE, max(map(abs, frames)) / 32767))
