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
UNKNOWN_BG_RGB = (60, 68, 86)
SHEET_BG_RGB = (32, 36, 46)
CARD_BG_RGB = (36, 41, 52)
INK_BG_RGB = (24, 28, 36)
MIN_LUMINANCE_CONTRAST = 4.0


def srgb_to_linear(channel: int) -> float:
    x = channel / 255.0
    return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4


def luminance(rgb: tuple[int, ...]) -> float:
    r, g, b = (srgb_to_linear(c) for c in rgb[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast_ratio(rgb_a: tuple[int, ...], rgb_b: tuple[int, ...]) -> float:
    la, lb = luminance(rgb_a), luminance(rgb_b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def resize_straight_rgba(im: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Resample RGB and Alpha independently with LANCZOS so straight-alpha outer edges keep DARK RGB."""
    rgb = im.convert("RGB").resize(size, Image.Resampling.LANCZOS)
    alpha = im.split()[3].resize(size, Image.Resampling.LANCZOS)
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return out


def u(v: float) -> int:
    return int(v * S)


def finish(im: Image.Image, name: str, out: str) -> Image.Image:
    small = resize_straight_rgba(im, (128, 128))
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
    d.ellipse([u(20), u(20), u(108), u(108)], fill=UNKNOWN_BG_RGB, outline=DARK, width=u(7))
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


def audit_minimap_icons(out: str):
    errors = []
    accents = {
        "LIGHT": LIGHT,
        "BLUE": BLUE,
        "GREEN": GREEN,
        "GOLD": GOLD,
        "STEEL": STEEL,
        "ORANGE": ORANGE,
    }
    surfaces = {
        "DARK": DARK,
        "SHEET": SHEET_BG_RGB,
        "CARD": CARD_BG_RGB,
        "INK": INK_BG_RGB,
    }
    for cname, col in accents.items():
        for sname, bg in surfaces.items():
            ratio = contrast_ratio(col, bg)
            if ratio < MIN_LUMINANCE_CONTRAST:
                errors.append(f"Minimap accent {cname} on {sname} contrast {ratio:.2f} < {MIN_LUMINANCE_CONTRAST}")
    unk_ratio = contrast_ratio(GOLD, UNKNOWN_BG_RGB)
    if unk_ratio < MIN_LUMINANCE_CONTRAST:
        errors.append(f"Unknown ? GOLD on disc contrast {unk_ratio:.2f} < {MIN_LUMINANCE_CONTRAST}")
    dealer_ratio = contrast_ratio(DARK, GREEN)
    if dealer_ratio < MIN_LUMINANCE_CONTRAST:
        errors.append(f"Dealer $ DARK on GREEN contrast {dealer_ratio:.2f} < {MIN_LUMINANCE_CONTRAST}")
    green_gold_dist = math.sqrt(sum((a - b) ** 2 for a, b in zip(GREEN, GOLD)))
    if green_gold_dist < 150.0:
        errors.append(f"Minimap GREEN vs GOLD colorblind separation {green_gold_dist:.1f} < 150")

    for name, _fn in ICONS:
        path = os.path.join(out, f"minimap_{name}.png")
        with Image.open(path) as img:
            if img.mode != "RGBA" or img.size != (128, 128):
                errors.append(f"Minimap {name} unexpected mode/size {img.mode} {img.size}")
                continue
            bbox = img.getbbox()
            if not bbox:
                errors.append(f"Minimap {name} is empty")
                continue
            margin = min(bbox[0], bbox[1], 128 - bbox[2], 128 - bbox[3])
            if margin < 8:
                errors.append(f"Minimap {name} margin {margin} < 8")
            data = img.get_flattened_data()
            aa_edges = sum(1 for _, _, _, a in data if 0 < a < 255)
            if aa_edges < 200:
                errors.append(f"Minimap {name} has insufficient AA edge pixels ({aa_edges})")
            black_bleed = sum(1 for r, g, b, a in data if 0 < a < 255 and r < 10 and g < 10 and b < 10)
            if black_bleed > 0:
                errors.append(f"Minimap {name} has {black_bleed} near-black semi-transparent edge pixels")
            bad_zero = sum(1 for r, g, b, a in data if a == 0 and (r, g, b) != DARK)
            if bad_zero > 0:
                errors.append(f"Minimap {name} has {bad_zero} transparent pixels without DARK RGB")

    sheet_path = os.path.join(out, "minimap_sheet.png")
    with Image.open(sheet_path) as sheet:
        if sheet.mode != "RGBA" or sheet.size != (128 * len(ICONS), 128):
            errors.append(f"minimap_sheet.png unexpected mode/size {sheet.mode} {sheet.size}")
    if errors:
        raise RuntimeError("Minimap audit failed: " + "; ".join(errors))
    print(
        f"Audit OK: {len(accents)} minimap accents >= {MIN_LUMINANCE_CONTRAST:.1f}:1 WCAG contrast; "
        f"{len(ICONS)} minimap icons 4x supersampled LANCZOS AA + straight-alpha edges verified."
    )


def main(out: str):
    os.makedirs(out, exist_ok=True)
    tiles = []
    for name, fn in ICONS:
        im = Image.new("RGBA", (N, N), (DARK[0], DARK[1], DARK[2], 0))
        fn(ImageDraw.Draw(im))
        tiles.append(finish(im, name, out))
    sheet = Image.new("RGBA", (128 * len(tiles), 128), (*SHEET_BG_RGB, 255))
    for i, t in enumerate(tiles):
        sheet.alpha_composite(t, (i * 128, 0))
    sheet.save(os.path.join(out, "minimap_sheet.png"))
    sheet.convert("RGB").save(os.path.join(out, "minimap_sheet.jpg"), quality=90)
    print(f"Generated {len(tiles)} minimap icons in {out}")
    audit_minimap_icons(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "ui", "minimap"))
