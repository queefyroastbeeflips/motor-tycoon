"""Roblox badge icon set for Motor Tycoon (512x512 circular PNGs + contact sheet).
Matches the 28 badges in src/shared/Config/Badges.luau and docs/DETAILS_BOOK.md section 5.
Usage: python tools/art/make_badges.py [OUTDIR]   (default: assets/ui/badges)
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 4
N = 512 * S  # 2048 supersampled (4x) -> 512x512 output

DARK = (28, 32, 42)
SLATE = (46, 52, 66)
ORANGE = (255, 140, 40)
GOLD = (255, 205, 60)
STEEL = (150, 160, 175)
LIGHT = (236, 240, 247)
GREEN = (76, 224, 150)  # teal-shifted green for clear deuteranopia separation
BLUE = (77, 166, 255)
PURPLE = (196, 128, 255)  # raised luminance contrast >= 4.5:1 against SLATE
RED = (255, 96, 96)  # raised luminance contrast >= 4.0:1 against SLATE
COPPER = (220, 128, 64)  # raised luminance contrast >= 4.0:1 against SLATE
BRONZE = (120, 62, 22)  # >= 4.0:1 contrast on GOLD coin face
CYAN = (90, 235, 245)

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
    """Resample RGB and Alpha independently with LANCZOS so straight-alpha outer edges suffer no premul dark bleed."""
    rgb = im.convert("RGB").resize(size, Image.Resampling.LANCZOS)
    alpha = im.split()[3].resize(size, Image.Resampling.LANCZOS)
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return out


def u(v: float) -> int:
    return int(v * S)


def circle(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill, outline=None, w: float = 0):
    d.ellipse([u(cx - r), u(cy - r), u(cx + r), u(cy + r)], fill=fill, outline=outline, width=u(w))


def rrect(d: ImageDraw.ImageDraw, x0: float, y0: float, x1: float, y1: float, r: float, fill, outline=None, w: float = 0):
    d.rounded_rectangle([u(x0), u(y0), u(x1), u(y1)], radius=u(r), fill=fill, outline=outline, width=u(w))


def star(d: ImageDraw.ImageDraw, cx: float, cy: float, r_out: float, r_in: float, points: int, fill, outline=DARK, w: float = 6):
    pts = []
    for i in range(points * 2):
        r = r_out if i % 2 == 0 else r_in
        a = math.radians(i * (180.0 / points) - 90.0)
        pts.append((u(cx + r * math.cos(a)), u(cy + r * math.sin(a))))
    d.polygon(pts, fill=fill, outline=outline, width=u(w))


def base_badge(ring_color, bg_color=SLATE):
    im = Image.new("RGBA", (N, N), (DARK[0], DARK[1], DARK[2], 0))
    d = ImageDraw.Draw(im)
    circle(d, 256, 256, 244, ring_color, DARK, 10)
    circle(d, 256, 256, 216, bg_color, DARK, 8)
    return im, d


def finish(im: Image.Image, key: str, out: str) -> Image.Image:
    # Clip strictly to outer circle and initialize transparent RGB to DARK so Roblox edge sampling stays clean.
    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).ellipse([u(10), u(10), u(502), u(502)], fill=255)
    im.putalpha(Image.composite(im.split()[3], Image.new("L", (N, N), 0), mask))
    small = resize_straight_rgba(im, (512, 512))
    px = small.load()
    for y in range(512):
        for x in range(512):
            r, g, b, a = px[x, y]
            if a == 0:
                px[x, y] = (DARK[0], DARK[1], DARK[2], 0)
            elif a < 255:
                px[x, y] = (max(DARK[0], r), max(DARK[1], g), max(DARK[2], b), a)
    small.save(os.path.join(out, f"badge_{key}.png"))
    return small


def draw_sign(d):
    rrect(d, 238, 220, 274, 390, 6, STEEL, DARK, 8)
    rrect(d, 116, 136, 396, 246, 14, ORANGE, DARK, 8)
    rrect(d, 146, 166, 366, 186, 6, LIGHT)
    rrect(d, 176, 202, 336, 218, 6, DARK)


def draw_coin(d):
    circle(d, 256, 266, 110, COPPER, DARK, 10)
    circle(d, 256, 246, 110, GOLD, DARK, 10)
    circle(d, 256, 246, 76, None, BRONZE, 10)
    rrect(d, 244, 196, 268, 296, 6, BRONZE)


def draw_truck(d, accent=ORANGE):
    rrect(d, 106, 210, 290, 294, 14, accent, DARK, 8)
    d.polygon([(u(270), u(210)), (u(290), u(156)), (u(376), u(156)), (u(406), u(216)), (u(406), u(294)), (u(270), u(294))], fill=accent, outline=DARK, width=u(8))
    rrect(d, 302, 172, 366, 216, 8, (150, 210, 240), DARK, 6)
    circle(d, 170, 306, 42, DARK, LIGHT, 6)
    circle(d, 170, 306, 18, STEEL)
    circle(d, 344, 306, 42, DARK, LIGHT, 6)
    circle(d, 344, 306, 18, STEEL)


def draw_wrench(d, accent=STEEL):
    d.line([(u(154), u(356)), (u(332), u(178))], fill=DARK, width=u(48))
    d.line([(u(154), u(356)), (u(332), u(178))], fill=accent, width=u(30))
    circle(d, 348, 162, 54, accent, DARK, 8)
    circle(d, 364, 146, 24, SLATE)


def draw_gear(d, accent=ORANGE):
    cx = cy = 256
    pts = []
    for i in range(16):
        a0 = math.radians(i * 22.5)
        r = 148 if i % 2 == 0 else 112
        for da in (-9, 9):
            pts.append((u(cx + r * math.cos(a0 + math.radians(da))), u(cy + r * math.sin(a0 + math.radians(da)))))
    d.polygon(pts, fill=accent, outline=DARK, width=u(8))
    circle(d, cx, cy, 48, SLATE, DARK, 8)


def draw_tier(n: int):
    def _fn(d):
        colors = [GREEN, BLUE, PURPLE, ORANGE, GOLD]
        c = colors[min(n - 1, len(colors) - 1)]
        for i in range(n):
            y = 336 - i * 44
            w = 130 - i * 12
            rrect(d, 256 - w, y - 16, 256 + w, y + 16, 8, c, DARK, 6)
    return _fn


def draw_gem(color):
    def _fn(d):
        pts = [(u(256), u(116)), (u(370), u(208)), (u(326), u(372)), (u(186), u(372)), (u(142), u(208))]
        d.polygon(pts, fill=color, outline=DARK, width=u(10))
        d.line([(u(142), u(208)), (u(370), u(208))], fill=LIGHT, width=u(6))
        d.line([(u(256), u(116)), (u(256), u(372))], fill=LIGHT, width=u(5))
    return _fn


def draw_hook(d):
    d.line([(u(256), u(104)), (u(256), u(220))], fill=STEEL, width=u(16))
    d.arc([u(184), u(210), u(328), u(360)], start=300, end=190, fill=ORANGE, width=u(26))


def draw_moon(d):
    circle(d, 256, 256, 118, CYAN, DARK, 8)
    circle(d, 306, 224, 96, SLATE)


def draw_bolt(d):
    pts = [(u(276), u(112)), (u(168), u(268)), (u(246), u(268)), (u(220), u(398)), (u(346), u(232)), (u(266), u(232))]
    d.polygon(pts, fill=GOLD, outline=DARK, width=u(8))


def draw_ghost(d):
    circle(d, 256, 220, 88, LIGHT, DARK, 8)
    rrect(d, 168, 220, 344, 354, 16, LIGHT, DARK, 8)
    circle(d, 224, 222, 16, DARK)
    circle(d, 288, 222, 16, DARK)


def draw_radio(d):
    rrect(d, 140, 210, 372, 348, 18, STEEL, DARK, 8)
    d.line([(u(186), u(210)), (u(156), u(122))], fill=DARK, width=u(12))
    circle(d, 214, 280, 40, DARK, LIGHT, 6)
    rrect(d, 278, 248, 344, 312, 8, ORANGE, DARK, 6)


def draw_shovel(d):
    d.line([(u(168), u(346)), (u(326), u(188))], fill=COPPER, width=u(24))
    d.polygon([(u(300), u(156)), (u(376), u(132)), (u(356), u(212))], fill=STEEL, outline=DARK, width=u(8))


def draw_barn(d):
    d.polygon([(u(128), u(236)), (u(256), u(132)), (u(384), u(236)), (u(384), u(368)), (u(128), u(368))], fill=RED, outline=DARK, width=u(8))
    rrect(d, 208, 260, 304, 368, 6, GOLD, DARK, 6)


def draw_convoy(d):
    draw_truck(d, BLUE)
    rrect(d, 128, 120, 248, 174, 10, GOLD, DARK, 6)


def draw_calendar(d):
    rrect(d, 146, 146, 366, 366, 18, LIGHT, DARK, 8)
    rrect(d, 146, 146, 366, 210, 14, RED, DARK, 8)
    rrect(d, 220, 240, 292, 326, 8, GOLD, DARK, 6)


def draw_book(d):
    rrect(d, 146, 136, 366, 376, 14, BLUE, DARK, 8)
    rrect(d, 176, 136, 200, 376, 4, DARK)
    rrect(d, 230, 188, 336, 232, 6, GOLD, DARK, 4)


def draw_crate_full(d):
    rrect(d, 146, 170, 366, 356, 14, ORANGE, DARK, 8)
    rrect(d, 166, 140, 346, 184, 8, GOLD, DARK, 6)
    rrect(d, 146, 250, 366, 276, 4, RED, DARK, 5)


def draw_rush(d):
    circle(d, 256, 264, 118, ORANGE, DARK, 10)
    circle(d, 256, 264, 90, SLATE, DARK, 6)
    rrect(d, 224, 116, 288, 146, 8, GOLD, DARK, 6)
    d.line([(u(256), u(264)), (u(256), u(194))], fill=GOLD, width=u(16))
    d.line([(u(256), u(264)), (u(314), u(294))], fill=LIGHT, width=u(14))
    circle(d, 256, 264, 14, GOLD)


def draw_combo(d):
    star(d, 256, 256, 136, 66, 8, ORANGE, DARK, 8)
    circle(d, 256, 256, 46, GOLD, DARK, 6)


def draw_ramp(d):
    d.polygon([(u(124), u(346)), (u(380), u(346)), (u(380), u(220))], fill=ORANGE, outline=DARK, width=u(8))
    circle(d, 296, 172, 34, GOLD, DARK, 6)


def draw_crown(d):
    pts = [(u(136), u(336)), (u(136), u(196)), (u(206), u(256)), (u(256), u(156)), (u(306), u(256)), (u(376), u(196)), (u(376), u(336))]
    d.polygon(pts, fill=GOLD, outline=DARK, width=u(8))


def draw_rescuer(d):
    circle(d, 210, 290, 68, (64, 70, 86), LIGHT, 6)
    circle(d, 210, 290, 26, STEEL, DARK, 6)
    d.line([(u(326), u(122)), (u(326), u(220))], fill=STEEL, width=u(16))
    d.arc([u(254), u(210), u(386), u(342)], start=300, end=195, fill=ORANGE, width=u(26))


def draw_neighbour(d):
    d.polygon([(u(144), u(244)), (u(256), u(146)), (u(368), u(244)), (u(368), u(362)), (u(144), u(362))], fill=BLUE, outline=DARK, width=u(8))
    rrect(d, 224, 272, 288, 362, 6, ORANGE, DARK, 6)
    star(d, 256, 216, 40, 18, 5, GOLD, DARK, 5)


def draw_journal(d):
    rrect(d, 136, 152, 256, 364, 10, LIGHT, DARK, 8)
    rrect(d, 256, 152, 376, 364, 10, LIGHT, DARK, 8)
    rrect(d, 246, 152, 266, 364, 4, DARK)
    for y in (198, 240, 282):
        d.line([(u(160), u(y)), (u(232), u(y))], fill=SLATE, width=u(10))
        d.line([(u(280), u(y)), (u(352), u(y))], fill=SLATE, width=u(10))
    rrect(d, 316, 304, 344, 382, 4, ORANGE, DARK, 5)


def draw_skilled(d):
    draw_wrench(d, BLUE)
    star(d, 174, 176, 46, 20, 5, GOLD, DARK, 6)


def draw_crew_boss(d):
    circle(d, 256, 268, 104, GOLD, DARK, 8)
    rrect(d, 132, 278, 380, 324, 12, ORANGE, DARK, 8)
    rrect(d, 228, 154, 284, 278, 8, LIGHT, DARK, 6)


BADGES = [
    ("welcome", ORANGE, draw_sign),
    ("first_paycheck", GOLD, draw_coin),
    ("wheels", BLUE, lambda d: draw_truck(d, ORANGE)),
    ("tool_time", STEEL, draw_wrench),
    ("open_for_business", ORANGE, draw_gear),
    ("tier_1", GREEN, draw_tier(1)),
    ("tier_2", BLUE, draw_tier(2)),
    ("tier_3", PURPLE, draw_tier(3)),
    ("tier_4", ORANGE, draw_tier(4)),
    ("tier_5", GOLD, draw_tier(5)),
    ("lucky_find", BLUE, draw_gem(BLUE)),
    ("purple_haze", PURPLE, draw_gem(PURPLE)),
    ("gold_rush", GOLD, draw_gem(GOLD)),
    ("tow_pro", ORANGE, draw_hook),
    ("night_shift", CYAN, draw_moon),
    ("storm_chaser", GOLD, draw_bolt),
    ("i_believe", LIGHT, draw_ghost),
    ("tuned_in", ORANGE, draw_radio),
    ("grave_digger", COPPER, draw_shovel),
    ("barn_finder", RED, draw_barn),
    ("team_player", BLUE, draw_convoy),
    ("week_warrior", RED, draw_calendar),
    ("rush_hour", GOLD, draw_rush),
    ("bookworm", BLUE, draw_book),
    ("full_load", ORANGE, draw_crate_full),
    ("combo_king", GOLD, draw_combo),
    ("sky_high", ORANGE, draw_ramp),
    ("last_hauler", GOLD, draw_crown),
    ("rescuer", ORANGE, draw_rescuer),
    ("good_neighbour", GREEN, draw_neighbour),
    ("story_start", CYAN, draw_journal),
    ("skilled", BLUE, draw_skilled),
    ("crew_boss", GOLD, draw_crew_boss),
]


def audit_badges(out: str):
    errors = []
    accents = {
        "ORANGE": ORANGE,
        "GOLD": GOLD,
        "STEEL": STEEL,
        "LIGHT": LIGHT,
        "GREEN": GREEN,
        "BLUE": BLUE,
        "PURPLE": PURPLE,
        "RED": RED,
        "COPPER": COPPER,
        "CYAN": CYAN,
    }
    surfaces = {
        "SLATE": SLATE,
        "DARK": DARK,
        "SHEET": SHEET_BG_RGB,
        "CARD": CARD_BG_RGB,
        "INK": INK_BG_RGB,
    }
    for cname, col in accents.items():
        for sname, bg in surfaces.items():
            ratio = contrast_ratio(col, bg)
            if ratio < MIN_LUMINANCE_CONTRAST:
                errors.append(f"Badge accent {cname} on {sname} contrast {ratio:.2f} < {MIN_LUMINANCE_CONTRAST}")
    coin_ratio = contrast_ratio(BRONZE, GOLD)
    if coin_ratio < MIN_LUMINANCE_CONTRAST:
        errors.append(f"Coin BRONZE on GOLD contrast {coin_ratio:.2f} < {MIN_LUMINANCE_CONTRAST}")
    green_red_dist = math.sqrt(sum((a - b) ** 2 for a, b in zip(GREEN, RED)))
    if green_red_dist < 180.0:
        errors.append(f"Badge GREEN vs RED colorblind separation {green_red_dist:.1f} < 180")

    for key, _ring, _fn in BADGES:
        path = os.path.join(out, f"badge_{key}.png")
        with Image.open(path) as img:
            if img.mode != "RGBA" or img.size != (512, 512):
                errors.append(f"Badge {key} unexpected mode/size {img.mode} {img.size}")
                continue
            bbox = img.getbbox()
            if not bbox:
                errors.append(f"Badge {key} is empty")
                continue
            margin = min(bbox[0], bbox[1], 512 - bbox[2], 512 - bbox[3])
            if margin < 9:
                errors.append(f"Badge {key} margin {margin} < 9")
            data = img.get_flattened_data()
            aa_edges = sum(1 for _, _, _, a in data if 0 < a < 255)
            if aa_edges < 1000:
                errors.append(f"Badge {key} has insufficient AA edge pixels ({aa_edges})")
            black_bleed = sum(1 for r, g, b, a in data if 0 < a < 255 and r < 10 and g < 10 and b < 10)
            if black_bleed > 0:
                errors.append(f"Badge {key} has {black_bleed} near-black semi-transparent edge pixels")
            bad_zero = sum(1 for r, g, b, a in data if a == 0 and (r, g, b) != DARK)
            if bad_zero > 0:
                errors.append(f"Badge {key} has {bad_zero} transparent pixels without DARK RGB")

    cols = 7
    rows = math.ceil(len(BADGES) / cols)
    sheet_path = os.path.join(out, "badges_sheet.png")
    with Image.open(sheet_path) as sheet:
        if sheet.mode != "RGBA" or sheet.size != (256 * cols, 256 * rows):
            errors.append(f"badges_sheet.png unexpected mode/size {sheet.mode} {sheet.size}")
    if errors:
        raise RuntimeError("Badge audit failed: " + "; ".join(errors))
    print(
        f"Audit OK: {len(accents)} badge accents >= {MIN_LUMINANCE_CONTRAST:.1f}:1 WCAG contrast; "
        f"{len(BADGES)} badges 4x supersampled LANCZOS AA + straight-alpha edges verified."
    )


def main(out: str):
    os.makedirs(out, exist_ok=True)
    thumbs = []
    for key, ring, fn in BADGES:
        im, d = base_badge(ring)
        fn(d)
        rendered = finish(im, key, out)
        thumbs.append(resize_straight_rgba(rendered, (256, 256)))
    cols = 7
    rows = math.ceil(len(thumbs) / cols)
    sheet = Image.new("RGBA", (256 * cols, 256 * rows), (*SHEET_BG_RGB, 255))
    for i, t in enumerate(thumbs):
        sheet.alpha_composite(t, ((i % cols) * 256, (i // cols) * 256))
    sheet.save(os.path.join(out, "badges_sheet.png"))
    sheet.convert("RGB").save(os.path.join(out, "badges_sheet.jpg"), quality=90)
    print(f"Generated {len(thumbs)} badges in {out}")
    audit_badges(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "ui", "badges"))
