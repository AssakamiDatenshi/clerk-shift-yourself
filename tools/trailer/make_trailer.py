"""Makes the release trailer from the game itself.

    python tools/trailer/make_trailer.py record            # all takes (Godot Movie Maker)
    python tools/trailer/make_trailer.py record game:1:report alley:1
    python tools/trailer/make_trailer.py sheet floor:0     # contact sheet of a take
    python tools/trailer/make_trailer.py edit --music NAME # build/trailer/clerk_trailer_ru.mp4
    ... --lang en                                          # the English version

Takes: tools/trailer/director.gd. Words: tools/trailer/texts.json. Scores: music.py.
Needs Python with numpy, scipy, Pillow and imageio-ffmpeg (or ffmpeg on PATH).
Godot: the environment variable GODOT, otherwise the path below.
"""

import argparse
import ctypes
import json
import os
import re
import shutil
import subprocess
import sys
import time
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import music

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
OUT = ROOT / "build" / "trailer"
GODOT = os.environ.get("GODOT", r"C:\Users\artur\Desktop\Pixel CLAY\godot\Godot_v4.7.2-stable_win64_console.exe")
FPS = 60
SIZE = (640, 360)
SCALE = 3                    # 1920x1080
SAMPLES = music.RATE // FPS  # audio samples of one frame
BIG = (1920, 1080)
GAME_SOUND = 0.3             # the sounds of the game under the music
NEEDED_MB = 1500             # free commit memory before a take starts

TAKES = ["hire", "floor:0", "floor:1", "game:0:sort", "game:0:archive", "game:1:report",
         "game:2:meeting", "game:3:contract", "lunch:1", "thief:1", "promotion:0", "commute:2", "commute:4",
         "street:3", "shops:3", "alley:1", "morning:1", "wheel:2", "chair"]


# ---------------------------------------------------------------- recording

def free_commit_mb():
    """Memory Windows can still promise to a program; Godot fails to save frames without it."""
    if os.name != "nt":
        return NEEDED_MB

    class Status(ctypes.Structure):
        _fields_ = [("length", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [
            (name, ctypes.c_ulonglong) for name in
            ("phys", "free_phys", "page", "free_page", "virtual", "free_virtual", "extended")]

    status = Status()
    status.length = ctypes.sizeof(status)
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status))
    return status.free_page // (1024 * 1024)


def wait_for_memory(limit_seconds=900):
    since = time.time()
    while free_commit_mb() < NEEDED_MB:
        if time.time() - since > limit_seconds:
            sys.exit("Not enough free memory (%d MB, %d needed). Close some programs." %
                     (free_commit_mb(), NEEDED_MB))
        time.sleep(10)


def take_folder(lang, take):
    return OUT / "takes" / lang / take.replace(":", "_")


def record(lang, takes):
    failed = []
    for take in takes:
        folder = take_folder(lang, take)
        for attempt in (1, 2, 3):
            wait_for_memory()
            shutil.rmtree(folder, ignore_errors=True)
            folder.mkdir(parents=True)
            command = [GODOT, "--path", str(ROOT), "res://tools/trailer/director.tscn",
                       "--write-movie", (folder / "f.png").as_posix(), "--fixed-fps", str(FPS),
                       "--quit-after", "20000", "--", take, folder.as_posix(), lang]
            began = time.time()
            run = subprocess.run(command, capture_output=True, timeout=1200)
            log = (run.stdout + run.stderr).decode("utf-8", "replace")
            (folder / "log.txt").write_text(log, encoding="utf-8")
            good = run.returncode == 0 and (folder / "marks.json").exists() and "SCRIPT ERROR" not in log \
                and 'Parameter "mem' not in log and "convert Image to PNG" not in log
            frames = len(list(folder.glob("f*.png")))
            # a minimized window is not redrawn and the movie repeats the last picture
            drawn = re.search(r"^(\d+) frames at", log, re.MULTILINE)
            drawn = int(drawn.group(1)) if drawn else 0
            if drawn < frames - 2:
                good = False
                print("only %d of %d frames were drawn: keep the game window open" % (drawn, frames))
            print("%-16s attempt %d: %s, %d frames, %.0f s" %
                  (take, attempt, "ok" if good else "FAILED", frames, time.time() - began), flush=True)
            if good:
                break
            print("\n".join(line for line in log.splitlines() if "ERROR" in line or "FAIL" in line)[:1500])
        else:
            failed.append(take)
    if failed:
        sys.exit("Failed takes: " + " ".join(failed))


# ---------------------------------------------------------------- looking at takes

class Take:
    def __init__(self, lang, name):
        self.folder = take_folder(lang, name)
        self.marks = json.loads((self.folder / "marks.json").read_text(encoding="utf-8"))
        self.count = len(list(self.folder.glob("f*.png")))
        self._sound = None

    def mark(self, name, which=0):
        found = [frame for mark, frame in self.marks if mark == name]
        if len(found) <= which:
            raise KeyError("%s: no mark %r, has %s" % (self.folder.name, name, self.marks))
        return found[which]

    def frame(self, index):
        index = max(0, min(self.count - 1, index))
        with Image.open(self.folder / ("f%08d.png" % index)) as image:
            return image.convert("RGB")

    def sound(self, start, frames):
        if self._sound is None:
            with wave.open(str(self.folder / "f.wav")) as source:
                kind = {2: np.int16, 4: np.int32}[source.getsampwidth()]
                raw = np.frombuffer(source.readframes(source.getnframes()), dtype=kind)
                self._sound = raw.reshape(-1, source.getnchannels())[:, :2] / float(np.iinfo(kind).max)
        part = self._sound[max(0, start) * SAMPLES:max(0, start + frames) * SAMPLES]
        result = np.zeros((frames * SAMPLES, 2))
        result[:len(part)] = part
        return result


def sheet(lang, name, every):
    take = Take(lang, name)
    picked = list(range(0, take.count, every))
    columns = 5
    result = Image.new("RGB", (columns * 320, ((len(picked) + columns - 1) // columns) * 192), "black")
    draw = ImageDraw.Draw(result)
    for i, index in enumerate(picked):
        at = (i % columns * 320, i // columns * 192)
        result.paste(take.frame(index).resize((320, 180), Image.LANCZOS), at)
        here = [mark for mark, frame in take.marks if index <= frame < index + every]
        draw.text((at[0] + 3, at[1] + 181), "%d  %s" % (index, " ".join(here)), fill="yellow")
    path = OUT / ("sheet_%s.png" % name.replace(":", "_"))
    result.save(path)
    print(path, take.count, take.marks)


# ---------------------------------------------------------------- the words

def pixel_font():
    """The game's own font: char -> (top row, rows)."""
    glyphs, aliases = {}, []
    for line in (ROOT / "assets" / "fonts" / "pixel_font.txt").read_text(encoding="utf-8").splitlines():
        if not line or line.startswith(";;"):
            continue
        parts = line.split()
        if parts[0] == "alias":
            aliases.append((parts[1], parts[2]))
        else:
            glyphs[parts[0][0]] = (int(parts[1]), parts[2].split(","))
    for new, old in aliases:
        glyphs[new[0]] = glyphs[old[0]]
    return glyphs


FONT = pixel_font()


def text_picture(text, scale, colour):
    """Text with a dark outline, "scale" screen pixels to a pixel of the font."""
    missing = sorted({char for char in text if char != " " and char not in FONT})
    if missing:
        sys.exit("The pixel font lacks: %s" % " ".join(missing))
    width = sum(4 if char == " " else max(len(row) for row in FONT[char][1]) + 1 for char in text)
    mask = Image.new("L", (width + 2, 13), 0)
    x = 1
    for char in text:
        if char == " ":
            x += 4
            continue
        top, rows = FONT[char]
        for y, row in enumerate(rows):
            for i, bit in enumerate(row):
                if bit == "#":
                    mask.putpixel((x + i, 1 + top + y), 255)
        x += max(len(row) for row in rows) + 1
    grown = Image.new("L", mask.size, 0)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            grown.paste(255, (dx, dy), mask)
    result = Image.new("RGBA", mask.size, (0, 0, 0, 0))
    result.paste((7, 4, 14, 255), (0, 0), grown)
    result.paste(colour + (255,), (0, 0), mask)
    return result.resize((result.width * scale, result.height * scale), Image.NEAREST)


GOLD = (255, 228, 92)
CYAN = (143, 232, 255)
WHITE = (241, 238, 230)
PINK = (255, 62, 165)


def banner(text, colour=GOLD):
    """A caption on its plate: dark body, neon edges and the three stripes of the eighties."""
    words = text_picture(text, 2, colour)
    result = Image.new("RGBA", (words.width + 68, words.height + 8), (0, 0, 0, 0))
    draw = ImageDraw.Draw(result)
    w, h = result.size
    draw.rectangle((2, 0, w - 3, h - 1), fill=(14, 6, 30, 238))
    draw.rectangle((0, 2, w - 1, h - 3), fill=(14, 6, 30, 238))
    draw.rectangle((2, 0, w - 3, 1), fill=PINK + (255,))
    draw.rectangle((2, h - 2, w - 3, h - 1), fill=(51, 225, 255, 255))
    for i, stripe in enumerate([PINK, (255, 164, 71), (51, 225, 255)]):
        y = h // 2 - 7 + i * 6
        draw.rectangle((8, y, 24, y + 2), fill=stripe + (255,))
        draw.rectangle((w - 25, y, w - 9, y + 2), fill=stripe + (255,))
    result.alpha_composite(words, (34, 4))
    return result


def ease(share):
    share = max(0.0, min(1.0, share))
    return 1.0 - (1.0 - share) ** 3


# ---------------------------------------------------------------- the edit

def shot(take, mark, offset, beats, **more):
    """A piece of a take from "offset" seconds after a mark, "beats" long."""
    return dict(take=take, mark=mark, offset=offset, beats=beats, **more)


CLOSE = (0, 48)      # a close-up on the window of a mini-game: the corner of a 480x270 piece


def cut_list():
    """The trailer, in beats; the sections follow music.SHAPE: 8 + 32 + 8 + 16, then the last
    screen. caption: words on a plate (key of texts.json), kept while "same" shots follow.
    crop: a close-up, four screen pixels to a pixel instead of three."""
    return [
        # intro
        shot("hire", "typing", 0.2, 4, fade_in=10),
        shot("hire", "loading", 1.2, 2),
        shot("floor:0", "office", 8.6, 2, caption="intern"),
        # the main groove: work...
        shot("game:0:sort", "game_sort", 1.2, 2, caption="tasks", flash=True, crop=CLOSE),
        shot("game:0:archive", "game_file", 1.6, 2, caption="deadline", crop=CLOSE),
        shot("promotion:0", "promotion", 1.3, 2),
        shot("floor:1", "office", 5.6, 2, caption="floors"),
        shot("game:1:report", "game_report", 2.0, 2, caption="floors", same=True, crop=CLOSE),
        shot("lunch:1", "rush", 1.6, 2, caption="lunch"),
        shot("lunch:1", "game_lunch", 3.6, 3, caption="lunch", same=True, crop=CLOSE),
        shot("thief:1", "caught", -1.2, 4, caption="thief"),
        shot("game:2:meeting", "game_meeting", 1.2, 1.5, crop=CLOSE),
        shot("game:3:contract", "game_contract", 1.2, 1.5, crop=CLOSE),
        # ...and the evening
        shot("commute:2", "commute", 1.2, 2, caption="evening", flash=True),
        shot("commute:4", "commute", 1.6, 2, caption="evening", same=True),
        shot("street:3", "walk", 3.0, 2),
        shot("shops:3", "atelier", 1.2, 1, caption="status"),
        shot("shops:3", "watch", 1.2, 1, caption="status", same=True),
        shot("shops:3", "cars", 0.5, 2, caption="status", same=True),
        # the dark
        shot("alley:1", "scene", 1.4, 2, flash=True, sound=1.2),
        shot("alley:1", "scene", 6.0, 1, sound=1.2),
        shot("alley:1", "scene", 7.0, 1, sound=1.2),
        shot("alley:1", "scene", 8.3, 3.5, caption="how_far", sound=1.4, shake=True),
        dict(black=True, beats=0.5),
        # the last push
        shot("morning:1", "morning", 1.4, 2, flash=True),
        shot("wheel:2", "spin", 0.4, 3, caption="boss_letter"),
        shot("thief:1", "caught", -0.2, 1),
        shot("commute:4", "commute", 2.6, 1),
        shot("game:0:sort", "game_sort", 0.6, 1, crop=CLOSE),
        shot("lunch:1", "rush", 3.0, 1),
        shot("chair", "walk", 0.3, 7, caption="chair", flash=True),
        dict(card=True, seconds=music.TAIL, flash=True, shake=True),
    ]


def end_card(texts, at):
    """The last screen: the name of the game and one word."""
    frame = Image.new("RGBA", SIZE, (7, 4, 14, 255))
    with Image.open(ROOT / "assets" / "sprites" / "ui" / ("logo_%s.png" % texts["logo"])) as source:
        logo = source.convert("RGBA")
    frame.alpha_composite(logo, ((SIZE[0] - logo.width) // 2, 104))
    share = ease((at - 30) / 10.0)
    if share > 0.0:
        words = text_picture(texts["soon"], 4, GOLD)
        words.putalpha(words.getchannel("A").point(lambda a: int(a * share)))
        frame.alpha_composite(words, ((SIZE[0] - words.width) // 2, 208 + int((1 - share) * 16)))
    return frame.convert("RGB")


def lengths(cuts, bpm):
    """Frames of every cut, rounded so that the whole stays on the beat."""
    result, beats = [], 0.0
    for cut in cuts:
        start = round(beats * 60.0 * FPS / bpm)
        beats += cut["beats"] if "beats" in cut else cut["seconds"] * bpm / 60.0
        result.append((start, round(beats * 60.0 * FPS / bpm) - start))
    return result


def soundtrack(cuts, places, takes, total, score):
    game = np.zeros((total * SAMPLES, 2))
    for cut, (start, frames) in zip(cuts, places):
        if "take" not in cut:
            continue
        take = takes[cut["take"]]
        first = take.mark(cut["mark"]) + round(cut["offset"] * FPS)
        part = take.sound(first, frames) * cut.get("sound", 1.0) * GAME_SOUND
        fade = min(len(part) // 2, music.RATE // 200)
        ramp = np.linspace(0.0, 1.0, fade)[:, None]
        part[:fade] *= ramp
        part[-fade:] *= ramp[::-1]
        game[start * SAMPLES:(start + frames) * SAMPLES] = part
    mix = game
    length = min(len(mix), len(score))
    mix[:length] += score[:length]
    return mix * 0.75 / max(0.001, np.abs(mix).max())    # -2.5 dB: AAC overshoots the peaks


def picture(index, cuts, places, takes, texts, banners):
    """A frame of the trailer, 1920x1080."""
    for cut, (start, frames) in zip(cuts, places):
        if start <= index < start + frames:
            break
    at = index - start
    if cut.get("black"):
        return Image.new("RGB", BIG, "black")
    if cut.get("card"):
        result = end_card(texts, at).resize(BIG, Image.NEAREST)
    else:
        take = takes[cut["take"]]
        frame = take.frame(take.mark(cut["mark"]) + round(cut["offset"] * FPS) + at)
        if "crop" in cut:
            x, y = cut["crop"]
            frame = frame.crop((x, y, x + 480, y + 270))
        result = frame.resize(BIG, Image.NEAREST)
    # every cut lands with a short push towards the viewer
    zoom = 1.0 + 0.07 * (1.0 - ease(at / 9.0))
    if zoom > 1.001:
        wide = (round(BIG[0] * zoom), round(BIG[1] * zoom))
        left, top = (wide[0] - BIG[0]) // 2, (wide[1] - BIG[1]) // 2
        result = result.resize(wide, Image.NEAREST).crop((left, top, left + BIG[0], top + BIG[1]))
    if cut.get("shake") and at < 18:
        power = round(30 * (1 - at / 18.0))
        moved = Image.new("RGB", BIG, "black")
        moved.paste(result, (power if at % 4 < 2 else -power, power // 2 if at % 6 < 3 else -power // 2))
        result = moved
    key = cut.get("caption")
    if key:
        if key not in banners:
            plate = banner(texts[key])
            banners[key] = plate.resize((plate.width * 3, plate.height * 3), Image.NEAREST)
        plate = banners[key]
        x = (BIG[0] - plate.width) // 2
        if not cut.get("same"):              # it flies in from the left
            x = round(-plate.width + (x + plate.width) * ease(at / 8.0))
        result.paste(plate, (x, 954), plate)
    if cut.get("flash") and at < 9:
        result = Image.blend(result, Image.new("RGB", BIG, (255, 245, 250)), 0.9 * (1 - at / 9.0))
    if "fade_in" in cut and at < cut["fade_in"]:
        result = Image.blend(result, Image.new("RGB", BIG, "black"), 1.0 - at / cut["fade_in"])
    return result


def ffmpeg():
    found = shutil.which("ffmpeg")
    if found:
        return found
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def prepare(lang, variant):
    cuts = cut_list()
    places = lengths(cuts, music.VARIANTS[variant][0])
    takes = {name: Take(lang, name) for name in {cut["take"] for cut in cuts if "take" in cut}}
    texts = json.loads((HERE / "texts.json").read_text(encoding="utf-8"))[lang]
    texts["logo"] = lang
    for cut, (_, frames) in zip(cuts, places):
        if "take" in cut:
            take = takes[cut["take"]]
            first = take.mark(cut["mark"]) + round(cut["offset"] * FPS)
            if first < 0 or first + frames > take.count:
                print("WARNING %s %s%+.2f: frames %d..%d of %d" %
                      (cut["take"], cut["mark"], cut["offset"], first, first + frames, take.count))
    return cuts, places, takes, texts


def preview(lang, variant):
    """Three frames of every cut on one sheet, to check the edit without encoding it."""
    cuts, places, takes, texts = prepare(lang, variant)
    banners = {}
    result = Image.new("RGB", (3 * 320 * 2, (len(cuts) + 1) // 2 * 192), "black")
    draw = ImageDraw.Draw(result)
    for i, (cut, (start, frames)) in enumerate(zip(cuts, places)):
        row, column = i // 2, i % 2
        for k, share in enumerate((0.25, 0.6, 0.95)):
            image = picture(start + int(frames * share), cuts, places, takes, texts, banners)
            result.paste(image.resize((320, 180), Image.LANCZOS), (column * 960 + k * 320, row * 192))
        draw.text((column * 960 + 3, row * 192 + 181), "%d %s %s %.1fs" % (
            i, cut.get("take", "black"), cut.get("mark", ""), start / FPS), fill="yellow")
    path = OUT / ("preview_%s.png" % lang)
    result.save(path)
    print(path, "%.1f s" % ((places[-1][0] + places[-1][1]) / FPS))


def edit(lang, variant):
    cuts, places, takes, texts = prepare(lang, variant)
    total = places[-1][0] + places[-1][1]
    mix = soundtrack(cuts, places, takes, total, music.VARIANTS[variant][1]())
    sound_path = OUT / ("soundtrack_%s.wav" % lang)
    with wave.open(str(sound_path), "wb") as target:
        target.setnchannels(2)
        target.setsampwidth(2)
        target.setframerate(music.RATE)
        target.writeframes((mix * 32767).astype(np.int16).tobytes())
    path = OUT / ("clerk_trailer_%s.mp4" % lang)
    command = [ffmpeg(), "-y", "-loglevel", "error",
               "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % BIG,
               "-r", str(FPS), "-i", "-", "-i", str(sound_path),
               "-c:v", "libx264", "-preset", "medium", "-tune", "animation", "-crf", "17", "-threads", "4",
               "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart",
               str(path)]
    encoder = subprocess.Popen(command, stdin=subprocess.PIPE)
    banners = {}
    for index in range(total):
        encoder.stdin.write(picture(index, cuts, places, takes, texts, banners).tobytes())
        if index % 600 == 0:
            print("frame %d of %d" % (index, total), flush=True)
    encoder.stdin.close()
    if encoder.wait() != 0:
        sys.exit("ffmpeg failed")
    picture(total - 30, cuts, places, takes, texts, banners).save(OUT / ("cover_%s.png" % lang))
    print("%s: %.1f s, %.1f MB" % (path, total / FPS, path.stat().st_size / 1e6))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["record", "sheet", "preview", "edit"])
    parser.add_argument("takes", nargs="*")
    parser.add_argument("--lang", default="ru", choices=["ru", "en"])
    parser.add_argument("--music", choices=list(music.VARIANTS), help="edit: the chosen score")
    parser.add_argument("--every", type=int, default=45, help="sheet: frames between pictures")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()   # Godot must not import the frames
    if args.command == "record":
        record(args.lang, args.takes or TAKES)
    elif args.command == "sheet":
        for name in args.takes:
            sheet(args.lang, name, args.every)
    elif args.command == "preview":
        preview(args.lang, args.music or "4_cinematic")
    elif args.music:
        edit(args.lang, args.music)
    else:
        parser.error("choose the score with --music (python tools/trailer/music.py makes previews)")


if __name__ == "__main__":
    main()
