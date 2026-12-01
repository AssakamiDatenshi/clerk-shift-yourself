"""The fourth trailer, for the jam page: 30 seconds, English, every cut on the beat of a
120 bpm score (half a second). Hook (the employee form and the HIRED stamp), the dull work
of the basement speeding up, a fast run of mini-games, the Shift (the same rush before and
after the press), the career and the evening, the dark turn, the end card.

Every picture is the game's 640x360 frame scaled by a whole number (3, 4, 5, 6...) with
nearest neighbour; a camera move shifts the crop by screen pixels, never rescales. Writes
build/trailer/clerk_trailer_v4.mp4 and touches no other video. Its takes go to TAKES_ROOT
(drive D), so the takes of v2 and v3 stay as they were.

    python tools/trailer/make_trailer_v4.py record            # the takes it needs
    python tools/trailer/make_trailer_v4.py record rush:2     # some of them again
    python tools/trailer/make_trailer_v4.py preview           # frames of every cut on one sheet
    python tools/trailer/make_trailer_v4.py edit              # the video
    python tools/trailer/make_trailer_v4.py check             # 2 frames a second and the loudness

Takes: director.gd. Words: texts.json. Sounds of the score: music.py. Helpers: make_trailer.py.
"""

import argparse
import json
import math
import os
import re
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import make_trailer as base
import music

TAKES_ROOT = Path(os.environ.get("CLERK_TAKES_V4", r"D:\clerk_trailer_v4_takes"))


def take_folder(lang, take):
    return TAKES_ROOT / lang / take.replace(":", "_")


base.take_folder = take_folder      # the helpers of make_trailer.py record and read here

LANG = "en"
FPS = base.FPS
BIG = (1920, 1080)
SECONDS = 30.0
OUT = base.OUT
VIDEO = OUT / "clerk_trailer_v4.mp4"
SOUND = OUT / "soundtrack_v4.wav"
LOUDNESS = -14.0            # LUFS
TAKES = ["hire", "floor:0", "game:0:sort", "game:0:archive", "promotion:0", "game:1:copier",
         "game:1:report", "game:1:phone", "game:2:sign", "game:2:meeting", "game:3:contract", "rush:2",
         "street:3", "shops:3", "walk:3", "walk:4", "morning:3", "suspect:3", "wheel:3:nothing", "chair",
         "alley:3", "amb:office", "amb:street"]
INK = (214, 34, 52)          # the red of the stamp
NIGHT = (12, 7, 24)          # the clean background behind a window shown alone

# the office screen: the floor is the left 480 pixels, the panel of notes the right 160
FLOOR_VIEW = (240, 159)      # the middle of the floor, a little above the prompts at the bottom
GAME_WINDOW = (240, 187)     # the middle of a mini-game window


def cut(start, end, take, mark, offset=0.0, scale=3, at=(320, 180), to=None, **more):
    """From "start" to "end" seconds of the trailer: the take from "offset" seconds after its
    mark, "scale" screen pixels to a pixel of the game, the camera on the game point "at"
    (moving to "to")."""
    return dict(start=start, end=end, take=take, mark=mark, offset=offset, scale=scale, at=at,
                to=to or at, **more)


def cut_list():
    game = dict(scale=4, at=GAME_WINDOW)
    floor = dict(scale=4, at=FLOOR_VIEW)
    return [
        # 0-3 s, the hook: an employee form is filled in and stamped
        cut(0.0, 3.0, "hire", "typing", -0.25, stamp=1.5),
        # 3-8 s, the dull work of the basement, faster and faster
        cut(3.0, 4.5, "floor:0", "office", 12.2, **floor, caption="intern"),
        cut(4.5, 5.5, "game:0:sort", "done_sort", -1.02, **game),
        cut(5.5, 6.5, "game:0:archive", "done_file", -1.02, **game),
        cut(6.5, 7.25, "floor:0", "office", 16.1, **floor),
        cut(7.25, 8.0, "promotion:0", "promotion", 0.9, scale=3, title=True, flash=True, shake=6),
        # 8-12 s, the mini-games: the action and its tick
        cut(8.0, 8.75, "game:1:copier", "done_copier", -1.02, **game),
        cut(8.75, 9.5, "game:1:report", "done_report", -0.77, **game),
        cut(9.5, 10.25, "game:1:phone", "done_phone", -0.77, **game),
        cut(10.25, 11.0, "game:2:sign", "done_stamp", -2.0, **game),
        cut(11.0, 11.5, "game:2:meeting", "done_meeting", -1.25, **game),
        cut(11.5, 12.0, "game:3:contract", "done_contract", -0.52, **game),
        # 12-17 s, the Shift: the lunch rush at its own speed, then slowed round the Shark
        cut(12.0, 13.5, "rush:2", "shark", -1.5, **floor),
        cut(13.5, 13.7, "rush:2", "shark", 0.0, scale=5, at=FLOOR_VIEW, shake=10, flash=True),
        cut(13.7, 15.0, "rush:2", "shark", 0.2, **floor, caption="hold_shift", caption_from=13.5),
        cut(15.0, 17.0, "rush:2", "shark", 1.5, **floor, caption="slow"),
        # 17-22 s, the career and the evening
        cut(17.0, 18.0, "street:3", "walk", 2.6, scale=4, at=(300, 200), to=(330, 200), caption="evening",
            flash=True),
        cut(18.0, 18.5, "shops:3", "atelier", 1.3, window=(15, 70, 405, 240), caption="status_short"),
        cut(18.5, 19.0, "shops:3", "watch", 1.3, window=(15, 70, 405, 240), caption="status_short", same=True),
        cut(19.0, 19.75, "shops:3", "cars", 0.5, window=(28, 93, 244, 272), caption="status_short", same=True),
        cut(19.75, 20.75, "walk:3", "walk", 0.4, **floor, caption="climb"),
        cut(20.75, 22.0, "walk:4", "walk", 0.4, **floor, caption="climb", same=True),
        # 22-27 s, the dark turn
        cut(22.0, 23.0, "morning:3", "morning", 1.4, scale=4, at=(247, 150), flash=True),
        cut(23.0, 23.75, "suspect:3", "rise", 0.05, window=(478, 0, 640, 40), most=8),
        cut(23.75, 25.0, "wheel:3:nothing", "stop", -0.75, wheel=True),
        cut(25.0, 26.0, "chair", "there", -0.6, scale=4, at=(236, 230), to=(236, 245), caption="red_chair"),
        cut(26.0, 27.0, "alley:3", "scene", 7.92, scale=3),
        # 27-30 s, the name
        dict(start=27.0, end=SECONDS, card=True, shake=12),
    ]


# ---------------------------------------------------------------- pictures

def sprite(name, frame=0, frames=1):
    with Image.open(base.ROOT / "assets" / "sprites" / (name + ".png")) as source:
        image = source.convert("RGBA")
    width = image.width // frames
    return image.crop((frame * width, 0, (frame + 1) * width, image.height))


def scaled_view(frame, scale, centre, fill=None):
    """1920x1080 of the frame scaled by a whole number, centred on a game point; the crop stays
    inside the picture unless "fill" gives a colour for what lies outside it."""
    width, height = frame.size
    left = round(centre[0] * scale - BIG[0] / 2)
    top = round(centre[1] * scale - BIG[1] / 2)
    if fill is None:
        left = min(max(left, 0), width * scale - BIG[0])
        top = min(max(top, 0), height * scale - BIG[1])
    x0, y0 = math.floor(left / scale), math.floor(top / scale)
    x1, y1 = math.ceil((left + BIG[0]) / scale), math.ceil((top + BIG[1]) / scale)
    piece = Image.new("RGB", (x1 - x0, y1 - y0), fill or (0, 0, 0))
    piece.paste(frame.crop((max(0, x0), max(0, y0), min(width, x1), min(height, y1))), (max(0, -x0), max(0, -y0)))
    piece = piece.resize((piece.width * scale, piece.height * scale), Image.NEAREST)
    dx, dy = left - x0 * scale, top - y0 * scale
    return piece.crop((dx, dy, dx + BIG[0], dy + BIG[1]))


def alone(piece, back=NIGHT, most=4):
    """A window of the game by itself on a clean background, at the largest whole scale (up
    to "most") that leaves room for a caption above it."""
    scale = max(2, min(most, 1700 // piece.width, 800 // piece.height))
    result = Image.new("RGB", BIG, back)
    big = piece.resize((piece.width * scale, piece.height * scale), Image.NEAREST)
    result.paste(big, ((BIG[0] - big.width) // 2, 150 + (BIG[1] - 150 - big.height) // 2))
    return result


WHEEL_CENTRE = (503, 177)
WHEEL_RADIUS = 121


def wheel_alone(frame):
    """The wheel of fate with its pointer, centred, on the dark of its own room."""
    box = (WHEEL_CENTRE[0] - WHEEL_RADIUS, WHEEL_CENTRE[1] - WHEEL_RADIUS - 6,
           WHEEL_CENTRE[0] + WHEEL_RADIUS + 1, WHEEL_CENTRE[1] + WHEEL_RADIUS + 1)
    piece = frame.crop(box)
    mask = Image.new("L", piece.size, 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((0, 6, 2 * WHEEL_RADIUS, 6 + 2 * WHEEL_RADIUS), fill=255)
    draw.rectangle((WHEEL_RADIUS - 14, 0, WHEEL_RADIUS + 14, 30), fill=255)     # the pointer
    back = frame.getpixel((330, 40))
    clean = Image.new("RGB", piece.size, back)
    clean.paste(piece, (0, 0), mask)
    scale = 4
    result = Image.new("RGB", BIG, back)
    big = clean.resize((clean.width * scale, clean.height * scale), Image.NEAREST)
    result.paste(big, ((BIG[0] - big.width) // 2, (BIG[1] - big.height) // 2))
    return result


def stamp_print(text):
    """The HIRED stamp as it lies on paper: a double frame and the word in red ink, with the
    small gaps of a real print. In game pixels."""
    words = base.text_picture(text, 1, INK)
    alpha = np.asarray(words)[:, :, 3]
    colour = np.asarray(words)[:, :, :3]
    ink = (alpha > 0) & (colour[:, :, 0] > 150)          # the letters, not their dark outline
    letters = Image.fromarray((ink * 255).astype(np.uint8))
    letters = letters.crop(letters.getbbox())
    letters = letters.resize((letters.width * 3, letters.height * 3), Image.NEAREST)
    pad = 8
    width, height = letters.width + 2 * pad, letters.height + 2 * pad
    mask = Image.new("L", (width, height), 0)
    draw = ImageDraw.Draw(mask)
    draw.rectangle((0, 0, width - 1, height - 1), outline=255, width=3)
    draw.rectangle((4, 4, width - 5, height - 5), outline=255, width=1)
    mask.paste(255, (pad, pad), letters)
    holes = np.random.default_rng(7).random((height, width)) < 0.07
    mask = Image.fromarray(np.where(holes, 0, np.asarray(mask)).astype(np.uint8))
    result = Image.new("RGBA", (width, height), INK + (0,))
    result.putalpha(mask.point(lambda v: 225 if v else 0))
    return result


STAMP_AT = (262, 234)        # the middle of the print: the empty paper between the fields and the seal


def stamp(frame, now, moment, texts):
    """The stamp tool comes down on the form at "moment" and leaves its print."""
    if now >= moment:
        mark = stamp_print(texts["hired"])
        frame.alpha_composite(mark, (STAMP_AT[0] - mark.width // 2, STAMP_AT[1] - mark.height // 2))
    if moment - 0.2 <= now < moment + 0.3:
        tool = sprite("activities/stamp_tool")
        tool = tool.resize((tool.width * 4, tool.height * 4), Image.NEAREST)
        away = (moment - now) / 0.2 if now < moment else max(0.0, now - moment - 0.1) / 0.2
        lift = round(base.ease(away) * 150) if now >= moment else round(away * 150)
        frame.alpha_composite(tool, (STAMP_AT[0] - tool.width // 2, STAMP_AT[1] - tool.height + 18 - lift))


def centred(frame, words, y):
    frame.alpha_composite(words, ((frame.width - words.width) // 2, y))


def promotion_title(frame, texts, at):
    """The new position comes down hard; the floor follows a beat later."""
    share = base.ease(at / 0.14)
    name = base.text_picture(texts["position"], 8, base.GOLD)
    centred(frame, name, 78 - round((1 - share) * 60))
    if at > 0.25:
        centred(frame, base.text_picture(texts["floor_name"], 4, base.CYAN), 190)


def end_card(texts, at):
    frame = Image.new("RGBA", base.SIZE, (7, 4, 14, 255))
    centred(frame, sprite("ui/logo_" + LANG), 88)
    centred(frame, base.text_picture(texts["subtitle"], 2, base.CYAN), 188)
    if at >= 0.5:           # on the next beat
        share = base.ease((at - 0.5) / 0.15)
        centred(frame, base.text_picture(texts["play"], 3, base.GOLD), 226 + round((1 - share) * 12))
    if at >= 1.0:
        centred(frame, base.text_picture(texts["jam"], 2, base.CYAN), 276)
    return frame


class Edit:
    def __init__(self):
        self.cuts = cut_list()
        self.texts = json.loads((base.HERE / "texts.json").read_text(encoding="utf-8"))[LANG]
        self.takes = {name: base.Take(LANG, name) for name in
                      {item["take"] for item in self.cuts if "take" in item} | {"amb:office", "amb:street"}}
        self.plates = {}
        for item in self.cuts:
            if "take" not in item:
                continue
            take = self.takes[item["take"]]
            first = self.first(item)
            last = first + round((item["end"] - item["start"]) * FPS * item.get("rate", 1.0))
            if first < 0 or last > take.count:
                print("WARNING %s %s%+.2f: frames %d..%d of %d" %
                      (item["take"], item["mark"], item["offset"], first, last, take.count))

    def first(self, item):
        return self.takes[item["take"]].mark(item["mark"], item.get("which", 0)) + round(item["offset"] * FPS)

    def item_at(self, index):
        return next(item for item in self.cuts if round(item["start"] * FPS) <= index < round(item["end"] * FPS))

    def picture(self, index):
        """Frame "index" of the trailer, 1920x1080."""
        now = index / FPS
        item = self.item_at(index)
        at = now - item["start"]
        share = at / (item["end"] - item["start"])
        if item.get("card"):
            result = scaled_view(end_card(self.texts, at).convert("RGB"), 3, (320, 180))
            return self.finish(item, at, result)
        source = self.first(item) + round(at * FPS * item.get("rate", 1.0))
        frame = self.takes[item["take"]].frame(source).convert("RGBA")
        if "stamp" in item:
            stamp(frame, now, item["stamp"], self.texts)
        if item.get("title"):
            promotion_title(frame, self.texts, at)
        frame = frame.convert("RGB")
        if "window" in item:
            result = alone(frame.crop(item["window"]), most=item.get("most", 4))
        elif item.get("wheel"):
            result = wheel_alone(frame)
        else:
            centre = tuple(a + (b - a) * share for a, b in zip(item["at"], item["to"]))
            result = scaled_view(frame, item["scale"], centre)
        return self.finish(item, at, result)

    def plate(self, key):
        if key not in self.plates:
            plate = base.banner(self.texts[key])
            scale = 4 if plate.width * 4 <= 1800 else 3
            self.plates[key] = plate.resize((plate.width * scale, plate.height * scale), Image.NEAREST)
        return self.plates[key]

    def finish(self, item, at, result):
        """What lies over the picture: the shake, the caption and the flash."""
        now = item["start"] + at
        shake, since = item.get("shake", 0), at
        if "stamp" in item and now >= item["stamp"]:
            shake, since = 9, now - item["stamp"]
        offset = (0, 0)
        if shake and since < 0.3:
            power = shake * 3 * (1 - since / 0.3)
            step = int(since * FPS)
            offset = (round(power if step % 4 < 2 else -power), round(power / 2 if step % 6 < 3 else -power / 2))
            moved = Image.new("RGB", BIG, "black")
            moved.paste(result, offset)
            result = moved
        key = item.get("caption")
        if key:
            plate = self.plate(key)
            x = (BIG[0] - plate.width) // 2
            shown = now - item.get("caption_from", item["start"])
            if not item.get("same"):
                x = round(-plate.width + (x + plate.width) * base.ease(shown / 0.15))
            y = BIG[1] - plate.height - 54 if item.get("low") else 54
            result.paste(plate, (x + offset[0], y + offset[1]), plate)
        flash_at = item["stamp"] if "stamp" in item else item["start"] if item.get("flash") else None
        if flash_at is not None and 0.0 <= now - flash_at < 0.12:
            result = Image.blend(result, Image.new("RGB", BIG, (255, 245, 250)), 0.55 * (1 - (now - flash_at) / 0.12))
        return result


# ---------------------------------------------------------------- sound

def thud():
    """The stamp hitting the desk."""
    t = music._time(0.35)
    body = np.sin(2 * np.pi * (60 * t + 70 * (1 - np.exp(-t * 40)) / 40)) * np.exp(-t * 14)
    paper = music._filter(music.noise(0.35), [400, 3500], "band") * np.exp(-t * 45)
    return np.repeat((body * 1.2 + paper)[:, None], 2, axis=1)


def whoosh(seconds, up=True):
    t = music._time(seconds)
    shape = np.sin(np.pi * t / seconds) ** 2
    air = music._filter(music.noise(seconds), [300 if up else 900, 5000], "band") * shape
    return np.repeat(air[:, None], 2, axis=1)


def place(mix, at, part, gain=1.0, fade=0.01):
    start = round(at * music.RATE)
    part = part[:max(0, len(mix) - start)] * gain
    ramp = min(len(part) // 2, max(1, round(fade * music.RATE)))
    if ramp > 0:
        part = part.copy()
        part[:ramp] *= np.linspace(0.0, 1.0, ramp)[:, None]
        part[-ramp:] *= np.linspace(1.0, 0.0, ramp)[:, None]
    mix[start:start + len(part)] += part


FUNK = music.FUNK_LINE
ROOTS = [(40, [64, 67, 71, 74]), (40, [64, 67, 71, 74]), (45, [64, 67, 69, 72]), (47, [63, 66, 69, 71])]


def score():
    """The funk of the earlier trailers, laid out for this one: 120 bpm, a beat is half a
    second. Returns the samples; the slowed Shift and the silence before the last hit are
    cut into it afterwards."""
    mix = music.Mix(120, SECONDS)
    stab = lambda at, notes, gain=0.6, length=0.22: mix.add(
        at, music.chord(notes, length, cutoff=4500, voices=(-.15, .15)), gain, -0.2, hall=0.4)
    # how busy the groove is on each beat: the hook, the basement speeding up, the games, the
    # Shift, the evening; the dark part is written apart
    def level(beat):
        return 0 if beat < 3 else 1 if beat < 10 else 2 if beat < 16 else 3
    for beat in range(0, 44):
        bar, step_of_bar = divmod(beat, 4)
        root, notes = ROOTS[bar % 4]
        grade = level(beat)
        for step, up, length in FUNK:
            if step_of_bar <= step < step_of_bar + 1:
                mix.add(beat + step - step_of_bar, music.slap(root + up, length), 0.62 if grade else 0.45)
        hats = 2 if grade < 2 else 4
        for i in range(hats):
            mix.add(beat + i / hats, music.hat(), 0.2 if i % 2 else 0.12, 0.3)
        if grade == 0:
            continue
        mix.kick(beat, music.kick(0.8), 0.8)
        if step_of_bar in (1, 3):
            mix.add(beat, music.snare(), 0.3 if grade == 1 else 0.5, hall=0.25)
            if grade > 1:
                mix.add(beat, music.clap(), 0.45, hall=0.2)
        if grade > 1:
            stab(beat + 0.5, notes, 0.4, 0.12)
            if step_of_bar == 2:
                mix.kick(beat + 0.75, music.kick(0.8), 0.6)
        if grade == 3 and step_of_bar == 0:
            stab(beat, notes, 0.55, 0.18)
    # the stamp (1.5 s)
    mix.kick(3, music.boom(), 0.9)
    mix.add(3, music.crash(), 0.3, hall=0.5)
    stab(3, [52, 64, 67, 71, 76], 0.8, 0.45)
    # the basement speeds up into the promotion (7.25 s)
    for i in range(6):
        mix.add(13.0 + i * 0.25, music.snare(0.16), 0.12 + i * 0.05, hall=0.2)
    mix.add(14.5, music.crash(), 0.28, hall=0.4)
    stab(14.5, [60, 64, 67, 72], 0.75, 0.5)
    mix.add(16, music.crash(), 0.25, hall=0.3)
    # a rise into the Shift (13.5 s)
    mix.add(24, music.riser(3.0), 0.35, hall=0.3)
    # the evening (17 s): the hook of the synth over the groove
    mix.add(34, music.crash(), 0.3, hall=0.4)
    for step, note, length in ((0, 76, .5), (.75, 79, .25), (1.5, 83, .5), (2.5, 81, .25), (3, 79, .75),
                               (4, 76, .5), (4.75, 79, .25), (5.5, 86, .5), (6.5, 83, 1.4)):
        mix.add(34 + step, music.synth(note, length * mix.beat, cutoff=5000, decay=1.5), 0.28, 0.2, hall=0.4)
    for i in range(8):                               # the fill into the dark
        mix.add(42 + i * 0.25, music.tom(52 - i, 0.25), 0.2 + i * 0.04, hall=0.2)
    # 22-26.5 s: the dark - a low chord, a bare pulse, the wheel, the rise to the chair
    mix.kick(44, music.boom(), 0.8)
    mix.add(44, music.chord([40, 41, 47], 3.0, cutoff=500, attack=0.1), 0.55, hall=0.5)
    for beat in (44, 45, 46, 47, 48, 49):
        mix.add(beat, music.slap(28, .3), 0.5, hall=0.3)
        mix.add(beat + 0.5, music.hat(), 0.12, 0.3)
    mix.add(46, music.chord([40, 41, 46], 2.5, cutoff=450, attack=0.1), 0.45, hall=0.5)
    mix.kick(50, music.boom(), 0.5)
    stab(50, [52, 53, 59], 0.6)
    mix.add(50, music.riser(2.5), 0.5, hall=0.3)
    for i in range(10):
        mix.add(50 + i * 0.25, music.snare(0.18), 0.1 + i * 0.05, hall=0.25)
    # 27 s: the name, 27.5 s: where to play
    mix.kick(54, music.boom(), 1.0)
    mix.add(54, music.crash(), 0.38, hall=0.6)
    stab(54, [40, 52, 64, 67, 71], 0.8, 0.7)
    mix.add(54, music.slap(28, 0.6), 0.7)
    mix.kick(55, music.kick(1.5), 0.9)
    stab(55, [52, 64, 71, 74, 79], 0.85, 1.4)
    mix.add(55, music.slap(40, 0.5), 0.6)
    return mix.result(0.9)


def slowed(samples, start, end, speed):
    """What the score would sound like from "start" if the tape ran at "speed": lower, slower,
    duller. Fills the part from start to end."""
    rate = music.RATE
    length = round((end - start) * rate)
    source = samples[round(start * rate):round(start * rate) + round(length * speed) + 2]
    places = np.arange(length) * speed
    result = np.stack([np.interp(places, np.arange(len(source)), source[:, side]) for side in (0, 1)], axis=1)
    return np.stack([music._filter(result[:, side], 1400) for side in (0, 1)], axis=1)


def soundtrack(edit):
    rate = music.RATE
    mix = np.zeros((round(SECONDS * rate), 2))
    samples = score()[:len(mix)]
    # 13.5-17 s: the score itself sinks with the office, the beat stays
    shift, back = 13.5, 17.0
    samples[round(shift * rate):round(back * rate)] = slowed(samples, shift, back, 0.55) * 1.25
    # the silence before the last hit
    hush, hit = 26.5, 27.0
    fade = round(0.08 * rate)
    samples[round(hush * rate) - fade:round(hush * rate)] *= np.linspace(1.0, 0.0, fade)[:, None]
    samples[round(hush * rate):round(hit * rate)] = 0.0
    mix += samples * 0.75
    # beds: the office under the work, the Friday street under the evening
    for name, begin, end, loud in (("amb:office", 3.0, 12.0, 1.3), ("amb:street", 17.0, 22.0, 1.3)):
        take = edit.takes[name]
        bed = take.sound(take.mark("sound") + FPS // 2, round((end - begin) * FPS))
        place(mix, begin, bed, loud, 0.15)
    # the sounds of the shots themselves: keys, ticks, the Shark, the wheel, the axe
    gains = {"hire": 1.2, "morning:3": 0.9, "suspect:3": 1.1, "wheel:3:nothing": 1.4, "alley:3": 1.5,
             "promotion:0": 0.6, "chair": 0.5, "rush:2": 1.1}
    for item in edit.cuts:
        if "take" not in item:
            continue
        frames = round((item["end"] - item["start"]) * FPS)
        part = edit.takes[item["take"]].sound(edit.first(item), frames)
        place(mix, item["start"], part, gains.get(item["take"], 0.8))
    # the stamp, the Shift, the last hit
    place(mix, 1.5, thud(), 1.3)
    place(mix, 1.3, whoosh(0.2), 0.25)
    place(mix, 13.5 - 0.35, whoosh(0.35), 0.5)
    place(mix, 13.5, thud(), 1.0)
    place(mix, 26.15, whoosh(0.4, up=False), 0.5)
    mix[round(26.75 * rate):round(27.0 * rate)] *= 0.0     # a breath of silence, then the name
    return mix * 0.9 / max(0.001, np.abs(mix).max())


def loudness_filter(path):
    """Two passes of loudnorm: measure, then correct to the wanted loudness."""
    target = "loudnorm=I=%.1f:TP=-2.0:LRA=11" % LOUDNESS
    run = subprocess.run([base.ffmpeg(), "-hide_banner", "-i", str(path), "-af", target + ":print_format=json",
                          "-f", "null", "-"], capture_output=True, check=True)
    found = json.loads(re.findall(r"\{[^{}]*\}", run.stderr.decode("utf-8", "replace"))[-1])
    return (target + ":measured_I=%s:measured_TP=%s:measured_LRA=%s:measured_thresh=%s:offset=%s,aresample=%d" %
            (found["input_i"], found["input_tp"], found["input_lra"], found["input_thresh"],
             found["target_offset"], music.RATE))


# ---------------------------------------------------------------- commands

def preview():
    edit = Edit()
    columns = 2
    result = Image.new("RGB", (columns * 3 * 320, (len(edit.cuts) + columns - 1) // columns * 192), "black")
    draw = ImageDraw.Draw(result)
    for i, item in enumerate(edit.cuts):
        row, column = i // columns, i % columns
        for k, share in enumerate((0.1, 0.55, 0.95)):
            index = int((item["start"] + (item["end"] - item["start"]) * share) * FPS)
            result.paste(edit.picture(index).resize((320, 180), Image.LANCZOS), (column * 960 + k * 320, row * 192))
        draw.text((column * 960 + 3, row * 192 + 181), "%.2f-%.2f %s %s" % (
            item["start"], item["end"], item.get("take", "card"), item.get("mark", "")), fill="yellow")
    path = OUT / "preview_v4.png"
    result.save(path)
    print(path)


def frames(times, name):
    """Full-size frames of the trailer at the given seconds, for a close look."""
    edit = Edit()
    folder = OUT / "look_v4"
    folder.mkdir(exist_ok=True)
    for seconds in times:
        edit.picture(round(seconds * FPS)).save(folder / ("%s_%05.2f.png" % (name, seconds)))
    print(folder)


def render():
    edit = Edit()
    with wave.open(str(SOUND), "wb") as target:
        target.setnchannels(2)
        target.setsampwidth(2)
        target.setframerate(music.RATE)
        target.writeframes((soundtrack(edit) * 32767).astype(np.int16).tobytes())
    command = [base.ffmpeg(), "-y", "-loglevel", "error",
               "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % BIG, "-r", str(FPS), "-i", "-",
               "-i", str(SOUND), "-af", loudness_filter(SOUND),
               "-c:v", "libx264", "-preset", "medium", "-tune", "animation", "-crf", "17", "-threads", "4",
               "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "256k", "-t", str(SECONDS),
               "-movflags", "+faststart", str(VIDEO)]
    encoder = subprocess.Popen(command, stdin=subprocess.PIPE)
    total = round(SECONDS * FPS)
    for index in range(total):
        encoder.stdin.write(edit.picture(index).tobytes())
        if index % 600 == 0:
            print("frame %d of %d" % (index, total), flush=True)
    encoder.stdin.close()
    if encoder.wait() != 0:
        sys.exit("ffmpeg failed")
    print("%s: %.1f MB" % (VIDEO, VIDEO.stat().st_size / 1e6))


def check():
    """Two frames of the finished video a second on sheets, and what its sound measures."""
    folder = OUT / "check_v4"
    folder.mkdir(exist_ok=True)
    for old in folder.glob("*.png"):
        old.unlink()
    subprocess.run([base.ffmpeg(), "-loglevel", "error", "-i", str(VIDEO), "-vf",
                    "select='not(mod(n\\,%d))'" % (FPS // 2), "-fps_mode", "vfr", str(folder / "f%03d.png")],
                   check=True)
    shots = sorted(folder.glob("f*.png"))
    for number in range((len(shots) + 11) // 12):
        sheet = Image.new("RGB", (3 * 640, 4 * 376), (60, 0, 60))
        draw = ImageDraw.Draw(sheet)
        for i, path in enumerate(shots[number * 12:number * 12 + 12]):
            at = (i % 3 * 640, i // 3 * 376)
            with Image.open(path) as image:
                sheet.paste(image.convert("RGB").resize((640, 360), Image.LANCZOS), at)
                bright = np.asarray(image.convert("L")).max()
            seconds = (number * 12 + i) * 0.5
            draw.text((at[0] + 4, at[1] + 362), "%.1f s%s" % (seconds, "  EMPTY" if bright < 30 else ""), fill="yellow")
        sheet.save(folder / ("sheet%d.png" % (number + 1)))
    print(len(shots), "frames in", folder)
    run = subprocess.run([base.ffmpeg(), "-hide_banner", "-i", str(VIDEO), "-af", "ebur128=peak=true", "-vn",
                          "-f", "null", "-"], capture_output=True)
    log = run.stderr.decode("utf-8", "replace")
    print("\n".join(line for line in log.splitlines() if "Duration" in line))
    print(log[log.rindex("Summary:"):])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["record", "preview", "frames", "edit", "check"])
    parser.add_argument("takes", nargs="*")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()
    if args.command == "record":
        base.record(LANG, args.takes or TAKES)
    elif args.command == "preview":
        preview()
    elif args.command == "frames":
        frames([float(value) for value in args.takes], "look")
    elif args.command == "edit":
        render()
    else:
        check()


if __name__ == "__main__":
    main()
