"""Minimap icon set for Motor Tycoon (128x128 transparent PNGs + contact sheet).
Covers LANE_WORKLIST.md Launch Art: you, truck, dealer, yard, goal_star, wreck_dot, gold_wreck_dot.
Usage: python tools/art/make_minimap_icons.py [OUTDIR]   (default: assets/ui/minimap)
"""
import math
import os
import sys
from PIL import Image, ImageDraw

S = 4
N = 128 * S

DARK = (24, 28, 36)
LIGHT = (242, 245, 250)
BLUE = (90, 170, 255)
GREEN = (72, 224, 165)  # teal-green tint separates cleanly from GOLD under deuteranopia
GOLD = (255, 205, 60)
STEEL = (170, 175, 185)
ORANGE = (255, 140, 40)


def u(v: float) -> int:
    return int(v * S)


def finish(im: Image.Image, name: str, out: str) -> Image.Image:
    small = im.resize((128, 128), Image.LANCZOS)
    px = small.load()
    for y in range(128):
        for x in range(128):
            r, g, b, a = px[x, y]
            if a == 0:
                px[x, y] = (DARK[0], DARK[1], DARK[2], 0)
            elif a < 255:
                # Preserve dark outline RGB without pure (0,0,0) bleed.
                px[x, y] = (max(DARK[0], r), max(DARK[1], g), max(DARK[2], b), a)
    small.save(os.path.join(out, f"minimap_{name}.png"))
    return small


def you(d: ImageDraw.ImageDraw):
    pts = [(u(64), u(16)), (u(104), u(104)), (u(64), u(82)), (u(24), u(104))]
    d.polygon(pts, fill=LIGHT, outline=DARK, width=u(7))


def truck(d: ImageDraw.ImageDraw):
    d.rounded_rectangle([u(24), u(36), u(104), u(92)], radius=u(14), fill=BLUE, outline=DARK, width=u(7))
    d.rounded_rectangle([u(44), u(48), u(84), u(80)], radius=u(6), fill=LIGHT)


def dealer(d: ImageDraw.ImageDraw):
    d.ellipse([u(18), u(18), u(110), u(110)], fill=GREEN, outline=DARK, width=u(7))
    # Crisp "$" emblem: vertical bar + S-curve segments.
    d.rounded_rectangle([u(60), u(32), u(68), u(96)], radius=u(3), fill=DARK)
    d.rounded_rectangle([u(44), u(42), u(84), u(52)], radius=u(4), fill=DARK)
    d.rounded_rectangle([u(44), u(59), u(84), u(69)], radius=u(4), fill=DARK)
    d.rounded_rectangle([u(44), u(76), u(84), u(86)], radius=u(4), fill=DARK)
    d.rounded_rectangle([u(44), u(42), u(54), u(69)], radius=u(4), fill=DARK)
    d.rounded_rectangle([u(74), u(59), u(84), u(86)], radius=u(4), fill=DARK)


def yard(d: ImageDraw.ImageDraw):
    d.polygon([(u(18), u(58)), (u(64), u(20)), (u(110), u(58)), (u(110), u(106)), (u(18), u(106))], fill=LIGHT, outline=DARK, width=u(7))
    d.rounded_rectangle([u(48), u(68), u(80), u(106)], radius=u(4), fill=ORANGE, outline=DARK, width=u(5))


def goal_star(d: ImageDraw.ImageDraw):
    pts = []
    for i in range(10):
        r = 50 if i % 2 == 0 else 22
        a = math.radians(i * 36 - 90)
        pts.append((u(64 + r * math.cos(a)), u(64 + r * math.sin(a))))
    d.polygon(pts, fill=GOLD, outline=DARK, width=u(7))


def wreck_dot(d: ImageDraw.ImageDraw):
    d.ellipse([u(28), u(28), u(100), u(100)], fill=STEEL, outline=DARK, width=u(8))


def gold_wreck_dot(d: ImageDraw.ImageDraw):
    d.ellipse([u(20), u(20), u(108), u(108)], fill=GOLD, outline=DARK, width=u(8))
    d.ellipse([u(46), u(46), u(82), u(82)], fill=LIGHT)


def unknown(d: ImageDraw.ImageDraw):
    d.ellipse([u(20), u(20), u(108), u(108)], fill=(60, 68, 86), outline=DARK, width=u(7))
    d.arc([u(44), u(34), u(84), u(70)], start=190, end=30, fill=GOLD, width=u(10))
    d.rounded_rectangle([u(59), u(64), u(69), u(76)], radius=u(2), fill=GOLD)
    d.ellipse([u(57), u(82), u(71), u(96)], fill=GOLD)


ICONS = [
    ("you", you),
    ("truck", truck),
    ("dealer", dealer),
    ("yard", yard),
    ("goal_star", goal_star),
    ("wreck_dot", wreck_dot),
    ("gold_wreck_dot", gold_wreck_dot),
    ("unknown", unknown),
]


def main(out: str):
    os.makedirs(out, exist_ok=True)
    tiles = []
    for name, fn in ICONS:
        im = Image.new("RGBA", (N, N), (DARK[0], DARK[1], DARK[2], 0))
        fn(ImageDraw.Draw(im))
        tiles.append(finish(im, name, out))
    sheet = Image.new("RGBA", (128 * len(tiles), 128), (32, 36, 46, 255))
    for i, t in enumerate(tiles):
        sheet.alpha_composite(t, (i * 128, 0))
    sheet.save(os.path.join(out, "minimap_sheet.png"))
    sheet.convert("RGB").save(os.path.join(out, "minimap_sheet.jpg"), quality=90)
    print(f"Generated {len(tiles)} minimap icons in {out}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "ui", "minimap"))
