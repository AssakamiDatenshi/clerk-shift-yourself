"""The fifth trailer: the fourth (make_trailer_v4.py) tightened after a review. 25 seconds,
English, 120 bpm. The hook stamps the form at 0.5 s; five mini-games, not six; the Shift on
the pastel green floor, 2.5 s, with a burst of colour and a push of the camera; the shop
windows large, one to a beat; the wheel spins fast, slows and stops on the dismissal; the axe
is raised, comes down, a hard cut to black on the blow, then the name.

Takes: the folder of v4 (D:/clerk_trailer_v4_takes) plus rush:1 and wheel:3:fire. Writes
build/trailer/clerk_trailer_v5.mp4 and touches no other video.

    python tools/trailer/make_trailer_v5.py record rush:1 wheel:3:fire
    python tools/trailer/make_trailer_v5.py preview
    python tools/trailer/make_trailer_v5.py frames 0.6 9.05      # single frames, full size
    python tools/trailer/make_trailer_v5.py edit
    python tools/trailer/make_trailer_v5.py check
"""

import argparse
import json
import subprocess
import sys
import wave

import numpy as np
from PIL import Image, ImageDraw

import make_trailer as base
import make_trailer_v4 as v4      # sets the folder of the takes as well
import music

LANG = "en"
FPS = base.FPS
BIG = v4.BIG
SECONDS = 25.0
OUT = base.OUT
VIDEO = OUT / "clerk_trailer_v5.mp4"
SOUND = OUT / "soundtrack_v5.wav"
TAKES = ["rush:1", "wheel:3:fire"]
NIGHT = v4.NIGHT
FLOOR = dict(scale=4, at=v4.FLOOR_VIEW)
GAME = dict(scale=4, at=v4.GAME_WINDOW)
# the panes of the shops (game pixels): the hero in the new suit, the watch in the window, the car
ON_YOU = (233, 69, 404, 239)
IN_WINDOW = (15, 69, 225, 239)
SHOWROOM = (29, 93, 244, 271)
SUSPICION = (478, 0, 640, 22)      # the bar alone, without the frame of the notes under it
SHIFT = 9.0                        # the press
WHEEL_SPIN = 4.0                   # roulette.gd SPIN_SECONDS
WHEEL_TURNS = 4.6                  # about how far the wheel turns (for the ticks)


def cut(start, end, take, mark, offset=0.0, scale=3, at=(320, 180), to=None, **more):
    return v4.cut(start, end, take, mark, offset, scale, at, to, **more)


def cut_list():
    return [
        # 0-1.5 s: the last letters of the name, the stamp at half a second
        cut(0.0, 1.5, "hire", "typing", 0.27, stamp=0.5),
        # 1.5-4.5 s: the basement, faster and faster
        cut(1.5, 3.0, "floor:0", "office", 12.2, **FLOOR, caption="intern"),
        cut(3.0, 4.0, "floor:0", "office", 16.1, **FLOOR),
        cut(4.0, 4.5, "floor:0", "office", 21.0, **FLOOR),
        cut(4.5, 5.25, "promotion:0", "promotion", 0.9, scale=3, title=True, flash=True, shake=6),
        # 5.25-8.5 s: five mini-games, each on its tick
        cut(5.25, 6.0, "game:0:sort", "done_sort", -0.77, **GAME),
        cut(6.0, 6.5, "game:1:copier", "done_copier", -1.0, **GAME),
        cut(6.5, 7.25, "game:1:phone", "done_phone", -0.77, **GAME),
        cut(7.25, 7.75, "game:2:sign", "done_stamp", -1.85, **GAME),
        cut(7.75, 8.5, "game:2:meeting", "done_meeting", -1.5, **GAME),
        # 8.5-11 s: the Shift on the green floor
        cut(8.5, 9.0, "rush:1", "shark", -0.5, **FLOOR),
        cut(9.0, 9.17, "rush:1", "shark", 0.0, scale=5, at=v4.FLOOR_VIEW, shake=12, tint=True),
        cut(9.17, 10.0, "rush:1", "shark", 0.17, **FLOOR, caption="hold_shift", caption_from=SHIFT),
        cut(10.0, 11.0, "rush:1", "shark", 1.0, **FLOOR, caption="slow"),
        # 11-15.5 s: the evening and the career, the windows one to a beat
        cut(11.0, 12.0, "street:3", "walk", 2.6, scale=4, at=(300, 200), to=(330, 200), caption="evening",
            flash=True),
        cut(12.0, 12.5, "shops:3", "atelier", 1.3, pane=ON_YOU, caption="status_short"),
        cut(12.5, 13.0, "shops:3", "watch", 1.3, pane=IN_WINDOW, caption="status_short", same=True),
        cut(13.0, 13.5, "shops:3", "cars", 0.5, pane=SHOWROOM, caption="status_short", same=True),
        cut(13.5, 14.5, "walk:3", "walk", 0.4, **FLOOR, caption="climb"),
        cut(14.5, 15.5, "walk:4", "walk", 0.4, **FLOOR, caption="climb", same=True),
        # 15.5-22 s: the dark turn
        cut(15.5, 16.75, "morning:3", "morning", 1.4, scale=3, flash=True),
        cut(16.75, 17.75, "suspect:3", "rise", -0.2, bar=SUSPICION, caption="suspect"),
        cut(17.75, 18.75, "chair", "there", -0.6, scale=4, at=(236, 230), to=(236, 245), caption="red_chair"),
        cut(18.75, 19.35, "wheel:3:fire", "spin", 0.3, wheel=True, rate=3.5),
        cut(19.35, 20.45, "wheel:3:fire", "spin", 2.4, wheel=True, rate=1.45),
        cut(20.45, 20.75, "wheel:3:fire", "stop", 0.0, wheel=True),
        cut(20.75, 21.25, "alley:3", "scene", 8.0, scale=3),
        cut(21.25, 21.6, "alley:3", "scene", 9.98, scale=3),
        dict(start=21.6, end=22.0, black=True),
        # 22-25 s: the name
        dict(start=22.0, end=SECONDS, card=True, shake=12),
    ]


# ---------------------------------------------------------------- pictures

def stamp_print(text):
    """HIRED in red ink, large: the letters four game pixels thick, a double frame, a few gaps."""
    words = base.text_picture(text, 1, v4.INK)
    alpha = np.asarray(words)[:, :, 3]
    colour = np.asarray(words)[:, :, :3]
    letters = Image.fromarray((((alpha > 0) & (colour[:, :, 0] > 150)) * 255).astype(np.uint8))
    letters = letters.crop(letters.getbbox())
    letters = letters.resize((letters.width * 4, letters.height * 4), Image.NEAREST)
    pad = 10
    width, height = letters.width + 2 * pad, letters.height + 2 * pad
    mask = Image.new("L", (width, height), 0)
    draw = ImageDraw.Draw(mask)
    draw.rectangle((0, 0, width - 1, height - 1), outline=255, width=3)
    draw.rectangle((5, 5, width - 6, height - 6), outline=255, width=1)
    mask.paste(255, (pad, pad), letters)
    holes = np.random.default_rng(7).random((height, width)) < 0.06
    mask = Image.fromarray(np.where(holes, 0, np.asarray(mask)).astype(np.uint8))
    result = Image.new("RGBA", (width, height), v4.INK + (0,))
    result.putalpha(mask.point(lambda v: 235 if v else 0))
    return result


STAMP_AT = (306, 234)      # over the company seal, which it covers, clear of the fields
PAPER = (238, 229, 205)


def stamp(frame, now, moment, texts):
    mark = stamp_print(texts["hired"])
    left, top = STAMP_AT[0] - mark.width // 2, STAMP_AT[1] - mark.height // 2
    if now >= moment:
        # a little fresh paper under the print, so that the seal below does not show through
        under = Image.new("RGBA", mark.size, PAPER + (215,))
        frame.alpha_composite(under, (left, top))
        frame.alpha_composite(mark, (left, top))
    if moment - 0.2 <= now < moment + 0.3:
        tool = v4.sprite("activities/stamp_tool")
        tool = tool.resize((tool.width * 5, tool.height * 5), Image.NEAREST)
        away = (moment - now) / 0.2 if now < moment else max(0.0, now - moment - 0.1) / 0.2
        lift = round((base.ease(away) if now >= moment else away) * 170)
        frame.alpha_composite(tool, (STAMP_AT[0] - tool.width // 2, STAMP_AT[1] - tool.height + 22 - lift))


def floor_title(frame, texts, at):
    """Only the name of the new floor, coming down hard: no big word to mix up with the end."""
    share = base.ease(at / 0.14)
    words = base.text_picture(texts["floor_name"], 6, base.CYAN)
    v4.centred(frame, words, 112 - round((1 - share) * 60))


def pane(piece, at):
    """A window of a shop alone, as large as the frame allows, coming up on its beat and
    drifting a little while it is shown."""
    scale = max(2, min(5, 1700 // piece.width, 880 // piece.height))
    big = piece.resize((piece.width * scale, piece.height * scale), Image.NEAREST)
    result = Image.new("RGB", BIG, NIGHT)
    rise = round((1 - base.ease(at / 0.1)) * 70)
    drift = round(at * 50)
    result.paste(big, ((BIG[0] - big.width) // 2 - drift + 12, 1070 - big.height + rise))
    return result


def bar_alone(frame, box):
    """The scale of suspicion alone, eight times, under the caption."""
    piece = frame.crop(box)
    big = piece.resize((piece.width * 8, piece.height * 8), Image.NEAREST)
    result = Image.new("RGB", BIG, NIGHT)
    result.paste(big, ((BIG[0] - big.width) // 2, 480))
    return result


class Edit(v4.Edit):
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

    def picture(self, index):
        now = index / FPS
        item = self.item_at(index)
        at = now - item["start"]
        share = at / (item["end"] - item["start"])
        if item.get("black"):
            return Image.new("RGB", BIG, (0, 0, 0))
        if item.get("card"):
            return self.finish(item, at, v4.scaled_view(v4.end_card(self.texts, at).convert("RGB"), 3, (320, 180)))
        source = self.first(item) + round(at * FPS * item.get("rate", 1.0))
        frame = self.takes[item["take"]].frame(source).convert("RGBA")
        if "stamp" in item:
            stamp(frame, now, item["stamp"], self.texts)
        if item.get("title"):
            floor_title(frame, self.texts, at)
        frame = frame.convert("RGB")
        if "pane" in item:
            result = pane(frame.crop(item["pane"]), at)
        elif "bar" in item:
            result = bar_alone(frame, item["bar"])
        elif item.get("wheel"):
            result = v4.wheel_alone(frame)
        else:
            centre = tuple(a + (b - a) * share for a, b in zip(item["at"], item["to"]))
            result = v4.scaled_view(frame, item["scale"], centre)
        result = self.finish(item, at, result)
        since = now - SHIFT
        if 0.0 <= since < 0.27:
            # the colour of the Shark bursts over the frame and fades
            result = Image.blend(result, Image.new("RGB", BIG, (255, 52, 170)), max(0.0, 0.5 * (1 - since / 0.27)))
        return result

    def plate(self, key):
        if key not in self.plates:
            plate = base.banner(self.texts[key])
            # the shop windows are tall: their caption is a size smaller
            scale = 3 if key == "status_short" else 4 if plate.width * 4 <= 1800 else 3
            self.plates[key] = plate.resize((plate.width * scale, plate.height * scale), Image.NEAREST)
        return self.plates[key]


# ---------------------------------------------------------------- sound

def tick():
    t = music._time(0.03)
    click = music._filter(music.noise(0.03), [1800, 6000], "band") * np.exp(-t * 220)
    tone = np.sin(2 * np.pi * 1400 * t) * np.exp(-t * 160) * 0.5
    return np.repeat((click + tone)[:, None], 2, axis=1)


def wheel_ticks(edit, mix):
    """The ticks of the wheel where it is shown faster than it turned: one each twelfth of a turn,
    as roulette.gd plays them."""
    step = 1.0 / 12.0
    last = None
    for item in edit.cuts:
        if not item.get("wheel") or item.get("rate", 1.0) == 1.0:
            continue
        for k in range(round((item["end"] - item["start"]) * 1000)):
            seconds = item["offset"] + k / 1000.0 * item["rate"]
            share = min(1.0, seconds / WHEEL_SPIN)
            turns = WHEEL_TURNS * (1.0 - (1.0 - share) ** 3)
            count = int(turns / step)
            if last is not None and count != last:
                v4.place(mix, item["start"] + k / 1000.0, tick(), 0.5)
            last = count


def score():
    """The same funk, laid out for 25 seconds: beat = half a second."""
    mix = music.Mix(120, SECONDS)
    roots, line = v4.ROOTS, v4.FUNK
    stab = lambda at, notes, gain=0.6, length=0.22: mix.add(
        at, music.chord(notes, length, cutoff=4500, voices=(-.15, .15)), gain, -0.2, hall=0.4)

    def level(beat):
        return 0 if beat < 3 else 1 if beat < 9 else 2 if beat < 14 else 3

    for beat in range(0, 31):
        bar, step_of_bar = divmod(beat, 4)
        root, notes = roots[bar % 4]
        grade = level(beat)
        for step, up, length in line:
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
    # the stamp (0.5 s)
    mix.kick(1, music.boom(), 0.9)
    mix.add(1, music.crash(), 0.3, hall=0.5)
    stab(1, [52, 64, 67, 71, 76], 0.8, 0.45)
    # the basement speeds up into the new floor (4.5 s)
    for i in range(6):
        mix.add(7.5 + i * 0.25, music.snare(0.16), 0.12 + i * 0.05, hall=0.2)
    mix.add(9, music.crash(), 0.28, hall=0.4)
    stab(9, [60, 64, 67, 72], 0.75, 0.5)
    # a rise into the Shift (9 s)
    mix.add(14, music.riser(4.0), 0.4, hall=0.3)
    # the evening (11 s): the hook of the synth
    mix.add(22, music.crash(), 0.3, hall=0.4)
    for step, note, length in ((0, 76, .5), (.75, 79, .25), (1.5, 83, .5), (2.5, 81, .25), (3, 79, .75),
                               (4, 76, .5), (4.75, 79, .25), (5.5, 86, .5), (6.5, 83, 1.4)):
        mix.add(22 + step, music.synth(note, length * mix.beat, cutoff=5000, decay=1.5), 0.28, 0.2, hall=0.4)
    for i in range(4):                               # the windows, one to a beat
        stab(24 + i, [64, 67, 71, 76], 0.5, 0.15)
    for i in range(8):                               # the fill into the dark
        mix.add(29 + i * 0.25, music.tom(52 - i, 0.25), 0.2 + i * 0.04, hall=0.2)
    # 15.5-21.6 s: the dark
    mix.kick(31, music.boom(), 0.8)
    mix.add(31, music.chord([40, 41, 47], 3.0, cutoff=500, attack=0.1), 0.55, hall=0.5)
    for beat in range(31, 37):
        mix.add(beat, music.slap(28, .3), 0.5, hall=0.3)
        mix.add(beat + 0.5, music.hat(), 0.12, 0.3)
    mix.add(34, music.chord([40, 41, 46], 2.5, cutoff=450, attack=0.1), 0.45, hall=0.5)
    mix.kick(37.5, music.boom(), 0.5)
    stab(37.5, [52, 53, 59], 0.6)
    mix.add(37.5, music.riser(4.0), 0.5, hall=0.3)
    mix.add(41.5, music.chord([28, 35, 40], 1.0, cutoff=420, attack=0.05), 0.5, hall=0.5)
    # 22 s: the name, 22.5 s: where to play
    mix.kick(44, music.boom(), 1.0)
    mix.add(44, music.crash(), 0.38, hall=0.6)
    stab(44, [40, 52, 64, 67, 71], 0.8, 0.7)
    mix.add(44, music.slap(28, 0.6), 0.7)
    mix.kick(45, music.kick(1.5), 0.9)
    stab(45, [52, 64, 71, 74, 79], 0.85, 1.4)
    mix.add(45, music.slap(40, 0.5), 0.6)
    return mix.result(0.9)


def soundtrack(edit):
    rate = music.RATE
    mix = np.zeros((round(SECONDS * rate), 2))
    samples = score()[:len(mix)]
    samples[round(SHIFT * rate):round(11.0 * rate)] = v4.slowed(samples, SHIFT, 11.0, 0.55) * 1.25
    blow = 21.6
    fade = round(0.05 * rate)
    samples[round(blow * rate) - fade:round(blow * rate)] *= np.linspace(1.0, 0.0, fade)[:, None]
    samples[round(blow * rate):round(22.0 * rate)] = 0.0
    mix += samples * 0.75
    for name, begin, end, loud in (("amb:office", 1.5, 8.5, 1.3), ("amb:street", 11.0, 15.5, 1.3)):
        take = edit.takes[name]
        bed = take.sound(take.mark("sound") + FPS // 2, round((end - begin) * FPS))
        v4.place(mix, begin, bed, loud, 0.15)
    gains = {"hire": 1.2, "morning:3": 0.9, "suspect:3": 1.2, "wheel:3:fire": 1.4, "alley:3": 1.5,
             "promotion:0": 0.6, "chair": 0.5, "rush:1": 1.1}
    for item in edit.cuts:
        if "take" not in item or item.get("rate", 1.0) != 1.0:
            continue
        frames = round((item["end"] - item["start"]) * FPS)
        part = edit.takes[item["take"]].sound(edit.first(item), frames)
        v4.place(mix, item["start"], part, gains.get(item["take"], 0.8))
    wheel_ticks(edit, mix)
    v4.place(mix, 0.5, v4.thud(), 1.4)
    v4.place(mix, 0.3, v4.whoosh(0.2), 0.3)
    v4.place(mix, SHIFT - 0.35, v4.whoosh(0.35), 0.5)
    v4.place(mix, SHIFT, v4.thud(), 1.1)
    for at in (12.0, 12.5, 13.0):
        v4.place(mix, at - 0.08, v4.whoosh(0.1), 0.25)
    # the axe: the swing down, then the blow on the cut to black
    alley = edit.takes["alley:3"]
    v4.place(mix, 21.3, v4.whoosh(0.3, up=False), 0.6)
    v4.place(mix, blow, alley.sound(alley.mark("scene") + round(10.33 * FPS), round(0.25 * FPS)), 1.8, 0.005)
    v4.place(mix, blow, v4.thud(), 1.3, 0.005)
    mix[round((blow + 0.2) * rate):round(22.0 * rate)] = 0.0   # a breath of silence, then the name
    return mix * 0.9 / max(0.001, np.abs(mix).max())


# ---------------------------------------------------------------- commands

def preview():
    edit = Edit()
    columns = 2
    result = Image.new("RGB", (columns * 960, (len(edit.cuts) + columns - 1) // columns * 192), "black")
    draw = ImageDraw.Draw(result)
    for i, item in enumerate(edit.cuts):
        row, column = i // columns, i % columns
        for k, share in enumerate((0.1, 0.55, 0.95)):
            index = int((item["start"] + (item["end"] - item["start"]) * share) * FPS)
            result.paste(edit.picture(index).resize((320, 180), Image.LANCZOS), (column * 960 + k * 320, row * 192))
        draw.text((column * 960 + 3, row * 192 + 181), "%.2f-%.2f %s %s" % (
            item["start"], item["end"], item.get("take", "card" if item.get("card") else "black"),
            item.get("mark", "")), fill="yellow")
    path = OUT / "preview_v5.png"
    result.save(path)
    print(path)


def frames(times):
    edit = Edit()
    folder = OUT / "look_v5"
    folder.mkdir(exist_ok=True)
    for seconds in times:
        edit.picture(round(seconds * FPS)).save(folder / ("look_%05.2f.png" % seconds))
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
               "-i", str(SOUND), "-af", v4.loudness_filter(SOUND),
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
    folder = OUT / "check_v5"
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
    if args.command == "record":
        base.record(LANG, args.takes or TAKES)
    elif args.command == "preview":
        preview()
    elif args.command == "frames":
        frames([float(value) for value in args.takes])
    elif args.command == "edit":
        render()
    else:
        check()


if __name__ == "__main__":
    main()
