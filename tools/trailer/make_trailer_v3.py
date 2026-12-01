"""The third trailer, for the jam: the second one (make_trailer_v2.py) re-shot on the game as
submitted, with the Shark in place of lunch and the thief (10.5-13.0 s) and an end card that
says where to play. 31 seconds, English, every cut on a half second (120 beats a minute).
Writes build/trailer/clerk_trailer_v3.mp4 and touches no other video. Its takes go to
TAKES_ROOT (another disk: drive C is nearly full), so the takes of v2 stay as they were.

    python tools/trailer/make_trailer_v3.py record            # the takes it needs
    python tools/trailer/make_trailer_v3.py record shark:1    # some of them again
    python tools/trailer/make_trailer_v3.py preview           # frames of every cut on one sheet
    python tools/trailer/make_trailer_v3.py edit              # the video
    python tools/trailer/make_trailer_v3.py check             # frames every 0.5 s and loudness

Takes: director.gd. Words: texts.json. Music: funk_trailer() of music.py. Helpers:
make_trailer.py.
"""

import argparse
import json
import re
import subprocess
import sys
import wave

import numpy as np
from PIL import Image, ImageDraw

import os
from pathlib import Path

import make_trailer as base
import music

TAKES_ROOT = Path(os.environ.get("CLERK_TAKES", r"D:\clerk_trailer_v3_takes"))


def take_folder(lang, take):
    return TAKES_ROOT / lang / take.replace(":", "_")


base.take_folder = take_folder      # the helpers of make_trailer.py record and read here

LANG = "en"
FPS = base.FPS
SIZE = base.SIZE            # the game's picture, 640x360
BIG = (1920, 1080)
SECONDS = 31.0
OUT = base.OUT
VIDEO = OUT / "clerk_trailer_v3.mp4"
SOUND = OUT / "soundtrack_v3.wav"
LOUDNESS = -14.0            # LUFS
TAKES = ["hire", "floor:0", "game:0:sort", "promotion:0", "game:1:copier", "game:1:report", "shark:1",
         "game:2:meeting", "game:3:contract", "street:3", "shops:3", "alley:3", "morning:3", "suspect:3",
         "wheel:3", "chair", "amb:office", "amb:street"]

FULL = (0, 0, 640, 360)


def rect(cx, cy, width):
    """A 16:9 view of the game's picture around a point, kept inside it."""
    height = width * 9.0 / 16.0
    x = min(max(cx - width / 2.0, 0.0), 640.0 - width)
    y = min(max(cy - height / 2.0, 0.0), 360.0 - height)
    return (x, y, x + width, y + height)


def cut(start, end, take, mark, offset=0.0, view=(FULL, None), **more):
    """From "start" to "end" seconds of the trailer: the take from "offset" seconds after
    its mark; the camera moves from the first view to the second."""
    return dict(start=start, end=end, take=take, mark=mark, offset=offset, view=view, **more)


def push(cx, cy, width, closer=0.93):
    """A slow push towards a point."""
    return (rect(cx, cy, width), rect(cx, cy, width * closer))


def cut_list():
    face = push(320, 170, 430, 0.92)
    game = push(240, 187, 470, 0.96)     # the window of a mini-game, close
    return [
        # cold open
        cut(0.0, 1.0, "alley:3", "scene", 5.72, face, rate=0.85),
        cut(1.0, 1.3, "alley:3", "scene", 8.9, push(330, 170, 560, 0.9), shake=10),
        dict(start=1.3, end=1.5),
        # taken on
        cut(1.5, 3.0, "hire", "typing", 0.03, (FULL, rect(320, 176, 624)), stamp=2.5),
        # the basement
        cut(3.0, 5.5, "floor:0", "office", 10.8, (rect(232, 192, 460), rect(248, 192, 430)),
            caption="intern", plate_y=30),
        cut(5.5, 7.0, "game:0:sort", "done_sort", -1.5, game),
        # the career
        cut(7.0, 8.5, "promotion:0", "promotion", 0.7, push(320, 180, 640), title=True),
        cut(8.5, 9.5, "game:1:copier", "done_copier", -1.0, game),
        cut(9.5, 10.5, "game:1:report", "step_report", -0.65, game, which=7),
        # the Shark: Shift goes down, the office sinks into slow motion
        cut(10.5, 11.5, "shark:1", "shark", -0.35, push(320, 190, 560, 0.9), shake=8,
            caption="hold_shift", plate_y=30),
        cut(11.5, 13.0, "shark:1", "shark", 1.2, push(300, 190, 520, 0.94),
            caption="slow", plate_y=30),
        cut(13.0, 14.0, "game:2:meeting", "done_meeting", -1.74, game),
        cut(14.0, 15.0, "game:3:contract", "done_contract", -1.0, game),
        # the evening
        cut(15.0, 17.0, "street:3", "walk", 2.6, (rect(295, 192, 586), rect(345, 195, 560)),
            caption="evening", plate_y=322),
        cut(17.0, 17.5, "shops:3", "atelier", 1.3, inset=(13, 68, 408, 241)),
        cut(17.5, 18.0, "shops:3", "watch", 1.3, inset=(13, 68, 405, 241)),
        cut(18.0, 19.0, "shops:3", "cars", 0.5, inset=(28, 93, 244, 272)),
        # the alley
        cut(19.0, 20.0, "alley:3", "scene", 5.72, face, rate=0.85),
        cut(20.0, 21.0, "alley:3", "scene", 6.63, push(320, 170, 480, 0.92), rate=0.92),
        cut(21.0, 22.5, "alley:3", "scene", 8.72, push(330, 175, 600, 0.92), rate=0.98,
            caption="how_far", plate_y=327),
        dict(start=22.5, end=23.0, caption="how_far", plate_y=327, shake=14, same=True),
        # the morning
        cut(23.0, 24.5, "morning:3", "morning", 1.6, inset=(38, 143, 439, 167)),
        cut(24.5, 25.0, "suspect:3", "rise", 0.02, inset=(482, 0, 638, 40)),
        cut(25.0, 26.5, "wheel:3", "spin", 2.05, (rect(440, 178, 520), rect(500, 178, 400))),
        # the top
        cut(26.5, 28.0, "chair", "there", -0.55, (rect(236, 225, 430), rect(237, 252, 370))),
        dict(start=28.0, end=SECONDS, card=True, shake=12),
    ]


# ---------------------------------------------------------------- drawing

def sprite(name, frame=0, frames=1):
    with Image.open(base.ROOT / "assets" / "sprites" / (name + ".png")) as source:
        image = source.convert("RGBA")
    width = image.width // frames
    return image.crop((frame * width, 0, (frame + 1) * width, image.height))


def stamp(frame, now, moment):
    """The acceptance stamp of the game's own mini-game comes down on the form."""
    where = (236, 245)       # the middle of the print
    scale = 2
    if now >= moment:
        mark = sprite("activities/stamp_print", 0, 2)
        mark = mark.resize((mark.width * scale, mark.height * scale), Image.NEAREST)
        frame.alpha_composite(mark, (where[0] - mark.width // 2, where[1] - mark.height // 2))
    if moment - 0.25 <= now < moment + 0.3:
        tool = sprite("activities/stamp_tool")
        tool = tool.resize((tool.width * scale, tool.height * scale), Image.NEAREST)
        away = (moment - now) / 0.25 if now < moment else max(0.0, now - moment - 0.08) / 0.22
        lift = round(away * 90)
        frame.alpha_composite(tool, (where[0] - tool.width // 2, where[1] - tool.height + 10 - lift))


def inset(frame, box, share):
    """A piece of the screen alone, large, over the darkened rest: nothing beside it is cut
    in half. It comes a little closer while it is shown."""
    behind = Image.blend(frame.convert("RGB").resize(BIG, Image.NEAREST), Image.new("RGB", BIG, (7, 4, 14)), 0.95)
    piece = frame.convert("RGB").crop(box)
    scale = min(1760 / piece.width, 960 / piece.height) * (0.94 + 0.06 * share)
    size = (round(piece.width * scale), round(piece.height * scale))
    behind.paste(piece.resize(size, Image.NEAREST), ((BIG[0] - size[0]) // 2, (BIG[1] - size[1]) // 2))
    return behind


def centred(frame, words, y):
    frame.alpha_composite(words, ((SIZE[0] - words.width) // 2, y))


def promotion_title(frame, texts, at):
    share = base.ease(at / 0.18)
    name = base.text_picture(texts["position"], 8, base.GOLD)
    floor = base.text_picture(texts["floor_name"], 4, base.CYAN)
    centred(frame, name, 72 - round((1 - share) * 50))
    if at > 0.2:
        centred(frame, floor, 190)


def end_card(texts, at):
    frame = Image.new("RGBA", SIZE, (7, 4, 14, 255))
    logo = sprite("ui/logo_" + LANG)
    centred(frame, logo, 96)
    centred(frame, base.text_picture(texts["subtitle"], 2, base.CYAN), 196)
    if at >= 1.0:           # on the beat of 29.0
        share = base.ease((at - 1.0) / 0.15)
        words = base.text_picture(texts["play"], 3, base.GOLD)
        centred(frame, words, 232 + round((1 - share) * 12))
    if at >= 1.5:
        centred(frame, base.text_picture(texts["jam"], 2, base.CYAN), 282)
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

    def picture(self, index):
        """Frame "index" of the trailer, 1920x1080, scaled with nearest neighbour only."""
        now = index / FPS
        item = next(item for item in self.cuts if round(item["start"] * FPS) <= index < round(item["end"] * FPS))
        at = now - item["start"]
        length = item["end"] - item["start"]
        view = FULL
        if item.get("card"):
            frame = end_card(self.texts, at)
            view = rect(320, 180, 640 - 30 * min(1.0, at / length))
        elif "take" in item:
            source = self.first(item) + round(at * FPS * item.get("rate", 1.0))
            frame = self.takes[item["take"]].frame(source).convert("RGBA")
            if "stamp" in item:
                stamp(frame, now, item["stamp"])
            if item.get("title"):
                promotion_title(frame, self.texts, at)
            if "inset" in item:
                return self.finish(item, at, inset(frame, item["inset"], at / length), FULL)
            start, end = item["view"]
            end = end or start
            share = at / length
            view = tuple(a + (b - a) * share for a, b in zip(start, end))
        else:
            frame = Image.new("RGBA", SIZE, (0, 0, 0, 255))
        return self.finish(item, at, frame.convert("RGB").resize(BIG, Image.NEAREST, box=view), view)

    def finish(self, item, at, result, view):
        """What lies over the scaled picture: the shake, the caption and the flash."""
        now = item["start"] + at
        shake = item.get("shake", 0)
        if "stamp" in item and 0.0 <= now - item["stamp"] < 0.25:
            shake, since = 8, now - item["stamp"]
        else:
            since = at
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
            if key not in self.plates:
                plate = base.banner(self.texts[key])
                self.plates[key] = plate.resize((plate.width * 3, plate.height * 3), Image.NEAREST)
            plate = self.plates[key]
            x = (BIG[0] - plate.width) // 2
            if not item.get("same"):
                x = round(-plate.width + (x + plate.width) * base.ease(at / 0.15))
            result.paste(plate, (x + offset[0], item["plate_y"] * 3 + offset[1]), plate)
        if item["start"] in (7.0, 15.0, 28.0) and at < 0.12:      # the three turns of the story
            result = Image.blend(result, Image.new("RGB", BIG, (255, 245, 250)), 0.8 * (1 - at / 0.12))
        return result


# ---------------------------------------------------------------- sound

def thud():
    """The stamp: the game has no sound of its own for this one."""
    t = music._time(0.3)
    body = np.sin(2 * np.pi * (70 * t + 60 * (1 - np.exp(-t * 40)) / 40)) * np.exp(-t * 18)
    paper = music._filter(music.noise(0.3), [500, 3500], "band") * np.exp(-t * 55)
    return np.repeat((body + paper * 0.9)[:, None], 2, axis=1)


def place(mix, at, part, gain=1.0, fade=0.01):
    start = round(at * music.RATE)
    part = part[:max(0, len(mix) - start)] * gain
    ramp = min(len(part) // 2, max(1, round(fade * music.RATE)))
    if ramp > 0:
        part = part.copy()
        part[:ramp] *= np.linspace(0.0, 1.0, ramp)[:, None]
        part[-ramp:] *= np.linspace(1.0, 0.0, ramp)[:, None]
    mix[start:start + len(part)] += part


def soundtrack(edit):
    mix = np.zeros((round(SECONDS * music.RATE), 2))
    score = music.funk_trailer()
    mix[:len(score)] += score[:len(mix)] * 0.75
    # beds: the office under the routine, the Friday street under the evening, nothing after
    for name, begin, end, loud in (("amb:office", 3.0, 15.0, 1.5), ("amb:street", 15.0, 19.0, 1.4)):
        take = edit.takes[name]
        bed = take.sound(take.mark("sound") + FPS // 2, round((end - begin) * FPS))
        place(mix, begin, bed, loud, 0.15)
    # the sounds of the shots themselves
    gains = {"hire": 1.3, "morning:3": 0.9, "suspect:3": 1.0, "wheel:3": 1.2, "alley:3": 1.1,
             "promotion:0": 0.6, "chair": 0.5}
    for item in edit.cuts:
        if "take" not in item or item["start"] < 1.3:
            continue
        frames = round((item["end"] - item["start"]) * FPS)
        part = edit.takes[item["take"]].sound(edit.first(item), frames)
        place(mix, item["start"], part, gains.get(item["take"], 0.6))
    alley = edit.takes["alley:3"]
    scene = alley.mark("scene")
    # cold open: a breath and the swing of the axe
    place(mix, 0.0, alley.sound(scene + round(5.72 * FPS), FPS), 0.7)
    place(mix, 1.0, alley.sound(scene + round(10.18 * FPS), round(0.3 * FPS)), 1.1)
    # the blow: heard, not seen
    place(mix, 22.4, alley.sound(scene + round(10.2 * FPS), round(0.6 * FPS)), 1.7)
    place(mix, 2.5, thud(), 0.9)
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
    result = Image.new("RGB", (3 * 320 * 2, (len(edit.cuts) + 1) // 2 * 192), "black")
    draw = ImageDraw.Draw(result)
    for i, item in enumerate(edit.cuts):
        row, column = i // 2, i % 2
        for k, share in enumerate((0.15, 0.6, 0.97)):
            index = int((item["start"] + (item["end"] - item["start"]) * share) * FPS)
            result.paste(edit.picture(index).resize((320, 180), Image.LANCZOS), (column * 960 + k * 320, row * 192))
        draw.text((column * 960 + 3, row * 192 + 181), "%.1f-%.1f %s %s" % (
            item["start"], item["end"], item.get("take", ""), item.get("mark", "")), fill="yellow")
    path = OUT / "preview_v3.png"
    result.save(path)
    print(path)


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
    """Frames of the finished video every half second, and what its sound measures."""
    folder = OUT / "check_v3"
    folder.mkdir(exist_ok=True)
    for old in folder.glob("*.png"):
        old.unlink()
    subprocess.run([base.ffmpeg(), "-loglevel", "error", "-i", str(VIDEO), "-vf",
                    "select='not(mod(n\\,%d))'" % (FPS // 2), "-fps_mode", "vfr", str(folder / "f%03d.png")],
                   check=True)
    frames = sorted(folder.glob("f*.png"))
    for number in range((len(frames) + 15) // 16):
        sheet = Image.new("RGB", (4 * 480, 4 * 286), (60, 0, 60))
        draw = ImageDraw.Draw(sheet)
        for i, path in enumerate(frames[number * 16:number * 16 + 16]):
            at = (i % 4 * 480, i // 4 * 286)
            with Image.open(path) as image:
                sheet.paste(image.convert("RGB").resize((480, 270), Image.LANCZOS), at)
                bright = np.asarray(image.convert("L")).max()
            seconds = (number * 16 + i) * 0.5
            draw.text((at[0] + 4, at[1] + 272), "%.1f s%s" % (seconds, "  EMPTY" if bright < 30 else ""), fill="yellow")
        sheet.save(folder / ("sheet%d.png" % (number + 1)))
    print(len(frames), "frames in", folder)
    run = subprocess.run([base.ffmpeg(), "-hide_banner", "-i", str(VIDEO), "-af", "ebur128=peak=true", "-vn",
                          "-f", "null", "-"], capture_output=True)
    log = run.stderr.decode("utf-8", "replace")
    print("\n".join(line for line in log.splitlines() if "Duration" in line))
    print(log[log.rindex("Summary:"):])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["record", "preview", "edit", "check"])
    parser.add_argument("takes", nargs="*")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()
    if args.command == "record":
        base.record(LANG, args.takes or TAKES)
    elif args.command == "preview":
        preview()
    elif args.command == "edit":
        render()
    else:
        check()


if __name__ == "__main__":
    main()
