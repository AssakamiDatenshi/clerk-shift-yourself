"""The sixth trailer: the fifth (make_trailer_v5.py) at the calmer pace of the third. 36.9
seconds, English. Every part has time to be read: no shot under a second, every caption up for
at least a second and a half, soft dissolves between the parts, only two bursts of light (the
stamp and the Shift). Longer pieces of play instead of slow motion or held frames.

The score has two grids of 120 bpm: the first from 0 s, the second from the Shift (13.9 s),
with a lull before the Shift and another before the axe.

Takes: the folder of v4 and v5 (D:/clerk_trailer_v4_takes). Writes
build/trailer/clerk_trailer_v6.mp4 and touches no other video.

    python tools/trailer/make_trailer_v6.py preview
    python tools/trailer/make_trailer_v6.py frames 1.6 14.0
    python tools/trailer/make_trailer_v6.py edit
    python tools/trailer/make_trailer_v6.py check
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
import make_trailer_v5 as v5
import music

LANG = "en"
FPS = base.FPS
BIG = v4.BIG
SECONDS = 36.9
OUT = base.OUT
VIDEO = OUT / "clerk_trailer_v6.mp4"
SOUND = OUT / "soundtrack_v6.wav"
NIGHT = v4.NIGHT
FLOOR, GAME = v5.FLOOR, v5.GAME
SHIFT = 13.9               # the press; the second grid of the score starts here
STAMP = 1.5
BLOW = 33.4                # the axe comes down: cut to black
CARD = 33.9
DISSOLVE = 0.2             # seconds of a soft cut
ANNOUNCEMENT = (37, 143, 450, 166)   # the red line of the morning board, game pixels


def cut(start, end, take, mark, offset=0.0, scale=3, at=(320, 180), to=None, soft=True, **more):
    return v4.cut(start, end, take, mark, offset, scale, at, to, soft=soft, **more)


def cut_list():
    return [
        # 1. the form, typed and stamped (3 s)
        cut(0.0, 3.0, "hire", "typing", -0.5, stamp=STAMP, soft=False),
        # 2. the basement archive (3.5 s)
        cut(3.0, 5.0, "floor:0", "office", 12.2, **FLOOR, caption="intern"),
        cut(5.0, 6.5, "floor:0", "office", 16.1, **FLOOR, caption="intern", same=True),
        # 3. the new floor (1 s)
        cut(6.5, 7.5, "promotion:0", "promotion", 0.9, scale=3, title=True),
        # 4. three mini-games, each to its tick (1.8 s)
        cut(7.5, 9.3, "game:0:sort", "done_sort", -1.82, **GAME),
        cut(9.3, 11.1, "game:1:copier", "done_copier", -2.05, **GAME),
        cut(11.1, 12.9, "game:2:meeting", "done_meeting", -1.9, **GAME),
        # 5. the Shift: a second of the rush as it is, three of the Shark
        cut(12.9, SHIFT, "rush:1", "shark", -1.0, **FLOOR),
        cut(SHIFT, 15.4, "rush:1", "shark", 0.0, **FLOOR, caption="hold_shift", soft=False, punch=True),
        cut(15.4, 16.9, "rush:1", "shark", 1.5, **FLOOR, caption="slow", soft=False),
        # 6. the evening street (2 s)
        cut(16.9, 18.9, "street:3", "walk", 2.6, scale=4, at=(290, 200), to=(330, 200), caption="evening"),
        # 7. the suit, the watch, the car (1 s each)
        cut(18.9, 19.9, "shops:3", "atelier", 1.0, pane=v5.ON_YOU, caption="status_short"),
        cut(19.9, 20.9, "shops:3", "watch", 1.0, pane=v5.IN_WINDOW, caption="status_short", same=True),
        cut(20.9, 21.9, "shops:3", "cars", 0.3, pane=v5.SHOWROOM, caption="status_short", same=True),
        # 8. the higher floors (2 s)
        cut(21.9, 22.9, "walk:3", "walk", 0.3, **FLOOR, caption="climb"),
        cut(22.9, 23.9, "walk:4", "walk", 0.3, **FLOOR, caption="climb", same=True),
        # 9. the announcement, large (2 s)
        cut(23.9, 25.9, "morning:3", "morning", 1.2, line=ANNOUNCEMENT),
        # 10. suspicion (1.5 s)
        cut(25.9, 27.4, "suspect:3", "rise", -0.3, bar=v5.SUSPICION, caption="suspect"),
        # 11. the red chair (1.5 s)
        cut(27.4, 28.9, "chair", "there", -1.0, scale=4, at=(236, 225), to=(236, 245), caption="red_chair"),
        # 12. the wheel: fast, slower, stopped on the dismissal and held there (2.5 s)
        cut(28.9, 29.7, "wheel:3:fire", "spin", 0.3, wheel=True, rate=2.75),
        cut(29.7, 30.7, "wheel:3:fire", "spin", 2.5, wheel=True, rate=1.5, soft=False),
        cut(30.7, 31.4, "wheel:3:fire", "stop", 0.0, wheel=True, soft=False),
        # 13. the axe is raised; the shadows; the blow (2 s)
        cut(31.4, 32.4, "alley:3", "scene", 7.95, scale=3),
        cut(32.4, BLOW, "alley:3", "scene", 9.33, scale=3, soft=False),
        dict(start=BLOW, end=CARD, black=True),
        # 14. the name (3 s)
        dict(start=CARD, end=SECONDS, card=True, shake=6),
    ]


# ---------------------------------------------------------------- pictures

def line_alone(frame, box, share=0.0):
    """The red line of the morning board four times, over the dimmed morning drifting by."""
    piece = frame.crop(box)
    big = piece.resize((piece.width * 4, piece.height * 4), Image.NEAREST)
    # the morning drifts slowly under the line, so that the shot never stands still
    behind = v4.scaled_view(frame, 4, (250 + 140 * share, 175))
    result = Image.blend(Image.new("RGB", BIG, NIGHT), behind, 0.3)
    middle = (box[1] + box[3]) / 2 * 4 - (175 * 4 - BIG[1] / 2)   # right over the same line below
    left, top = (BIG[0] - big.width) // 2, round(middle - big.height / 2)
    # the line goes on to both edges of the frame, as it does in the game
    for x in range(left - 4, -4, -4):
        result.paste(big.crop((0, 0, 4, big.height)), (x, top))
    for x in range(left + big.width, BIG[0], 4):
        result.paste(big.crop((big.width - 4, 0, big.width, big.height)), (x, top))
    result.paste(big, (left, top))
    return result


class Edit(v5.Edit):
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
            last = first + round((item["end"] - item["start"] + DISSOLVE) * FPS * item.get("rate", 1.0))
            if first < 0 or last > take.count:
                print("WARNING %s %s%+.2f: frames %d..%d of %d" %
                      (item["take"], item["mark"], item["offset"], first, last, take.count))

    def render(self, item, now):
        """The item as it looks at "now" (which may run a little past its end, for a dissolve)."""
        at = now - item["start"]
        share = min(1.0, at / (item["end"] - item["start"]))
        if item.get("black"):
            return Image.new("RGB", BIG, (0, 0, 0))
        if item.get("card"):
            return self.finish(item, at, v4.scaled_view(v4.end_card(self.texts, at).convert("RGB"), 3, (320, 180)))
        source = self.first(item) + round(at * FPS * item.get("rate", 1.0))
        frame = self.takes[item["take"]].frame(source).convert("RGBA")
        if "stamp" in item:
            v5.stamp(frame, now, item["stamp"], self.texts)
        if item.get("title"):
            v5.floor_title(frame, self.texts, at)
        frame = frame.convert("RGB")
        if "pane" in item:
            result = v5.pane(frame.crop(item["pane"]), at)
        elif "bar" in item:
            result = v5.bar_alone(frame, item["bar"])
        elif "line" in item:
            result = line_alone(frame, item["line"], share)
        elif item.get("wheel"):
            result = v4.wheel_alone(frame)
        else:
            centre = tuple(a + (b - a) * share for a, b in zip(item["at"], item["to"]))
            scale = item["scale"]
            if item.get("punch") and at < 0.2:     # the camera is pushed in by the Shift
                scale = 5
            if "stamp" in item and now >= item["stamp"]:
                # the stamp pushes the camera onto the form, which then drifts slowly
                scale = 5
                after = (now - item["stamp"]) / (item["end"] - item["stamp"])
                centre = (214 + 16 * after, 156)
            result = v4.scaled_view(frame, scale, centre)
        return self.finish(item, at, result)

    def picture(self, index):
        now = index / FPS
        number = next(i for i, item in enumerate(self.cuts)
                      if round(item["start"] * FPS) <= index < round(item["end"] * FPS))
        item = self.cuts[number]
        result = self.render(item, now)
        at = now - item["start"]
        if item.get("soft") and number > 0 and at < DISSOLVE:
            before = self.render(self.cuts[number - 1], now)
            result = Image.blend(before, result, base.ease(at / DISSOLVE))
        since = now - SHIFT
        if 0.0 <= since < 0.3:
            # the colour of the Shark bursts over the frame and fades
            result = Image.blend(result, Image.new("RGB", BIG, (255, 52, 170)), 0.45 * (1 - since / 0.3))
        return result

    def finish(self, item, at, result):
        """The shake and the caption; the only flash is the stamp's."""
        now = item["start"] + at
        shake, since = item.get("shake", 0), at
        if "stamp" in item and now >= item["stamp"]:
            shake, since = 8, now - item["stamp"]
        if item.get("punch"):
            shake = 10
        offset = (0, 0)
        if shake and 0 <= since < 0.3:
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
            if not item.get("same"):
                x = round(-plate.width + (x + plate.width) * base.ease(at / 0.2))
            result.paste(plate, (x + offset[0], 54 + offset[1]), plate)
        if "stamp" in item and 0.0 <= now - item["stamp"] < 0.12:
            result = Image.blend(result, Image.new("RGB", BIG, (255, 245, 250)), 0.45 * (1 - (now - item["stamp"]) / 0.12))
        return result


# ---------------------------------------------------------------- sound

def groove(mix, first, last, grade_of, roots=v4.ROOTS):
    """The funk from beat "first" to "last" of a mix, as busy as grade_of(beat) says."""
    stab = lambda at, notes, gain, length: mix.add(
        at, music.chord(notes, length, cutoff=4500, voices=(-.15, .15)), gain, -0.2, hall=0.4)
    for beat in range(first, last):
        bar, step_of_bar = divmod(beat, 4)
        root, notes = roots[bar % 4]
        grade = grade_of(beat)
        if grade < 0:
            continue
        for step, up, length in v4.FUNK:
            if step_of_bar <= step < step_of_bar + 1:
                mix.add(beat + step - step_of_bar, music.slap(root + up, length), 0.6 if grade else 0.45)
        hats = 2 if grade < 2 else 4
        for i in range(hats):
            mix.add(beat + i / hats, music.hat(), 0.18 if i % 2 else 0.1, 0.3)
        if grade == 0:
            continue
        mix.kick(beat, music.kick(0.8), 0.75)
        if step_of_bar in (1, 3):
            mix.add(beat, music.snare(), 0.3 if grade == 1 else 0.45, hall=0.25)
            if grade > 1:
                mix.add(beat, music.clap(), 0.4, hall=0.2)
        if grade > 1:
            stab(beat + 0.5, notes, 0.35, 0.12)
            if step_of_bar == 2:
                mix.kick(beat + 0.75, music.kick(0.8), 0.55)
    return stab


def score():
    """Two pieces of the funk on two grids: the work (0-13.4 s) and, from the Shift, the
    evening, the dark and the name."""
    rate = music.RATE
    total = np.zeros((round(SECONDS * rate), 2))
    # the work: quiet under the form, busier in the basement and the mini-games
    first = music.Mix(120, 13.4)
    stab = groove(first, 0, 26, lambda beat: 0 if beat < 6 else 1 if beat < 15 else 2)
    first.kick(3, music.boom(), 0.8)                       # the stamp
    first.add(3, music.crash(), 0.25, hall=0.5)
    stab(3, [52, 64, 67, 71, 76], 0.7, 0.45)
    first.add(13, music.crash(), 0.22, hall=0.4)           # the new floor
    stab(13, [60, 64, 67, 72], 0.65, 0.5)
    part = first.result(0.9)
    fade = round(0.5 * rate)                               # it thins out before the Shift
    part[-fade:] *= np.linspace(1.0, 0.0, fade)[:, None]
    total[:len(part)] += part
    # the lull before the Shift: a low note and a rising breath
    lull = music.Mix(120, 1.5)
    lull.add(0, music.chord([40, 47], 1.2, cutoff=500, attack=0.3), 0.4, hall=0.5)
    lull.add(0.4, music.riser(0.8), 0.35, hall=0.3)
    v4.place(total, 12.9, lull.result(0.6)[:round(1.0 * rate)], 0.6, 0.1)
    # from the Shift on
    second = music.Mix(120, SECONDS - SHIFT)
    def grade(beat):
        return 3 if beat < 20 else -1           # the groove stops where the dark begins (23.9 s)
    stab = groove(second, 0, 20, grade)
    second.kick(0, music.boom(), 1.0)
    second.add(0, music.crash(), 0.3, hall=0.6)
    second.add(6, music.crash(), 0.3, hall=0.4)             # the evening (16.9 s)
    for step, note, length in ((0, 76, .5), (.75, 79, .25), (1.5, 83, .5), (2.5, 81, .25), (3, 79, .75),
                               (4, 76, .5), (4.75, 79, .25), (5.5, 86, .5), (6.5, 83, 1.4)):
        second.add(6 + step, music.synth(note, length * second.beat, cutoff=5000, decay=1.5), 0.26, 0.2, hall=0.4)
    for beat in (10, 12, 14):                               # the three windows
        stab(beat, [64, 67, 71, 76], 0.45, 0.2)
    for i in range(8):                                      # the fill into the dark
        second.add(18 + i * 0.25, music.tom(52 - i, 0.25), 0.18 + i * 0.035, hall=0.2)
    # 23.9 s: the dark - a low chord and a bare pulse; the wheel rises
    second.kick(20, music.boom(), 0.7)
    second.add(20, music.chord([40, 41, 47], 4.0, cutoff=500, attack=0.1), 0.5, hall=0.5)
    for beat in range(20, 30):
        second.add(beat, music.slap(28, .3), 0.45, hall=0.3)
        second.add(beat + 0.5, music.hat(), 0.1, 0.3)
    second.add(24, music.chord([40, 41, 46], 3.0, cutoff=450, attack=0.1), 0.42, hall=0.5)
    second.add(30, music.riser(3.6), 0.45, hall=0.3)        # the wheel, up to its stop (30.7 s)
    # 31.4 s: the axe, over a held low note
    second.add(35, music.chord([28, 35, 40], 2.0, cutoff=380, attack=0.15), 0.5, hall=0.5)
    # 33.9 s: the name, 34.4 s: where to play
    second.kick(40, music.boom(), 1.0)
    second.add(40, music.crash(), 0.36, hall=0.6)
    stab(40, [40, 52, 64, 67, 71], 0.8, 0.7)
    second.add(40, music.slap(28, 0.6), 0.7)
    second.kick(41, music.kick(1.5), 0.85)
    stab(41, [52, 64, 71, 74, 79], 0.8, 1.4)
    part = second.result(0.9)
    start = round(SHIFT * rate)
    total[start:start + len(part)] += part[:len(total) - start]
    return total


def soundtrack(edit):
    rate = music.RATE
    mix = np.zeros((round(SECONDS * rate), 2))
    samples = score()
    # 13.9-16.9 s: the groove sinks with the office (the music of the evening, slowed)
    samples[round(SHIFT * rate):round(16.9 * rate)] = v4.slowed(samples, 16.9, 19.9, 0.55) * 1.2
    # the lull before the axe: the wheel's last ring, then nearly nothing
    samples[round(30.75 * rate):round(31.4 * rate)] *= np.linspace(1.0, 0.15, round(31.4 * rate) - round(30.75 * rate))[:, None]
    fade = round(0.04 * rate)
    samples[round(BLOW * rate) - fade:round(BLOW * rate)] *= np.linspace(1.0, 0.0, fade)[:, None]
    samples[round(BLOW * rate):round(CARD * rate)] = 0.0
    mix += samples * 0.75
    for name, begin, end, loud in (("amb:office", 3.0, 13.9, 1.2), ("amb:street", 16.9, 21.9, 1.2)):
        take = edit.takes[name]
        bed = take.sound(take.mark("sound") + FPS // 2, round((end - begin) * FPS))
        v4.place(mix, begin, bed, loud, 0.3)
    gains = {"hire": 1.2, "morning:3": 0.9, "suspect:3": 1.2, "wheel:3:fire": 1.4, "alley:3": 1.4,
             "promotion:0": 0.6, "chair": 0.5, "rush:1": 1.1}
    for item in edit.cuts:
        if "take" not in item or item.get("rate", 1.0) != 1.0:
            continue
        frames = round((item["end"] - item["start"]) * FPS)
        part = edit.takes[item["take"]].sound(edit.first(item), frames)
        v4.place(mix, item["start"], part, gains.get(item["take"], 0.8), 0.05)
    v5.wheel_ticks(edit, mix)
    v4.place(mix, STAMP, v4.thud(), 1.3)
    v4.place(mix, STAMP - 0.2, v4.whoosh(0.2), 0.3)
    v4.place(mix, SHIFT - 0.35, v4.whoosh(0.35), 0.45)
    v4.place(mix, SHIFT, v4.thud(), 1.1)
    alley = edit.takes["alley:3"]
    v4.place(mix, BLOW - 0.12, v4.whoosh(0.25, up=False), 0.6)
    v4.place(mix, BLOW, alley.sound(alley.mark("scene") + round(10.33 * FPS), round(0.3 * FPS)), 1.8, 0.005)
    v4.place(mix, BLOW, v4.thud(), 1.3, 0.005)
    mix[round((BLOW + 0.25) * rate):round(CARD * rate)] = 0.0    # a breath of silence, then the name
    return mix * 0.9 / max(0.001, np.abs(mix).max())


# ---------------------------------------------------------------- commands

def preview():
    edit = Edit()
    columns = 2
    result = Image.new("RGB", (columns * 960, (len(edit.cuts) + columns - 1) // columns * 192), "black")
    draw = ImageDraw.Draw(result)
    for i, item in enumerate(edit.cuts):
        row, column = i // columns, i % columns
        for k, share in enumerate((0.15, 0.55, 0.95)):
            index = int((item["start"] + (item["end"] - item["start"]) * share) * FPS)
            result.paste(edit.picture(index).resize((320, 180), Image.LANCZOS), (column * 960 + k * 320, row * 192))
        draw.text((column * 960 + 3, row * 192 + 181), "%.2f-%.2f %s %s" % (
            item["start"], item["end"], item.get("take", "card" if item.get("card") else "black"),
            item.get("mark", "")), fill="yellow")
    path = OUT / "preview_v6.png"
    result.save(path)
    print(path)


def frames(times):
    edit = Edit()
    folder = OUT / "look_v6"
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
    """Two frames a second on sheets, with the cut each one belongs to; a frame that does not
    change for a whole second is marked FROZEN, a dark one EMPTY; and the loudness."""
    folder = OUT / "check_v6"
    folder.mkdir(exist_ok=True)
    for old in folder.glob("*.png"):
        old.unlink()
    subprocess.run([base.ffmpeg(), "-loglevel", "error", "-i", str(VIDEO), "-vf",
                    "select='not(mod(n\\,%d))'" % (FPS // 2), "-fps_mode", "vfr", str(folder / "f%03d.png")],
                   check=True)
    cuts = cut_list()
    shots = sorted(folder.glob("f*.png"))
    pictures = [np.asarray(Image.open(path).convert("L").resize((480, 270))).astype(int) for path in shots]
    for number in range((len(shots) + 11) // 12):
        sheet = Image.new("RGB", (3 * 640, 4 * 376), (60, 0, 60))
        draw = ImageDraw.Draw(sheet)
        for i, path in enumerate(shots[number * 12:number * 12 + 12]):
            k = number * 12 + i
            at = (i % 3 * 640, i // 3 * 376)
            with Image.open(path) as image:
                sheet.paste(image.convert("RGB").resize((640, 360), Image.LANCZOS), at)
            seconds = k * 0.5
            item = next((c for c in cuts if c["start"] <= seconds < c["end"]), {})
            notes = []
            if pictures[k].max() < 30 and not item.get("black"):
                notes.append("EMPTY")
            if 2 <= k and np.abs(pictures[k] - pictures[k - 2]).mean() < 0.4 and not item.get("card"):
                notes.append("FROZEN")
            draw.text((at[0] + 4, at[1] + 362), "%.1f s  %s %s  %s" % (
                seconds, item.get("take", "card" if item.get("card") else "black"), item.get("mark", ""),
                " ".join(notes)), fill="yellow")
        sheet.save(folder / ("sheet%d.png" % (number + 1)))
    print(len(shots), "frames in", folder)
    for item in cuts:
        print("%5.2f-%5.2f  %.2f s  %s %s" % (item["start"], item["end"], item["end"] - item["start"],
                                             item.get("take", "card" if item.get("card") else "black"),
                                             item.get("caption", "")))
    run = subprocess.run([base.ffmpeg(), "-hide_banner", "-i", str(VIDEO), "-af", "ebur128=peak=true", "-vn",
                          "-f", "null", "-"], capture_output=True)
    log = run.stderr.decode("utf-8", "replace")
    print("\n".join(line for line in log.splitlines() if "Duration" in line))
    print(log[log.rindex("Summary:"):])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["preview", "frames", "edit", "check"])
    parser.add_argument("takes", nargs="*")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    if args.command == "preview":
        preview()
    elif args.command == "frames":
        frames([float(value) for value in args.takes])
    elif args.command == "edit":
        render()
    else:
        check()


if __name__ == "__main__":
    main()
