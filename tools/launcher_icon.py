#!/usr/bin/env python3
"""Panorama Time's launcher icons and store covers: three ranges, the farthest in snow, its summit marked.

As a module, this is the renderer garmin-graphics-generator draws the icons with (make icons):
the command writes resources-icon-<size>/, the fallback in resources/drawables/, the mapping in
monkey.jungle and docs/graphics.md's table. As a script, it does what that command does not:

  tools/launcher_icon.py cover     write the store covers, store/<edition>/graphics/
  tools/launcher_icon.py check     check every icon's and cover's pixels against this drawing

The drawing is the face's own panorama (design/DESIGN.md section 6, daylight): the farther a range,
the paler, from the near hills' dark slate to the far snow, with the face's amber marker on the
highest summit. The shapes are no real mountains. Each size is drawn at eight times its size and
averaged down by whole blocks. Premium's cover is the same with a gold star.

Needs Pillow.
"""
import glob
import math
import os
import sys

from PIL import Image, ImageDraw

BLACK, AMBER = (0, 0, 0), (0xFF, 0xB0, 0x20)
# The ranges, the farthest first: fill, ridge, the ridge's thickness, and its corners, all as
# fractions of the edge. Each stands on the bottom edge.
RANGES = [
    ((0x56, 0x68, 0x7C), (0xFF, 0xFF, 0xFF), 0.035,
     [(0.00, 0.56), (0.10, 0.44), (0.18, 0.50), (0.34, 0.27), (0.45, 0.42), (0.55, 0.34), (0.68, 0.50), (0.82, 0.43), (1.00, 0.58)]),
    ((0x37, 0x44, 0x52), (0x9A, 0xA8, 0xB6), 0.025,
     [(0.00, 0.74), (0.14, 0.64), (0.30, 0.72), (0.62, 0.52), (0.78, 0.66), (1.00, 0.56)]),
    ((0x18, 0x1F, 0x27), (0x5A, 0x68, 0x76), 0.025,
     [(0.00, 0.80), (0.20, 0.76), (0.45, 0.80), (0.72, 0.84), (1.00, 0.80)]),
]
MARK, MARK_RADIUS, MARK_EDGE = (0.34, 0.27), 0.075, 0.03
SAMPLES = 8
# Premium's mark on the store cover, the family's star, as fractions of the edge (Matrix Time,
# Heartrate Time): its radius, its inset from the corner, its inner radius, and the black disc
# behind it.
STAR, STAR_RADIUS, STAR_INSET, STAR_INNER, STAR_DISC = (0xFF, 0xC4, 0x2E), 0.15, 0.04, 0.45, 1.12

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FALLBACK = os.path.join(ROOT, 'resources/drawables/launcher_icon.png')
# 500 x 500 is what the store asks for, at most 300 KB.
COVERS = {os.path.join(ROOT, 'store/lite/graphics/PanoramaTimeCover.png'): False,
          os.path.join(ROOT, 'store/premium/graphics/PanoramaTimePremiumCover.png'): True}
COVER_SIZE = 500
COVER_LIMIT = 300 * 1000


def render(size, star=False):
    """The icon, size pixels square."""
    edge = size * SAMPLES
    image = Image.new('RGB', (edge, edge), BLACK)
    draw = ImageDraw.Draw(image)

    def disc(x, y, r, colour):
        draw.ellipse((x - r, y - r, x + r, y + r), fill=colour)

    for fill, ridge, width, corners in RANGES:
        points = [(x * edge, y * edge) for x, y in corners]
        draw.polygon(points + [(edge, edge), (0, edge)], fill=fill)
        draw.line(points, fill=ridge, width=round(width * edge), joint='curve')
    x, y = MARK[0] * edge, MARK[1] * edge
    disc(x, y, (MARK_RADIUS + MARK_EDGE) * edge, BLACK)
    disc(x, y, MARK_RADIUS * edge, AMBER)
    if star:
        r = edge * STAR_RADIUS
        cx, cy = edge * (1 - STAR_INSET) - r, edge * STAR_INSET + r
        disc(cx, cy, r * STAR_DISC, BLACK)
        draw.polygon([(cx + (r if k % 2 == 0 else r * STAR_INNER) * math.sin(k * math.pi / 5),
                       cy - (r if k % 2 == 0 else r * STAR_INNER) * math.cos(k * math.pi / 5)) for k in range(10)], fill=STAR)
    return image.reduce(SAMPLES)


def check():
    fail = []

    def ok(cond, msg):
        print(f"  {'OK  ' if cond else 'FAIL'}  {msg}")
        if not cond:
            fail.append(msg)

    def same(path, star=False):
        if not os.path.exists(path):
            return False
        with Image.open(path) as image:
            return image.size[0] == image.size[1] and image.convert('RGB').tobytes() == render(image.size[0], star).tobytes()

    icons = sorted(glob.glob(os.path.join(ROOT, 'resources-icon-*', 'drawables', 'launcher_icon.png')))
    ok(icons, "resources-icon-*/ must hold icons")
    for path in icons + [FALLBACK]:
        ok(same(path), f"{os.path.relpath(path, ROOT)} must be what the renderer draws; else run make icons")
    for path, star in COVERS.items():
        ok(same(path, star) and os.path.getsize(path) < COVER_LIMIT and Image.open(path).size == (COVER_SIZE, COVER_SIZE),
           f"{os.path.relpath(path, ROOT)} must be what the renderer draws, {COVER_SIZE} px, under {COVER_LIMIT // 1000} KB")
    print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
    return 1 if fail else 0


if __name__ == '__main__':
    if sys.argv[1:] == ['cover']:
        for path, star in COVERS.items():
            os.makedirs(os.path.dirname(path), exist_ok=True)
            render(COVER_SIZE, star).save(path, optimize=True)
            print(f"Wrote {os.path.relpath(path, ROOT)}.")
    elif sys.argv[1:] == ['check']:
        sys.exit(check())
    else:
        sys.exit(__doc__)
