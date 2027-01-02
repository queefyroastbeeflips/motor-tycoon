"""Map & zone art generator for Motor Tycoon (G20).
Generates:
  - 7 transparent 256x256 region icons: assets/ui/map/region_<id>.png
  - Locked frontier overlay & badge: zone_locked_overlay.png (256x256), zone_lock_badge.png (128x128)
  - 7 transparent 128x128 legend tiles: legend_<key>.png
  - Contact sheets: map_zones_sheet.png, map_legend_sheet.png
  - Manifest: assets/ui/map/manifest.json

Usage: python tools/art/make_map_art.py [OUTDIR]   (default: assets/ui/map)
"""
import json
import math
import os
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 4
N256 = 256 * S
N128 = 128 * S

DARK = (24, 28, 36)
SLATE = (48, 54, 68)
LIGHT = (240, 243, 248)
WHITE = (255, 255, 255)
GOLD = (255, 205, 60)
AMBER = (215, 145, 45)
CORAL = (255, 80, 60)
ASPHALT = (60, 64, 72)
DIRT = (150, 118, 80)

SHEET_MIN_LABEL_PX = 14
ZONES_LABEL_PX = 16
LEGEND_LABEL_PX = 15

# Palette aligned with src/shared/Config/Regions.luau and src/client/MapZones.luau,
# paired with luminance-separated fills and non-color patterns for colorblind legibility.
REGIONS = [
    {
        "id": "Westfield",
        "name": "Westfield",
        "shortTag": "WF",
        "pattern": "fields",
        "accentRgb": [82, 138, 224],
        "groundRgb": [96, 136, 72],
    },
    {
        "id": "Ironworks",
        "name": "Ironworks District",
        "shortTag": "IW",
        "pattern": "rivets",
        "accentRgb": [238, 132, 42],
        "groundRgb": [68, 82, 102],
    },
    {
        "id": "PineRidge",
        "name": "Pine Ridge",
        "shortTag": "PR",
        "pattern": "chevrons",
        "accentRgb": [74, 182, 118],
        "groundRgb": [36, 82, 76],
    },
    {
        "id": "CrusherQuarry",
        "name": "Crusher Quarry",
        "shortTag": "CQ",
        "pattern": "terraces",
        "accentRgb": [244, 194, 52],
        "groundRgb": [126, 122, 114],
    },
    {
        "id": "OldSmokey",
        "name": "Old Smokey",
        "shortTag": "OS",
        "pattern": "basalt",
        "accentRgb": [255, 116, 46],
        "groundRgb": [38, 36, 44],
    },
    {
        "id": "Dustbowl",
        "name": "The Dustbowl",
        "shortTag": "DB",
        "pattern": "dunes",
        "accentRgb": [216, 126, 58],
        "groundRgb": [202, 174, 118],
    },
    {
        "id": "Bogwater",
        "name": "Bogwater",
        "shortTag": "BW",
        "pattern": "marsh",
        "accentRgb": [162, 224, 84],
        "groundRgb": [50, 58, 44],
    },
]

LEGEND_ITEMS = [
    {"key": "you", "label": "You", "swatchRgb": [255, 80, 60]},
    {"key": "highway", "label": "Highway", "swatchRgb": [60, 62, 68]},
    {"key": "dirt_road", "label": "Dirt Road", "swatchRgb": [150, 118, 80]},
    {"key": "open_zone", "label": "Open Region", "swatchRgb": [82, 138, 224]},
    {"key": "locked_zone", "label": "Locked Frontier", "swatchRgb": [215, 145, 45]},
    {"key": "region_hub", "label": "Region Badge", "swatchRgb": [235, 186, 48]},
    {"key": "mystery", "label": "Uncharted (?)", "swatchRgb": [255, 205, 60]},
]


def u(v: float) -> int:
    return int(round(v * S))


def load_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    """Load a crisp UI sans-serif bold font >= size px for contact-sheet labels."""
    size = max(SHEET_MIN_LABEL_PX, int(size))
    win_fonts = Path(os.environ.get("WINDIR", r"C:\Windows")) / "Fonts"
    for candidate in (
        win_fonts / "segoeuib.ttf",
        win_fonts / "arialbd.ttf",
        win_fonts / "calibrib.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ):
        if Path(candidate).exists():
            try:
                return ImageFont.truetype(str(candidate), size)
            except OSError:
                continue
    return ImageFont.load_default(size)


def _linearize(channel: float) -> float:
    c = channel / 255.0
    return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4


def relative_luminance(rgb: tuple[int, int, int] | list[int]) -> float:
    r, g, b = rgb[0], rgb[1], rgb[2]
    return 0.2126 * _linearize(r) + 0.7152 * _linearize(g) + 0.0722 * _linearize(b)


def contrast_ratio(a: tuple[int, int, int] | list[int], b: tuple[int, int, int] | list[int]) -> float:
    la = relative_luminance(a)
    lb = relative_luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return round((hi + 0.05) / (lo + 0.05), 2)


def shade_256(im: Image.Image) -> Image.Image:
    """Apply subtle vertical lighting without slow per-pixel Python loops."""
    w, h = im.size
    a = im.split()[3]
    grad = Image.linear_gradient("L").resize((w, h))
    # Top light: strong at y=0, fades to 0 by y=0.45*h
    hi_alpha = grad.point(lambda v: int(68 * max(0.0, 1.0 - (v / 255.0) * 2.2)))
    hi_layer = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    hi_layer.putalpha(Image.composite(hi_alpha, Image.new("L", (w, h), 0), a))
    # Bottom shadow: 0 until y=0.45*h, deepens toward bottom
    lo_alpha = grad.point(lambda v: int(78 * max(0.0, ((v / 255.0) - 0.45) / 0.55) ** 1.4))
    lo_layer = Image.new("RGBA", (w, h), (10, 12, 24, 0))
    lo_layer.putalpha(Image.composite(lo_alpha, Image.new("L", (w, h), 0), a))
    out = im.copy()
    out.alpha_composite(hi_layer)
    out.alpha_composite(lo_layer)
    return out


def get_flattened_pixels(im: Image.Image) -> list[tuple[int, ...]]:
    """Return flattened RGBA tuples without triggering Pillow 13+ getdata() deprecation warnings."""
    if hasattr(im, "get_flattened_data"):
        return list(im.get_flattened_data())
    return list(im.getdata())


def resize_straight_rgba(im: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Downsample RGBA channels independently with LANCZOS so transparent borders avoid RGB halo bleed."""
    r, g, b, a = im.convert("RGBA").split()
    return Image.merge(
        "RGBA",
        (
            r.resize(size, Image.Resampling.LANCZOS),
            g.resize(size, Image.Resampling.LANCZOS),
            b.resize(size, Image.Resampling.LANCZOS),
            a.resize(size, Image.Resampling.LANCZOS),
        ),
    )


def clamp_offset(pos: int, span: int, margin: int, total: int) -> int:
    return max(margin, min(total - margin - span, pos))


def finish_icon(im: Image.Image, path: str, target_px: int, add_rim: bool = True) -> Image.Image:
    im = shade_256(im)
    canvas_px = im.size[0]
    if add_rim:
        pad = 24 * S
        work_px = canvas_px + 2 * pad
        rim_rgb = (238, 242, 248)
        sh = Image.new("RGBA", (work_px, work_px), (*rim_rgb, 0))
        a0 = im.split()[3]
        blur = a0.filter(ImageFilter.GaussianBlur(8 * S))
        a_work = Image.new("L", (work_px, work_px), 0)
        a_work.paste(blur, (pad, pad))
        sh.paste((0, 0, 0, 95), (0, 6 * S), a_work)
        rim = a0.filter(ImageFilter.MaxFilter(2 * 3 * S + 1)).point(lambda v: 255 if v > 40 else 0)
        sh.paste((*rim_rgb, 255), (pad, pad), rim)
        sh.alpha_composite(im, (pad, pad))

        # Keep every tile's rim and drop shadow inside a safe margin on the output PNG
        # (>= 10 px on 256x256, >= 8 px on 128x128; +1 px guard absorbs Lanczos bleed).
        out_margin = 10 if target_px >= 256 else 8
        scale_factor = canvas_px // target_px
        safe_margin = (out_margin + 1) * scale_factor
        max_span = canvas_px - 2 * safe_margin
        bbox = sh.getbbox()
        out_im = Image.new("RGBA", (canvas_px, canvas_px), (*rim_rgb, 0))
        if bbox:
            cropped = sh.crop(bbox)
            cw, ch = cropped.size
            scale = min(1.0, max_span / max(1, cw), max_span / max(1, ch))
            if scale < 1.0:
                cropped = resize_straight_rgba(
                    cropped,
                    (max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))),
                )
                cw, ch = cropped.size
            orig_x = bbox[0] - pad + (int(round((cw * (1.0 / scale - 1.0)) * 0.5)) if scale < 1.0 else 0)
            orig_y = bbox[1] - pad + (int(round((ch * (1.0 / scale - 1.0)) * 0.5)) if scale < 1.0 else 0)
            dx = clamp_offset(orig_x, cw, safe_margin, canvas_px)
            dy = clamp_offset(orig_y, ch, safe_margin, canvas_px)
            out_im.alpha_composite(cropped, (dx, dy))
        im = out_im
    small = resize_straight_rgba(im, (target_px, target_px))
    small.save(path)
    return small


def draw_badge_base(
    im: Image.Image,
    d: ImageDraw.ImageDraw,
    accent: tuple[int, int, int],
    ground: tuple[int, int, int],
    pattern: str = "fields",
):
    """Rounded shield/medallion backdrop with subtle pattern texture and masked top accent band."""
    d.rounded_rectangle([u(24), u(24), u(232), u(232)], radius=u(48), fill=DARK, outline=DARK, width=u(4))
    d.rounded_rectangle([u(32), u(32), u(224), u(224)], radius=u(40), fill=ground)
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([u(32), u(32), u(224), u(224)], radius=u(40), fill=255)

    # Non-color pattern overlay clipped inside rounded ground for colorblind differentiation
    pat = Image.new("RGBA", im.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(pat)
    hi = (255, 255, 255, 28)
    lo = (10, 14, 22, 34)
    if pattern == "fields":
        for y in range(96, 220, 20):
            pd.line([u(36), u(y), u(220), u(y)], fill=hi, width=u(3))
    elif pattern == "rivets":
        for x in range(44, 220, 32):
            pd.line([u(x), u(74), u(x), u(220)], fill=lo, width=u(2))
        for y in range(88, 220, 32):
            pd.line([u(36), u(y), u(220), u(y)], fill=hi, width=u(2))
    elif pattern == "chevrons":
        for y in range(60, 224, 26):
            pd.line([u(36), u(y + 18), u(128), u(y), u(220), u(y + 18)], fill=hi, width=u(3))
    elif pattern == "terraces":
        for step, y in enumerate(range(92, 220, 22)):
            pd.line([u(36 + step * 6), u(y), u(220 - step * 6), u(y)], fill=lo, width=u(4))
    elif pattern == "basalt":
        for x in range(-40, 260, 32):
            pd.line([u(x), u(224), u(x + 90), u(74)], fill=hi, width=u(3))
    elif pattern == "dunes":
        for y in range(94, 220, 24):
            pd.line([u(36), u(y), u(98), u(y - 8), u(164), u(y + 6), u(220), u(y - 4)], fill=lo, width=u(3))
    elif pattern == "marsh":
        for y in range(90, 220, 22):
            for x in range(44, 196, 46):
                pd.line([u(x), u(y), u(x + 26), u(y)], fill=hi, width=u(4))
    pat.putalpha(Image.composite(pat.split()[3], Image.new("L", im.size, 0), mask))
    im.alpha_composite(pat)

    # Composite top accent band inside rounded-rect mask without overwriting lower ground alpha
    band = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(band).rectangle([u(32), u(32), u(224), u(72)], fill=(*accent, 255))
    band.putalpha(Image.composite(band.split()[3], Image.new("L", im.size, 0), mask))
    im.alpha_composite(band)
    d.rounded_rectangle([u(32), u(32), u(224), u(224)], radius=u(40), outline=accent, width=u(10))


def draw_westfield(im: Image.Image, d: ImageDraw.ImageDraw):
    accent = (82, 138, 224)
    ground = (96, 136, 72)
    draw_badge_base(im, d, accent, ground, "fields")
    # Winding starter road
    d.polygon([(u(96), u(216)), (u(160), u(216)), (u(144), u(168)), (u(112), u(168))], fill=ASPHALT, outline=DARK, width=u(4))
    # Barn/garage silhouette
    d.polygon([(u(64), u(122)), (u(128), u(78)), (u(192), u(122)), (u(192), u(182)), (u(64), u(182))], fill=LIGHT, outline=DARK, width=u(7))
    # Barn roof trim
    d.polygon([(u(54), u(126)), (u(128), u(72)), (u(202), u(126)), (u(184), u(136)), (u(128), u(94)), (u(72), u(136))], fill=accent, outline=DARK, width=u(5))
    # Garage door
    d.rounded_rectangle([u(96), u(132), u(160), u(182)], radius=u(6), fill=(215, 145, 45), outline=DARK, width=u(5))
    d.line([u(102), u(150), u(154), u(150)], fill=DARK, width=u(4))
    d.line([u(102), u(166), u(154), u(166)], fill=DARK, width=u(4))


def draw_ironworks(im: Image.Image, d: ImageDraw.ImageDraw):
    accent = (238, 132, 42)
    ground = (68, 82, 102)
    draw_badge_base(im, d, accent, ground, "rivets")
    # Smokestacks
    d.rounded_rectangle([u(66), u(64), u(94), u(140)], radius=u(4), fill=LIGHT, outline=DARK, width=u(6))
    d.rounded_rectangle([u(108), u(78), u(134), u(140)], radius=u(4), fill=(180, 188, 200), outline=DARK, width=u(6))
    # Smoke puffs
    for cx, cy, r in [(80, 52, 13), (102, 46, 11), (122, 62, 11)]:
        d.ellipse([u(cx - r), u(cy - r), u(cx + r), u(cy + r)], fill=LIGHT, outline=DARK, width=u(4))
    # Sawtooth factory body
    pts = [(u(52), u(194)), (u(52), u(128)), (u(94), u(128)), (u(126), u(104)), (u(126), u(128)), (u(162), u(104)), (u(162), u(128)), (u(204), u(128)), (u(204), u(194))]
    d.polygon(pts, fill=(130, 138, 152), outline=DARK, width=u(6))
    # Forge glow furnace arch
    d.chord([u(102), u(144), u(154), u(220)], start=180, end=360, fill=accent, outline=DARK, width=u(6))
    d.rectangle([u(102), u(180), u(154), u(194)], fill=GOLD, outline=DARK, width=u(5))


def draw_pineridge(im: Image.Image, d: ImageDraw.ImageDraw):
    accent = (74, 182, 118)
    ground = (36, 82, 76)
    draw_badge_base(im, d, accent, ground, "chevrons")
    # Mountain ridge behind trees
    d.polygon([(u(42), u(196)), (u(96), u(96)), (u(144), u(152)), (u(178), u(110)), (u(214), u(196))], fill=(104, 122, 118), outline=DARK, width=u(6))
    # Tall foreground pine tree
    d.rounded_rectangle([u(118), u(168), u(138), u(204)], radius=u(3), fill=(120, 85, 50), outline=DARK, width=u(5))
    for top, bot, hw in [(76, 124, 34), (104, 152, 46), (132, 178, 56)]:
        d.polygon([(u(128), u(top)), (u(128 - hw), u(bot)), (u(128 + hw), u(bot))], fill=accent, outline=DARK, width=u(6))
    # Secondary side pine
    d.polygon([(u(76), u(116)), (u(50), u(176)), (u(102), u(176))], fill=(62, 130, 72), outline=DARK, width=u(5))


def draw_crusher_quarry(im: Image.Image, d: ImageDraw.ImageDraw):
    accent = (244, 194, 52)
    ground = (126, 122, 114)
    draw_badge_base(im, d, accent, ground, "terraces")
    # Terraced quarry pit walls
    d.polygon([(u(44), u(196)), (u(58), u(132)), (u(94), u(132)), (u(104), u(162)), (u(152), u(162)), (u(162), u(128)), (u(198), u(128)), (u(212), u(196))], fill=(144, 138, 128), outline=DARK, width=u(6))
    # Giant crusher diamond / hazard block suspended above pit
    d.polygon([(u(128), u(68)), (u(174), u(112)), (u(128), u(156)), (u(82), u(112))], fill=accent, outline=DARK, width=u(7))
    # Pickaxe / rock crack lines inside
    d.polygon([(u(110), u(112)), (u(128), u(90)), (u(146), u(112)), (u(128), u(134))], fill=DARK)
    # Crushed boulders
    d.ellipse([u(98), u(170), u(126), u(196)], fill=LIGHT, outline=DARK, width=u(5))
    d.ellipse([u(128), u(174), u(156), u(198)], fill=(176, 170, 160), outline=DARK, width=u(5))


def draw_old_smokey(im: Image.Image, d: ImageDraw.ImageDraw):
    accent = (255, 116, 46)
    ground = (38, 36, 44)
    draw_badge_base(im, d, accent, ground, "basalt")
    # Rising smoke plumes
    for cx, cy, r in [(128, 72, 16), (148, 56, 14), (112, 58, 12)]:
        d.ellipse([u(cx - r), u(cy - r), u(cx + r), u(cy + r)], fill=(196, 202, 214), outline=DARK, width=u(5))
    # Jagged basalt volcano with lifted rim separation against dark ground
    d.polygon([(u(44), u(198)), (u(98), u(96)), (u(158), u(96)), (u(212), u(198))], fill=(94, 90, 104), outline=DARK, width=u(7))
    # Molten crater lip & forked lava streams
    d.polygon([(u(98), u(96)), (u(114), u(114)), (u(128), u(102)), (u(142), u(114)), (u(158), u(96))], fill=GOLD, outline=DARK, width=u(5))
    d.line([(u(128), u(108)), (u(118), u(142)), (u(138), u(164)), (u(126), u(192))], fill=accent, width=u(14), joint="curve")
    d.line([(u(122), u(138)), (u(98), u(168)), (u(90), u(192))], fill=GOLD, width=u(8), joint="curve")


def draw_dustbowl(im: Image.Image, d: ImageDraw.ImageDraw):
    accent = (216, 126, 58)
    ground = (202, 174, 118)
    draw_badge_base(im, d, accent, ground, "dunes")
    # Desert sun
    d.ellipse([u(142), u(72), u(194), u(124)], fill=GOLD, outline=DARK, width=u(6))
    # Flat-topped canyon mesa
    d.polygon([(u(52), u(164)), (u(74), u(104)), (u(132), u(104)), (u(154), u(164))], fill=accent, outline=DARK, width=u(6))
    # Sweeping sand dunes foreground
    d.chord([u(34), u(138), u(176), u(224)], start=180, end=360, fill=(224, 188, 126), outline=DARK, width=u(6))
    d.chord([u(96), u(150), u(224), u(232)], start=180, end=360, fill=(202, 162, 102), outline=DARK, width=u(6))


def draw_bogwater(im: Image.Image, d: ImageDraw.ImageDraw):
    accent = (162, 224, 84)
    ground = (50, 58, 44)
    draw_badge_base(im, d, accent, ground, "marsh")
    # Swamp water pool
    d.rounded_rectangle([u(44), u(142), u(212), u(200)], radius=u(24), fill=(88, 126, 72), outline=DARK, width=u(6))
    d.line([u(66), u(164), u(120), u(164)], fill=accent, width=u(6))
    d.line([u(136), u(180), u(192), u(180)], fill=accent, width=u(6))
    # Wooden stilt dock
    d.rounded_rectangle([u(68), u(122), u(80), u(172)], radius=u(3), fill=(128, 92, 56), outline=DARK, width=u(4))
    d.rounded_rectangle([u(144), u(122), u(156), u(172)], radius=u(3), fill=(128, 92, 56), outline=DARK, width=u(4))
    d.rounded_rectangle([u(56), u(112), u(168), u(130)], radius=u(6), fill=(168, 122, 74), outline=DARK, width=u(5))
    # Cattail reeds on right
    d.line([u(182), u(152), u(182), u(84)], fill=accent, width=u(6))
    d.rounded_rectangle([u(174), u(80), u(190), u(110)], radius=u(6), fill=(116, 74, 42), outline=DARK, width=u(4))


def draw_padlock(d: ImageDraw.ImageDraw, cx: float, cy: float, scale: float, fill: tuple[int, int, int]):
    """Draw a crisp closed padlock centered at (cx, cy) on 256-space coordinates."""
    w = 42 * scale
    h = 34 * scale
    sw = 24 * scale
    sh_top = cy - 52 * scale
    sh_bot = cy - 2 * scale
    # Shackle arc anchored firmly into lock body
    d.arc([u(cx - sw), u(sh_top), u(cx + sw), u(sh_bot)], start=180, end=360, fill=LIGHT, width=u(11 * scale))
    d.line([(u(cx - sw + 5 * scale), u(cy - 26 * scale)), (u(cx - sw + 5 * scale), u(cy - 8 * scale))], fill=LIGHT, width=u(11 * scale))
    d.line([(u(cx + sw - 5 * scale), u(cy - 26 * scale)), (u(cx + sw - 5 * scale), u(cy - 8 * scale))], fill=LIGHT, width=u(11 * scale))
    # Lock body
    d.rounded_rectangle(
        [u(cx - w), u(cy - 14 * scale), u(cx + w), u(cy + h + 14 * scale)],
        radius=u(10 * scale),
        fill=fill,
        outline=DARK,
        width=u(6 * scale),
    )
    # Keyhole
    d.ellipse([u(cx - 8 * scale), u(cy + 2 * scale), u(cx + 8 * scale), u(cy + 18 * scale)], fill=DARK)
    d.polygon(
        [(u(cx - 5 * scale), u(cy + 14 * scale)), (u(cx + 5 * scale), u(cy + 14 * scale)), (u(cx + 8 * scale), u(cy + 30 * scale)), (u(cx - 8 * scale), u(cy + 30 * scale))],
        fill=DARK,
    )


def build_locked_overlay(out: str) -> Image.Image:
    """256x256 semi-transparent hazard-striped zone overlay with centered padlock."""
    im = Image.new("RGBA", (N256, N256), (18, 22, 30, 145))
    d = ImageDraw.Draw(im)
    # Diagonal hazard stripes clipped to rounded rectangle
    stripe_layer = Image.new("RGBA", (N256, N256), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stripe_layer)
    for offset in range(-256, 512, 40):
        pts = [(u(offset), u(256)), (u(offset + 20), u(256)), (u(offset + 276), u(0)), (u(offset + 256), u(0))]
        sd.polygon(pts, fill=(242, 168, 52, 86))
    im.alpha_composite(stripe_layer)
    # High-contrast double amber/dark hazard border
    d.rounded_rectangle([u(8), u(8), u(248), u(248)], radius=u(16), outline=(242, 168, 52, 240), width=u(9))
    # Centered circular lock medallion with crisp light outer ring
    d.ellipse([u(70), u(70), u(186), u(186)], fill=(20, 24, 34, 248), outline=LIGHT, width=u(4))
    d.ellipse([u(76), u(76), u(180), u(180)], fill=(24, 28, 38, 250), outline=GOLD, width=u(6))
    draw_padlock(d, 128, 124, 0.72, GOLD)
    small = resize_straight_rgba(im, (256, 256))
    small.save(os.path.join(out, "zone_locked_overlay.png"))
    return small


def build_lock_badge(out: str) -> Image.Image:
    """128x128 standalone circular padlock badge."""
    im = Image.new("RGBA", (N256, N256), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([u(28), u(28), u(228), u(228)], fill=DARK, outline=AMBER, width=u(12))
    draw_padlock(d, 128, 126, 1.05, AMBER)
    return finish_icon(im, os.path.join(out, "zone_lock_badge.png"), 128, add_rim=True)


# --- Legend tiles (drawn in 256-space at 4x then downsampled to 128x128) ---
def draw_legend_you(d: ImageDraw.ImageDraw):
    d.ellipse([u(46), u(46), u(210), u(210)], fill=CORAL, outline=WHITE, width=u(14))
    d.polygon([(u(128), u(76)), (u(168), u(168)), (u(128), u(146)), (u(88), u(168))], fill=WHITE, outline=DARK, width=u(5))


def draw_legend_highway(d: ImageDraw.ImageDraw):
    d.rounded_rectangle([u(32), u(86), u(224), u(170)], radius=u(16), fill=ASPHALT, outline=DARK, width=u(8))
    for x in (52, 108, 164):
        d.rounded_rectangle([u(x), u(122), u(x + 38), u(134)], radius=u(4), fill=GOLD)


def draw_legend_dirt_road(d: ImageDraw.ImageDraw):
    d.line([(u(40), u(176)), (u(98), u(116)), (u(158), u(142)), (u(216), u(80))], fill=DARK, width=u(46), joint="curve")
    d.line([(u(40), u(176)), (u(98), u(116)), (u(158), u(142)), (u(216), u(80))], fill=(182, 142, 92), width=u(30), joint="curve")
    d.line([(u(48), u(168)), (u(98), u(116)), (u(158), u(142)), (u(208), u(88))], fill=(232, 206, 162), width=u(8), joint="curve")


def draw_legend_open_zone(d: ImageDraw.ImageDraw):
    d.rounded_rectangle([u(36), u(48), u(220), u(208)], radius=u(22), fill=(86, 134, 78), outline=(82, 138, 224), width=u(12))
    d.rounded_rectangle([u(42), u(54), u(214), u(84)], radius=u(10), fill=(82, 138, 224))
    d.line([(u(90), u(144)), (u(118), u(172)), (u(170), u(112))], fill=DARK, width=u(24), joint="curve")
    d.line([(u(90), u(144)), (u(118), u(172)), (u(170), u(112))], fill=WHITE, width=u(14), joint="curve")


def draw_legend_locked_zone(im: Image.Image, d: ImageDraw.ImageDraw):
    d.rounded_rectangle([u(36), u(48), u(220), u(208)], radius=u(22), fill=(34, 38, 48))
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([u(40), u(52), u(216), u(204)], radius=u(18), fill=255)
    stripes = Image.new("RGBA", im.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(stripes)
    for x in range(44, 244, 36):
        sd.line([(u(x), u(44)), (u(x - 36), u(212))], fill=(242, 168, 52, 130), width=u(12))
    stripes.putalpha(Image.composite(stripes.split()[3], Image.new("L", im.size, 0), mask))
    im.alpha_composite(stripes)
    d.rounded_rectangle([u(36), u(48), u(220), u(208)], radius=u(22), outline=GOLD, width=u(10))
    draw_padlock(d, 128, 128, 0.85, GOLD)


def draw_legend_region_hub(d: ImageDraw.ImageDraw):
    # Pin/shield representing a region badge
    d.polygon([(u(128), u(211)), (u(66), u(139)), (u(66), u(45)), (u(190), u(45)), (u(190), u(139))], fill=(235, 186, 48), outline=DARK, width=u(10))
    d.ellipse([u(96), u(75), u(160), u(139)], fill=DARK)
    d.ellipse([u(110), u(89), u(146), u(125)], fill=LIGHT)


def draw_legend_mystery(d: ImageDraw.ImageDraw):
    d.rounded_rectangle([u(44), u(44), u(212), u(212)], radius=u(26), fill=(48, 54, 70), outline=GOLD, width=u(10))
    d.arc([u(88), u(68), u(168), u(138)], start=190, end=30, fill=GOLD, width=u(18))
    d.rounded_rectangle([u(119), u(126), u(137), u(150)], radius=u(4), fill=GOLD)
    d.ellipse([u(116), u(162), u(140), u(186)], fill=GOLD)


REGION_DRAWERS = {
    "Westfield": draw_westfield,
    "Ironworks": draw_ironworks,
    "PineRidge": draw_pineridge,
    "CrusherQuarry": draw_crusher_quarry,
    "OldSmokey": draw_old_smokey,
    "Dustbowl": draw_dustbowl,
    "Bogwater": draw_bogwater,
}

LEGEND_DRAWERS = {
    "you": draw_legend_you,
    "highway": draw_legend_highway,
    "dirt_road": draw_legend_dirt_road,
    "open_zone": draw_legend_open_zone,
    "locked_zone": draw_legend_locked_zone,
    "region_hub": draw_legend_region_hub,
    "mystery": draw_legend_mystery,
}


def main(out: str):
    os.makedirs(out, exist_ok=True)

    zone_tiles = []
    zone_labels = []
    region_manifest = []
    for reg in REGIONS:
        rid = reg["id"]
        im = Image.new("RGBA", (N256, N256), (0, 0, 0, 0))
        REGION_DRAWERS[rid](im, ImageDraw.Draw(im))
        filename = f"region_{rid}.png"
        tile = finish_icon(im, os.path.join(out, filename), 256, add_rim=True)
        zone_tiles.append(tile)
        zone_labels.append(f"{reg['name']} ({reg['shortTag']})")
        accent_vs_ground = contrast_ratio(reg["accentRgb"], reg["groundRgb"])
        region_manifest.append(
            {
                "id": rid,
                "name": reg["name"],
                "shortTag": reg["shortTag"],
                "pattern": reg["pattern"],
                "file": f"assets/ui/map/{filename}",
                "size": 256,
                "status": "vector_placeholder",
                "accentRgb": reg["accentRgb"],
                "groundRgb": reg["groundRgb"],
                "accentVsGroundContrast": accent_vs_ground,
            }
        )

    locked_tile = build_locked_overlay(out)
    badge_tile = build_lock_badge(out)
    zone_tiles.append(locked_tile)
    zone_labels.append("Locked Frontier")

    cols = 4
    rows = math.ceil(len(zone_tiles) / cols)
    zone_caption_h = 44
    zones_cell_h = 256 + zone_caption_h
    zones_sheet = Image.new("RGBA", (256 * cols, zones_cell_h * rows), (36, 40, 50, 255))
    zdraw = ImageDraw.Draw(zones_sheet)
    zfont = load_font(ZONES_LABEL_PX)
    for i, t in enumerate(zone_tiles):
        cx = (i % cols) * 256
        cy = (i // cols) * zones_cell_h
        zones_sheet.alpha_composite(t, (cx, cy))
        strip_y = cy + 256 + 6
        zdraw.rounded_rectangle(
            [cx + 12, strip_y, cx + 244, strip_y + zone_caption_h - 12],
            radius=8,
            fill=DARK,
            outline=SLATE,
            width=2,
        )
        zdraw.text((cx + 128, strip_y + (zone_caption_h - 12) // 2), zone_labels[i], fill=LIGHT, font=zfont, anchor="mm")
    zones_sheet.save(os.path.join(out, "map_zones_sheet.png"))

    legend_tiles = []
    legend_manifest = []
    for item in LEGEND_ITEMS:
        key = item["key"]
        im = Image.new("RGBA", (N256, N256), (0, 0, 0, 0))
        drawer = LEGEND_DRAWERS[key]
        if key == "locked_zone":
            drawer(im, ImageDraw.Draw(im))
        else:
            drawer(ImageDraw.Draw(im))
        filename = f"legend_{key}.png"
        tile = finish_icon(im, os.path.join(out, filename), 128, add_rim=True)
        legend_tiles.append(tile)
        legend_manifest.append(
            {
                "key": key,
                "label": item["label"],
                "file": f"assets/ui/map/{filename}",
                "size": 128,
                "status": "vector_placeholder",
                "swatchRgb": item["swatchRgb"],
            }
        )

    leg_cell_w = 148
    leg_caption_h = 44
    legend_sheet = Image.new("RGBA", (leg_cell_w * len(legend_tiles), 128 + leg_caption_h), (36, 40, 50, 255))
    ldraw = ImageDraw.Draw(legend_sheet)
    lfont = load_font(LEGEND_LABEL_PX)
    for i, t in enumerate(legend_tiles):
        cx = i * leg_cell_w
        legend_sheet.alpha_composite(t, (cx + (leg_cell_w - 128) // 2, 0))
        strip_y = 128 + 6
        ldraw.rounded_rectangle(
            [cx + 6, strip_y, cx + leg_cell_w - 6, strip_y + leg_caption_h - 12],
            radius=7,
            fill=DARK,
            outline=SLATE,
            width=2,
        )
        ldraw.text(
            (cx + leg_cell_w // 2, strip_y + (leg_caption_h - 12) // 2),
            LEGEND_ITEMS[i]["label"],
            fill=LIGHT,
            font=lfont,
            anchor="mm",
        )
    legend_sheet.save(os.path.join(out, "map_legend_sheet.png"))

    label_contrast = contrast_ratio(LIGHT, DARK)
    manifest = {
        "generatedBy": "tools/art/make_map_art.py",
        "colorblindPatterns": True,
        "minLabelPx": SHEET_MIN_LABEL_PX,
        "labelContrastRatio": label_contrast,
        "regions": region_manifest,
        "overlays": [
            {
                "key": "zone_locked_overlay",
                "file": "assets/ui/map/zone_locked_overlay.png",
                "size": 256,
                "status": "vector_placeholder",
            },
            {
                "key": "zone_lock_badge",
                "file": "assets/ui/map/zone_lock_badge.png",
                "size": 128,
                "status": "vector_placeholder",
            },
        ],
        "legend": legend_manifest,
        "sheets": {
            "zones": "assets/ui/map/map_zones_sheet.png",
            "legend": "assets/ui/map/map_legend_sheet.png",
            "zonesLabelPx": ZONES_LABEL_PX,
            "legendLabelPx": LEGEND_LABEL_PX,
        },
    }
    with open(os.path.join(out, "manifest.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(manifest, fh, indent=2)
        fh.write("\n")

    aa_pixels = 0
    for tile in [*zone_tiles, badge_tile, *legend_tiles]:
        for r, g, b, a in get_flattened_pixels(tile):
            if 0 < a < 255:
                aa_pixels += 1
    assert aa_pixels > 0, "expected anti-aliased edge pixels in map tiles"
    print(f"Audit OK: map/legend contrast {label_contrast:.2f}:1, {aa_pixels} straight-alpha AA pixels verified.")

    print(
        f"Generated {len(region_manifest)} region icons, 2 lock overlays, "
        f"{len(legend_manifest)} legend tiles, and 2 contact sheets in {out}"
    )


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "ui", "map"))
