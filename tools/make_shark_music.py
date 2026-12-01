"""Makes the placeholder music of the Shark: a short, driving synth loop that rises over the
slowed office while Shift is held, assets/audio/music/shark_theme.wav (16 bit mono, 22050 Hz).
The office sinks and slows down under the Shark; this track does not: a pumping bass on
eighths, a four-on-the-floor kick, claps, hats and a cold sixteenth arpeggio in A minor.
Replace that file with your own track (.ogg, .wav or .mp3 of the same name) at any time.

    python tools/make_shark_music.py

Every note is laid into a ring: what rings past the end continues at the start, so the loop
has no seam. Only the standard library is used; the same file comes out every time.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
BPM = 118.0
BEAT = 60.0 / BPM
BARS = 4
LENGTH = int(round(BARS * 4 * BEAT * RATE))

# one bar each: Am, Am, F, G - (bass note, notes of the arpeggio)
CHORDS = [
    (33, [57, 60, 64, 69]),
    (33, [57, 60, 64, 67]),
    (29, [53, 57, 60, 65]),
    (31, [55, 59, 62, 67]),
]

mix = [0.0] * LENGTH
chance = random.Random(2026)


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


def kick(start):
    """A round kick: a sine falling from 110 to 42 Hz."""
    count = int(0.24 * RATE)
    phase = 0.0
    tone = []
    for i in range(count):
        t = i / RATE
        phase += 2.0 * math.pi * (42.0 + 68.0 * math.exp(-t * 30.0)) / RATE
        tone.append(math.sin(phase) * math.exp(-t * 13.0) * 0.55)
    add(start, tone)


def clap(start):
    """Noise in a band, three quick hits and a tail."""
    count = int(0.2 * RATE)
    raw = [chance.uniform(-1.0, 1.0) for _ in range(count)]
    band = lowpass(raw, 4200.0)
    slow = lowpass(band, 900.0)
    tone = []
    for i in range(count):
        t = i / RATE
        hits = max(math.exp(-((t - at) % 1.0) * 120.0) if t >= at else 0.0 for at in (0.0, 0.011, 0.022))
        tone.append((band[i] - slow[i]) * (0.6 * hits + 0.4 * math.exp(-t * 18.0)) * 0.42)
    add(start, tone)


def hat(start, volume):
    count = int(0.05 * RATE)
    raw = [chance.uniform(-1.0, 1.0) for _ in range(count)]
    dull = lowpass(raw, 5000.0)
    add(start, [(raw[i] - dull[i]) * volume * math.exp(-i / RATE * 70.0) for i in range(count)])


def bass(start, seconds, note, volume):
    """A pumping saw bass under a low-pass that opens at the start of each note."""
    count = int(seconds * RATE)
    step = hz(note) / RATE
    raw = []
    for i in range(count):
        saw = 2.0 * ((step * i) % 1.0) - 1.0
        sub = math.sin(2.0 * math.pi * step * i)
        raw.append(0.55 * saw + 0.6 * sub)
    filtered = []
    state = 0.0
    for i, value in enumerate(raw):
        t = i / RATE
        cutoff = 260.0 + 900.0 * math.exp(-t * 18.0)
        alpha = 1.0 - math.exp(-2.0 * math.pi * cutoff / RATE)
        state += alpha * (value - state)
        level = min(1.0, t / 0.004) * min(1.0, (count - i) / (0.02 * RATE))
        filtered.append(state * level * volume)
    add(start, filtered)


def pluck(start, note, volume):
    """A cold, thin square pluck for the arpeggio."""
    count = int(0.16 * RATE)
    step = hz(note) / RATE
    raw = [(1.0 if (step * i) % 1.0 < 0.5 else -1.0) * math.exp(-i / RATE * 22.0) for i in range(count)]
    soft = lowpass(raw, 2600.0)
    add(start, [value * volume for value in soft])


for bar, (root, notes) in enumerate(CHORDS):
    at = bar * 4 * BEAT
    for eighth in range(8):
        # octave up on the off-beats: the bass pumps
        bass(at + eighth * BEAT / 2.0, BEAT / 2.0 * 0.92, root + (12 if eighth % 2 else 0), 0.30)
    for beat in range(4):
        kick(at + beat * BEAT)
        hat(at + beat * BEAT + BEAT / 2.0, 0.22)
        hat(at + beat * BEAT + BEAT / 4.0 * 3.0, 0.08)
        if beat % 2:
            clap(at + beat * BEAT)
    for sixteenth in range(16):
        note = notes[sixteenth % 4] if bar % 2 == 0 else notes[3 - sixteenth % 4]
        pluck(at + sixteenth * BEAT / 4.0, note + 12, 0.05 if sixteenth % 4 else 0.08)

# a dotted-eighth echo of the whole mix, darker: the neon room
echo = lowpass(mix, 2200.0)
delay = int(0.75 * BEAT * RATE)
for i, value in enumerate(echo):
    mix[(i + delay) % LENGTH] += value * 0.18

peak = max(abs(value) for value in mix)
scale = 0.7 / peak
frames = [int(round(value * scale * 32767)) for value in mix]
frames.append(frames[0])   # one frame past the loop point, for the engine to read

target = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio", "music")
os.makedirs(target, exist_ok=True)
path = os.path.join(target, "shark_theme.wav")
with wave.open(path, "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(struct.pack("<%dh" % len(frames), *frames))
print("%s: %.1f s, peak %.2f" % (os.path.normpath(path), LENGTH / RATE, max(map(abs, frames)) / 32767))
