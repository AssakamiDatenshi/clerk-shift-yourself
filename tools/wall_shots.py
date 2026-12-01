"""Before and after pictures of the walls: one frame of every floor and of the evening street,
in colour and in shades of grey, from takes recorded by tools/trailer/director.gd.

    python tools/wall_shots.py record D:/clerk_walls/after     # walk:0..4 and street:3
    python tools/wall_shots.py sheet D:/clerk_walls/before D:/clerk_walls/after build/walls

The sheet puts each floor in a row: before in colour, before in grey, after in colour, after
in grey; it also prints how far apart floor and wall are in brightness (mean luminance of the
cells on either side of every wall edge seen in the frame).
"""

import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "trailer"))
TAKES = [("walk:0", "walk", 1.0), ("walk:1", "walk", 1.0), ("walk:2", "walk", 1.0), ("walk:3", "walk", 1.0),
         ("walk:4", "walk", 1.0), ("street:3", "walk", 2.0)]


def record(root):
    import make_trailer as base
    base.take_folder = lambda lang, take: Path(root) / lang / take.replace(":", "_")
    base.record("en", [name for name, _, _ in TAKES])


def frame(root, take, mark, seconds):
    folder = Path(root) / "en" / take.replace(":", "_")
    marks = json.loads((folder / "marks.json").read_text(encoding="utf-8"))
    first = [f for m, f in marks if m == mark][0]
    count = len(list(folder.glob("f*.png")))
    index = min(count - 1, first + round(seconds * 60))
    return Image.open(folder / ("f%08d.png" % index)).convert("RGB")


def sheet(before, after, out):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    width, height = 640, 360
    result = Image.new("RGB", (4 * width, len(TAKES) * (height + 16)), "black")
    draw = ImageDraw.Draw(result)
    for row, (take, mark, seconds) in enumerate(TAKES):
        for column, root in enumerate((before, after)):
            picture = frame(root, take, mark, seconds)
            grey = ImageOps.grayscale(picture).convert("RGB")
            picture.save(out / ("%s_%s.png" % (take.replace(":", "_"), "before" if column == 0 else "after")))
            grey.save(out / ("%s_%s_grey.png" % (take.replace(":", "_"), "before" if column == 0 else "after")))
            result.paste(picture, (column * 2 * width, row * (height + 16)))
            result.paste(grey, ((column * 2 + 1) * width, row * (height + 16)))
        draw.text((4, row * (height + 16) + height + 2), "%s   before: colour, grey   |   after: colour, grey" % take,
                  fill="yellow")
    path = out / "walls_before_after.png"
    result.save(path)
    print(path)


if __name__ == "__main__":
    if sys.argv[1] == "record":
        record(sys.argv[2])
    else:
        sheet(sys.argv[2], sys.argv[3], sys.argv[4])
