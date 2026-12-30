#!/usr/bin/env python3
"""Draw the forest's vine tile: two strands twisted round each other, a knot
where they cross and a leaf on each side, in the foliage's own greens.

Matt, Dec 30: "vines don't look climbable or like they match". The old tile
was a cyan pattern that read as circuitry. This one is a plant, and the knots
and leaves are the handholds. It tiles seamlessly down a ladder's 16 px
column (`climb_tiles` in `assets/art/forest/forest_tiles.tres`).

Usage: tools/vine-art.py OUT.png [--overwrite]
Requires pillow (tools/requirements.txt).
"""
from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

from PIL import Image

W, H = 16, 32
OUTLINE = (24, 33, 40, 255)
DARK = (58, 86, 72, 255)
MID = (94, 128, 106, 255)
LIGHT = (140, 178, 138, 255)
LEAF = (98, 132, 112, 255)
LEAF_LIT = (152, 188, 146, 255)


def strand_x(y: float, sign: float) -> float:
    return 7.5 + sign * 3.5 * math.sin(2.0 * math.pi * y / H)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("out")
    parser.add_argument("--overwrite", action="store_true")
    args = parser.parse_args()
    out = Path(args.out)
    if out.exists() and not args.overwrite:
        print(f"{out} exists; pass --overwrite", file=sys.stderr)
        return 1
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    def put(x: int, y: int, c) -> None:
        if 0 <= x < W:
            px[x, y % H] = c

    # The strand behind first, then the one in front: which is in front
    # swaps at each crossing, so they read as twisted, not as a braid drawn
    # flat.
    for y in range(H):
        front = 1.0 if math.cos(2.0 * math.pi * y / H) > 0 else -1.0
        for sign in (-front, front):
            x = round(strand_x(y + 0.5, sign))
            put(x - 2, y, OUTLINE)
            put(x - 1, y, DARK if sign != front else MID)
            put(x, y, MID if sign != front else LIGHT)
            put(x + 1, y, DARK)
            put(x + 2, y, OUTLINE)
    # Knots where the strands cross: the handholds.
    for ky in (0, H // 2):
        for dy in (-1, 0, 1):
            for dx in range(-2, 3):
                put(8 + dx - 1, ky + dy, OUTLINE if abs(dx) == 2 or abs(dy) == 1 and abs(dx) == 1 else DARK)
        put(7, ky, LIGHT)
        put(8, ky - 1 if ky else H - 1, MID)
    # Leaves out to the sides, between the knots: a stem, then a blade.
    for ly, side in ((6, -1), (13, 1), (22, 1), (28, -1)):
        base = round(strand_x(ly + 0.5, -side))
        blade = ((1, 0), (2, -1), (3, -1), (4, -2), (2, 0), (3, 0), (4, -1), (5, -2), (3, -2), (5, -1))
        for i, (dx, dy) in enumerate(blade):
            put(base + side * dx, ly + dy, LEAF_LIT if dy == -2 or i == 7 else LEAF)
        put(base + side * 6, ly - 3, OUTLINE)
    im.save(out)
    print(f"wrote {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
