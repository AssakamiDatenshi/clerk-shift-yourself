"""The score of the trailer: variants to choose from, all made from code, so they belong to
the game.

    python tools/trailer/music.py     # previews: build/trailer/music/*.mp3

Every variant has the same shape (SHAPE), so any of them fits the edit: a short intro, the main
groove, a break in the dark and a last push that ends on one hit. make_trailer.py takes the one
named with --music.
"""

import subprocess
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter

RATE = 48000
# bars of the score: part and length
SHAPE = [("intro", 2), ("main", 8), ("dark", 2), ("last", 4)]
TAIL = 2.5      # seconds of the last hit

_random = np.random.default_rng(1987)


def hz(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def _time(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def _saw(freq, t, shift=0.0):
    return 2.0 * np.mod(freq * t + shift, 1.0) - 1.0


def _square(freq, t, width=0.5):
    return np.where(np.mod(freq * t, 1.0) < width, 1.0, -1.0)


def _filter(wave, cutoff, kind="low", order=2):
    b, a = butter(order, np.asarray(cutoff, float) / (RATE / 2.0), kind)
    return lfilter(b, a, wave)


def _envelope(length, attack, release):
    result = np.ones(length)
    rise = min(length, max(1, int(attack * RATE)))
    fall = min(length, max(1, int(release * RATE)))
    result[:rise] *= np.linspace(0.0, 1.0, rise)
    result[-fall:] *= np.linspace(1.0, 0.0, fall)
    return result


def noise(seconds):
    return _random.uniform(-1, 1, int(seconds * RATE))


def drive(wave_, amount):
    return np.tanh(wave_ * amount) / np.tanh(amount)


# ---------------------------------------------------------------- drums

def kick(punch=1.0):
    t = _time(0.34)
    phase = 2 * np.pi * (46 * t + 120 * (1 - np.exp(-t * 34)) / 34)
    click = _filter(noise(0.34), 3000, "high") * np.exp(-t * 300) * 0.35
    return drive(np.sin(phase) * np.exp(-t * 9) + click, 1.0 + punch)


def snare(size=0.3):
    t = _time(size)
    body = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 24)
    air = _filter(noise(size), [900, 8000], "band") * np.exp(-t * 13)
    return drive(body * 0.7 + air * 1.3, 1.5)


def clap():
    t = _time(0.28)
    shape = sum(np.where(t >= d, np.exp(-(t - d) * 90), 0) for d in (0.0, 0.012, 0.024)) \
        + np.where(t >= 0.03, np.exp(-(t - 0.03) * 16), 0)
    return _filter(noise(0.28), [900, 5000], "band") * shape * 1.2


def hat(length=0.05):
    t = _time(length)
    return _filter(noise(length), 7500, "high") * np.exp(-t * 4.5 / length)


def tom(note, length=0.5):
    t = _time(length)
    phase = 2 * np.pi * hz(note) * (t + 0.5 * (1 - np.exp(-t * 20)) / 20)
    skin = _filter(noise(length), 900) * np.exp(-t * 30)
    return drive(np.sin(phase) * np.exp(-t * 7) + skin, 2.0)


def crash():
    t = _time(2.0)
    return _filter(noise(2.0), 3800, "high") * np.exp(-t * 2.4)


def boom():
    t = _time(2.4)
    phase = 2 * np.pi * (32 * t + 80 * (1 - np.exp(-t * 6)) / 6)
    return drive(np.sin(phase) * np.exp(-t * 1.7) + _filter(noise(2.4), 250) * np.exp(-t * 4) * 1.6, 1.6)


def riser(seconds):
    t = _time(seconds)
    grow = (t / seconds) ** 2.2
    tone = np.sin(2 * np.pi * np.cumsum(150 + 1400 * grow) / RATE)
    return (_filter(noise(seconds), 900, "high") * 0.7 + tone * 0.3) * grow * _envelope(len(t), 0.01, 0.01)


# ---------------------------------------------------------------- tones

def synth(note, seconds, cutoff=2500, voices=(-0.1, 0.0, 0.1), attack=0.004, release=0.03, decay=0.0):
    t = _time(seconds)
    wave_ = sum(_saw(hz(note + v), t, i * 0.31) for i, v in enumerate(voices)) / len(voices)
    return _filter(wave_, cutoff) * _envelope(len(t), attack, release) * np.exp(-t * decay)


def chord(notes, seconds, **more):
    return sum(synth(note, seconds, **more) for note in notes) / len(notes)


def slap(note, seconds):
    """A bass string pulled hard: bright for a moment, then round."""
    t = _time(seconds)
    raw = _square(hz(note), t, 0.28) + 0.8 * _saw(hz(note), t)
    return drive(_filter(raw, 3200) * np.exp(-t * 28) + _filter(raw, 420) * 0.9, 1.6) \
        * _envelope(len(t), 0.002, 0.025) * 0.7


def square(note, seconds, width=0.5, decay=3.0):
    t = _time(seconds)
    return _square(hz(note), t, width) * np.exp(-t * decay) * _envelope(len(t), 0.002, 0.01)


def triangle(note, seconds):
    t = _time(seconds)
    wave_ = np.abs(_saw(hz(note), t)) * 2 - 1
    return np.round(wave_ * 7) / 7 * _envelope(len(t), 0.002, 0.01)


# ---------------------------------------------------------------- mixing

class Mix:
    def __init__(self, bpm, seconds=0.0):
        self.beat = 60.0 / bpm
        length = int((seconds or sum(bars for _, bars in SHAPE) * 4 * self.beat + TAIL) * RATE)
        self.dry = np.zeros((length, 2))
        self.wet = np.zeros((length, 2))     # goes through the hall
        self.pumped = np.zeros((length, 2))  # ducks under every kick
        self.kicks = []

    def add(self, beat, wave_, gain=1.0, pan=0.0, bus="dry", hall=0.0):
        start = int(beat * self.beat * RATE)
        part = wave_[:max(0, len(self.dry) - start)] * gain
        for side, share in ((0, min(1.0, 1.0 - pan)), (1, min(1.0, 1.0 + pan))):
            getattr(self, bus)[start:start + len(part), side] += part * share
            if hall:
                self.wet[start:start + len(part), side] += part * share * hall

    def kick(self, beat, wave_, gain=1.0):
        self.add(beat, wave_, gain)
        self.kicks.append(int(beat * self.beat * RATE))

    def result(self, room=1.4):
        duck = np.ones(len(self.dry))
        shape = 1.0 - 0.65 * np.exp(-_time(0.35) * 13)
        for start in self.kicks:
            part = duck[start:start + len(shape)]
            part[:] = np.minimum(part, shape[:len(part)])
        tail = _time(room)
        hall = np.zeros_like(self.wet)
        for side in (0, 1):
            impulse = noise(room) * np.exp(-tail * 5.0 / room)
            impulse = _filter(impulse, 6000)
            impulse /= np.sqrt((impulse ** 2).sum())
            hall[:, side] = fftconvolve(self.wet[:, side], impulse)[:len(self.wet)]
        mix = self.dry + self.pumped * duck[:, None] + hall * 0.5
        # a laptop speaker plays no deep bass: less of it, more of everything else
        mix -= 0.4 * np.stack([_filter(mix[:, side], 140) for side in (0, 1)], axis=1)
        mix = drive(mix / max(0.001, np.percentile(np.abs(mix), 99.5)), 1.4)
        mix *= 0.89 / np.abs(mix).max()
        fade = int(0.8 * RATE)
        mix[-fade:] *= np.linspace(1.0, 0.0, fade)[:, None]
        return mix


def bars():
    """(part, first beat of the bar, number of the bar inside the part, bars of the part)."""
    beat = 0
    for part, count in SHAPE:
        for number in range(count):
            yield part, beat, number, count
            beat += 4


def ending(mix, notes):
    end = sum(count for _, count in SHAPE) * 4
    mix.kick(end, boom(), 0.9)
    mix.add(end, crash(), 0.35, hall=0.6)
    mix.add(end, chord(notes, 1.6, cutoff=3500, decay=2.0), 0.7, hall=0.7)


# ---------------------------------------------------------------- the variants

def funk():
    """Office funk of the eighties: slapped bass, claps and brass stabs, 118 bpm."""
    mix = Mix(118)
    roots = [(40, [64, 67, 71, 74]), (40, [64, 67, 71, 74]), (45, [64, 67, 69, 72]), (47, [63, 66, 69, 71])]
    line = [(0, 0, .22), (.75, 12, .12), (1.0, 0, .1), (1.5, 10, .2), (2.0, 7, .12), (2.5, 12, .12),
            (2.75, 0, .1), (3.25, 3, .2), (3.5, 5, .2), (3.75, 7, .12)]
    for part, at, number, count in bars():
        root, notes = roots[number % 4]
        if part == "dark":
            mix.add(at, chord([n - 12 for n in notes], 4 * mix.beat, cutoff=700, attack=0.1), 0.5, hall=0.5)
            for step, up, length in line[:5]:
                mix.add(at + step, slap(root + up - 12, length), 0.45)
            for i in range(8 if number == count - 1 else 0):
                mix.add(at + 2 + i * 0.25, tom(50 - i, 0.3), 0.2 + i * 0.05, hall=0.2)
            continue
        for step, up, length in line:
            mix.add(at + step, slap(root + up, length), 0.62)
        if part == "intro":
            for i in range(8):
                mix.add(at + i * 0.5, hat(), 0.18 + 0.05 * (i % 2), 0.3)
            if number == 1:
                for i in range(4):
                    mix.add(at + 3 + i * 0.25, snare(0.2), 0.2 + i * 0.12)
            continue
        for i in (0, 1.75, 2.5):
            mix.kick(at + i, kick(0.8), 0.85)
        for i in (1, 3):
            mix.add(at + i, snare(), 0.5, hall=0.25)
            mix.add(at + i, clap(), 0.45, hall=0.2)
        for i in range(16):
            mix.add(at + i * 0.25, hat(0.14 if i % 8 == 7 else 0.04), 0.2 if i % 4 == 2 else 0.1, 0.35)
        for step, length in ((0.5, .14), (1.25, .1), (2.75, .14), (3.5, .3)):
            mix.add(at + step, chord(notes, length, cutoff=4200, voices=(-.15, .15)), 0.5, -0.25, hall=0.25)
        if part == "last" or number >= 4:
            for step, note, length in ((0, 76, .5), (.75, 79, .25), (1.5, 83, .5), (2.5, 81, .25), (3, 79, .75)):
                mix.add(at + step, synth(note + (2 if number % 4 == 3 else 0), length * mix.beat,
                        cutoff=5000, decay=1.5), 0.26, 0.2, hall=0.4)
        if number == 0:
            mix.add(at, crash(), 0.25, hall=0.3)
    ending(mix, [52, 64, 67, 71, 74])
    return mix.result(1.0)


FUNK_LINE = [(0, 0, .22), (.75, 12, .12), (1.0, 0, .1), (1.5, 10, .2), (2.0, 7, .12), (2.5, 12, .12),
             (2.75, 0, .1), (3.25, 3, .2), (3.5, 5, .2), (3.75, 7, .12)]


def funk_trailer():
    """The funk laid out for the second trailer: 120 bpm, so a beat is half a second and
    every cut of its storyboard falls on one. 31 seconds."""
    mix = Mix(120, 31.0)
    roots = [(40, [64, 67, 71, 74]), (40, [64, 67, 71, 74]), (45, [64, 67, 69, 72]), (47, [63, 66, 69, 71])]
    stab = lambda at, notes, gain=0.6, length=0.22: mix.add(
        at, chord(notes, length, cutoff=4500, voices=(-.15, .15)), gain, -0.2, hall=0.4)
    # 0-1.5 s: the cold open - a blow, a low string, the flash of the axe, nothing
    mix.kick(0, boom(), 0.8)
    mix.add(0, chord([28, 35, 40], 1.2, cutoff=420, attack=0.2), 0.5, hall=0.5)
    mix.add(2, crash(), 0.3, hall=0.5)
    stab(2, [52, 58, 64, 70], 0.7)
    # 1.5-19 s: the groove, growing section by section (beats 3..40)
    for beat in range(3, 40):
        bar, step_of_bar = divmod(beat - 2, 4)
        root, notes = roots[bar % 4]
        level = 0 if beat < 6 else 1 if beat < 14 else 2 if beat < 26 else 3 if beat < 30 else 2
        for step, up, length in FUNK_LINE:
            if step_of_bar <= step < step_of_bar + 1:
                mix.add(beat + step - step_of_bar, slap(root + up, length), 0.62)
        for i in range(2 if level < 2 else 4):
            mix.add(beat + i / (2 if level < 2 else 4), hat(), 0.2 if i % 2 else 0.12, 0.3)
        if level == 0:
            continue
        mix.kick(beat, kick(0.8), 0.8)
        if step_of_bar in (1, 3):
            mix.add(beat, snare(), 0.28 if level == 1 else 0.5, hall=0.25)
            if level > 1:
                mix.add(beat, clap(), 0.45, hall=0.2)
        if level > 1:
            stab(beat + 0.5, notes, 0.4, 0.12)
            if step_of_bar == 2:
                mix.kick(beat + 0.75, kick(0.8), 0.6)
        if level == 3:
            for i in range(4):
                mix.add(beat + i * 0.25, snare(0.16), 0.12 + (beat - 26) * 0.05 + i * 0.02, hall=0.2)
    stab(5, [52, 64, 67, 71, 76], 0.8, 0.45)        # the stamp
    mix.add(14, crash(), 0.28, hall=0.4)             # the promotion
    stab(14, [60, 64, 67, 72], 0.75, 0.5)
    for i in range(8):                               # the fill into the evening
        mix.add(28 + i * 0.25, tom(52 - i, 0.25), 0.2 + i * 0.04, hall=0.2)
    mix.add(30, crash(), 0.3, hall=0.4)
    for step, note, length in ((0, 76, .5), (.75, 79, .25), (1.5, 83, .5), (2.5, 81, .25), (3, 79, .75),
                               (4, 76, .5), (4.75, 79, .25), (5.5, 86, .5), (6.5, 83, 1.4)):
        mix.add(30 + step, synth(note, length * mix.beat, cutoff=5000, decay=1.5), 0.28, 0.2, hall=0.4)
    # 22.5 s: the blow
    mix.kick(45, boom(), 1.0)
    mix.add(45, crash(), 0.3, hall=0.6)
    # 23-25 s: the morning, a bare pulse
    mix.add(46, chord([40, 41, 47], 2.0, cutoff=500, attack=0.1), 0.55, hall=0.5)
    for beat in (46, 47, 48):
        mix.add(beat, slap(28, .3), 0.5, hall=0.3)
        mix.add(beat + 0.5, hat(), 0.12, 0.3)
    mix.kick(49, boom(), 0.5)
    stab(49, [52, 53, 59], 0.6)
    # 25-26.5 s: the wheel, ticking slower
    for beat in (50, 50.25, 50.5, 50.75, 51, 51.5, 52, 52.75):
        mix.add(beat, tom(45, 0.2), 0.32, hall=0.2)
    mix.add(50, riser(1.5), 0.3, hall=0.2)
    # 26.5-28 s: the roof
    mix.add(53, riser(1.5), 0.55, hall=0.3)
    for i in range(12):
        mix.add(53 + i * 0.25, snare(0.18), 0.1 + i * 0.045, hall=0.25)
    stab(53, [52, 64, 67, 71], 0.55, 0.6)
    # 28 s: the name; 29 s: coming soon
    mix.kick(56, boom(), 1.0)
    mix.add(56, crash(), 0.38, hall=0.6)
    stab(56, [40, 52, 64, 67, 71], 0.8, 0.7)
    mix.add(56, slap(28, 0.6), 0.7)
    mix.kick(58, kick(1.5), 0.9)
    stab(58, [52, 64, 71, 74, 79], 0.85, 1.4)
    mix.add(58, slap(40, 0.5), 0.6)
    samples = mix.result(0.9)
    # 19-20 s the music goes deaf, then the alley is silent until the blow
    deaf, mute, blow = 19 * RATE, 20 * RATE, int(22.5 * RATE)
    for side in (0, 1):
        samples[deaf:mute, side] = _filter(samples[deaf:mute, side], 350) * np.linspace(1.0, 0.0, mute - deaf)
    samples[mute:blow] = 0.0
    low = riser(1.5) * 0.12
    samples[blow - len(low):blow] += low[:, None]
    return samples


def darksynth():
    """Hard and nervous: distorted bass in sixteenths, heavy drums, 140 bpm."""
    mix = Mix(140)
    roots = [38, 38, 34, 36]
    for part, at, number, count in bars():
        root = roots[number % 4]
        if part == "intro":
            for i in range(16):
                mix.add(at + i * 0.25, synth(root, 0.1, cutoff=250 + (number * 16 + i) * 70, decay=12),
                        0.7, bus="pumped")
            if number == 1:
                mix.add(at, riser(4 * mix.beat), 0.4, hall=0.3)
            continue
        if part == "dark":
            mix.add(at, chord([root, root + 1, root + 7], 4 * mix.beat, cutoff=500, attack=0.2), 0.6, hall=0.8)
            for i in (0, 0.5, 2, 2.5):
                mix.kick(at + i, kick(0.3), 0.6)
            if number == count - 1:
                mix.add(at, riser(4 * mix.beat), 0.55)
            continue
        for i in range(16):
            note = root + (12 if i % 4 == 2 else 0) + (7 if i in (11, 15) else 0)
            raw = synth(note, mix.beat / 4 * 0.92, cutoff=1800, voices=(-.2, 0, .2), decay=7)
            mix.add(at + i * 0.25, drive(raw * 3, 3.0), 0.5, bus="pumped")
        for i in range(4):
            mix.kick(at + i, kick(2.0), 0.95)
            mix.add(at + i + 0.5, hat(0.12), 0.24, 0.3)
        for i in (1, 3):
            mix.add(at + i, snare(0.36), 0.7, hall=0.5)
        for i in (0.75, 2.25):
            mix.add(at + i, chord([root + 24, root + 27, root + 31], .18, cutoff=5500), 0.45, -0.3, hall=0.35)
        if part == "last" or number >= 4:
            for step, up, length in ((0, 36, 1.5), (1.5, 39, .5), (2, 38, 1.0), (3, 34, 1.0)):
                note = root + up
                mix.add(at + step, drive(synth(note, length * mix.beat, cutoff=4500, release=.05) * 2.5, 2.0),
                        0.28, 0.25, hall=0.45)
        if number % 4 == 0:
            mix.add(at, crash(), 0.28, hall=0.4)
        if part == "main" and number == count - 1:
            for i in range(8):
                mix.add(at + 3 + i * 0.125, snare(0.15), 0.2 + i * 0.07)
    ending(mix, [38, 50, 57, 62, 65])
    return mix.result(1.6)


def chiptune():
    """Eight bits, like a game cartridge: square leads and a noise drum kit, 156 bpm."""
    mix = Mix(156)
    chords = [(48, [60, 64, 67]), (45, [57, 60, 64]), (41, [57, 60, 65]), (43, [59, 62, 67])]
    tune = [[(0, 76, .5), (.5, 79, .5), (1, 84, 1), (2, 83, .5), (2.5, 79, .5), (3, 76, 1)],
            [(0, 76, .5), (.5, 81, .5), (1, 84, 1), (2, 81, .5), (2.5, 76, .5), (3, 72, 1)],
            [(0, 77, .5), (.5, 81, .5), (1, 84, .5), (1.5, 89, .5), (2, 88, 1), (3, 84, 1)],
            [(0, 79, .25), (.25, 83, .25), (.5, 86, .5), (1, 91, 1), (2, 89, .5), (2.5, 86, .5), (3, 83, 1)]]
    for part, at, number, count in bars():
        root, notes = chords[number % 4]
        if part == "dark":
            for i in range(8):
                mix.add(at + i * 0.5, triangle(root - 12 + (i % 2), .18), 0.55)
                mix.add(at + i * 0.5, square(notes[0] + 12 - (i % 4), .1, 0.125, 8), 0.16, 0.4, hall=0.3)
            if number == count - 1:
                for i in range(16):
                    mix.add(at + i * 0.25, square(60 + i * 2, .09, 0.25, 4), 0.1 + i * 0.015)
            continue
        for i in range(16):   # the arpeggio that stands in for chords
            mix.add(at + i * 0.25, square(notes[i % 3] + 12 * (i // 3 % 2), mix.beat / 4 * .8, 0.125, 6),
                    0.17, 0.45 if i % 2 else -0.45)
        for i in range(8):
            mix.add(at + i * 0.5, triangle(root - 12 + (12 if i % 2 else 0), mix.beat / 2 * .8), 0.62)
        if part == "intro":
            if number == 1:
                for i in range(8):
                    mix.add(at + 2 + i * 0.25, snare(0.1), 0.15 + i * 0.06)
            continue
        for i in range(4):
            mix.kick(at + i, kick(1.2), 0.75)
        for i in (1, 3):
            mix.add(at + i, snare(0.18), 0.55)
        for i in range(8):
            mix.add(at + i * 0.5 + 0.25, hat(0.03), 0.22)
        for step, note, length in tune[number % 4]:
            mix.add(at + step, square(note, length * mix.beat * .92, 0.5, 1.2), 0.25, hall=0.15)
            if part == "last":
                mix.add(at + step, square(note - 12, length * mix.beat * .92, 0.25, 1.2), 0.16, -0.2)
    ending(mix, [48, 60, 64, 67, 72])
    return mix.result(0.7)


def cinematic():
    """A film trailer: low pulse, war drums, brass and hard stops, 128 bpm."""
    mix = Mix(128)
    chords = [(38, [50, 57, 62, 65]), (34, [50, 53, 58, 62]), (41, [48, 53, 57, 60]), (36, [48, 52, 55, 60])]
    for part, at, number, count in bars():
        root, notes = chords[number % 4]
        if part == "intro":
            mix.kick(at, boom(), 0.7)
            for i in range(8):
                mix.add(at + i * 0.5, synth(root + 12, .16, cutoff=700 + number * 600, decay=9), 0.6, hall=0.4)
            if number == 1:
                mix.add(at, riser(4 * mix.beat), 0.4, hall=0.3)
                for i in range(8):
                    mix.add(at + 3 + i * 0.125, tom(45, 0.25), 0.2 + i * 0.08, hall=0.3)
            continue
        if part == "dark":
            mix.kick(at, boom(), 0.55)
            mix.add(at, chord([26, 33, 39], 4 * mix.beat, cutoff=600, attack=0.4), 0.7, hall=0.8)
            for i in (1, 2, 3):
                mix.add(at + i, hat(0.03), 0.3, hall=0.9)
            if number == count - 1:
                mix.add(at, riser(3.5 * mix.beat), 0.6)   # then half a beat of nothing
            continue
        for i in range(16):   # strings
            note = notes[(0, 2, 1, 2)[i % 4]] + 12
            mix.add(at + i * 0.25, synth(note, .09, cutoff=3200, decay=10), 0.5 if i % 4 == 0 else 0.3,
                    -0.4 if i % 2 else 0.4, hall=0.35)
        for i, note in ((0, 41), (0.75, 41), (1.5, 45), (2, 36), (2.75, 36), (3.25, 43), (3.5, 41), (3.75, 38)):
            mix.add(at + i, tom(note), 0.62, hall=0.35)
        for i in (0, 2):
            mix.kick(at + i, kick(2.5), 0.95)
        for i in (1, 3):
            mix.add(at + i, snare(0.4), 0.55, hall=0.6)
        mix.add(at, synth(root, 4 * mix.beat, cutoff=400, release=0.1), 0.55, bus="pumped")
        for step, length in ((0, 1.4), (1.5, 0.4), (2, 1.9)):
            brass = chord(notes[:3], length * mix.beat, cutoff=1900 if part == "main" else 3200,
                          attack=0.04, release=0.08)
            mix.add(at + step, drive(brass * 2.2, 1.8), 0.46, hall=0.5)
        if part == "last":
            mix.add(at, chord([notes[1] + 12, notes[3] + 12], 4 * mix.beat, cutoff=4000, attack=0.1),
                    0.3, hall=0.6)
        if number % 4 == 0:
            mix.add(at, crash(), 0.3, hall=0.5)
            mix.add(at, boom(), 0.45)
    ending(mix, [38, 50, 57, 62, 65])
    return mix.result(2.0)


# name -> (beats a minute, maker)
VARIANTS = {"1_funk": (118, funk), "2_darksynth": (140, darksynth), "3_8bit": (156, chiptune),
            "4_cinematic": (128, cinematic)}


def main():
    import make_trailer
    out = make_trailer.OUT / "music"
    out.mkdir(parents=True, exist_ok=True)
    for name, (_, build) in VARIANTS.items():
        samples = build()
        raw = out / (name + ".wav")
        with wave.open(str(raw), "wb") as target:
            target.setnchannels(2)
            target.setsampwidth(2)
            target.setframerate(RATE)
            target.writeframes((samples * 32767).astype(np.int16).tobytes())
        path = out / (name + ".mp3")
        subprocess.run([make_trailer.ffmpeg(), "-y", "-loglevel", "error", "-i", str(raw),
                        "-b:a", "192k", str(path)], check=True)
        raw.unlink()
        bands = np.abs(np.fft.rfft(samples[:, 0])) ** 2
        freq = np.fft.rfftfreq(len(samples), 1 / RATE)
        share = [bands[(freq >= low) & (freq < high)].sum() / bands.sum() * 100
                 for low, high in ((0, 150), (150, 2000), (2000, 24000))]
        print("%s: %.1f s, rms %.2f, low/mid/high %.0f/%.0f/%.0f %%" %
              (path.name, len(samples) / RATE, np.sqrt((samples ** 2).mean()), *share))


if __name__ == "__main__":
    main()
