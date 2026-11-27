"""Draws the game icon (the nerd hero) as assets/icon/clerk.png and clerk.ico.
Run from the repository root:  python tools/make_icon.py
"""
import os

from PIL import Image

COLORS = {
    '.': (0, 0, 0, 0),
    'B': (255, 62, 165, 255),    # neon frame
    'N': (26, 21, 48, 255),      # night
    'H': (90, 58, 34, 255),      # bowl haircut
    'S': (240, 200, 160, 255),   # skin
    'G': (16, 16, 24, 255),      # glasses
    'W': (232, 248, 255, 255),   # lenses
    'E': (40, 60, 90, 255),      # eyes
    'M': (160, 96, 74, 255),     # mouth
    'J': (154, 138, 94, 255),    # cheap jacket
    'C': (244, 241, 228, 255),   # shirt
    'T': (224, 30, 55, 255),     # tie
}

ROWS = [
    '.BBBBBBBBBBBBBB.',
    'BNNNNNNNNNNNNNNB',
    'BNNNHHHHHHHHNNNB',
    'BNNHHHHHHHHHHNNB',
    'BNHHHHHHHHHHHHNB',
    'BNHHSSSSSSSSHHNB',
    'BNHGGGGSSGGGGHNB',
    'BNSGWEGGGGEWGSNB',
    'BNSGGGGSSGGGGSNB',
    'BNNSSSSSSSSSSNNB',
    'BNNSSSMMMMSSSNNB',
    'BNNNSSSSSSSSNNNB',
    'BNNJJCCTTCCJJNNB',
    'BNJJJJCTTCJJJJNB',
    'BJJJJJJTTJJJJJJB',
    '.BBBBBBBBBBBBBB.',
]


def main():
    small = Image.new('RGBA', (16, 16))
    for y, row in enumerate(ROWS):
        assert len(row) == 16, y
        for x, key in enumerate(row):
            small.putpixel((x, y), COLORS[key])
    # whole multiples only, so every size stays crisp
    sizes = [16, 32, 48, 64, 128, 256]
    images = [small.resize((n, n), Image.NEAREST) for n in sizes]
    os.makedirs('assets/icon', exist_ok=True)
    images[-1].save('assets/icon/clerk.png')
    images[-1].save('assets/icon/clerk.ico', sizes=[(n, n) for n in sizes], append_images=images[:-1])
    print('assets/icon/clerk.png and clerk.ico written')


if __name__ == '__main__':
    main()
