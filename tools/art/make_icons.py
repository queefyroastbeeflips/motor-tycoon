"""UI icon set for Motor Tycoon. Flat vector style drawn with PIL at 4x then downsampled.
Usage: python3 tools/art/make_icons.py OUTDIR   -> 256x256 transparent PNGs + contact sheet.
Palette matches the game: warm orange accent, dark slate base."""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter

S = 4
N = 256 * S
ORANGE, DARK, STEEL, LIGHT, BLUE, COPPER, GOLD, GLASS = (
    (255, 140, 40), (38, 42, 52), (150, 160, 175), (235, 238, 242), (70, 150, 220), (220, 128, 64), (250, 200, 50), (150, 210, 240))
SHEET_BG_RGB = (44, 48, 60)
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
    """Resample RGB and Alpha independently with LANCZOS so straight-alpha outer edges keep exact rim RGB."""
    rgb = im.convert("RGB").resize(size, Image.Resampling.LANCZOS)
    alpha = im.split()[3].resize(size, Image.Resampling.LANCZOS)
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return out


def canvas():
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def shade(im):
    """Soft top light and bottom shadow inside the icon plus a thin top-left highlight, so flat fills read as volume."""
    a = im.split()[3]
    g_col = Image.new("RGBA", (1, N), (0, 0, 0, 0))
    px = g_col.load()
    for y in range(N):
        t = y / (N - 1)
        px[0, y] = (255, 255, 255, int(85 * max(0.0, 1 - t * 2.2))) if t < 0.45 else (10, 10, 30, int(95 * max(0.0, (t - 0.45) / 0.55) ** 1.4))
    g = g_col.resize((N, N), Image.Resampling.NEAREST)
    g.putalpha(Image.composite(g.split()[3], Image.new("L", im.size, 0), a))
    out = im.copy()
    out.alpha_composite(g)
    # highlight: pixels whose up-left neighbour is transparent, thin and bright
    shifted = Image.new("L", im.size, 0)
    shifted.paste(a, (5 * S, 5 * S))
    edge = Image.composite(Image.new("L", im.size, 0), a, shifted.point(lambda v: 255 if v > 40 else 0)).point(lambda v: 150 if v > 40 else 0)
    hi = Image.new("RGBA", im.size, (255, 255, 255, 0))
    hi.putalpha(edge)
    out.alpha_composite(hi)
    return out


RIM_RGB = (236, 240, 247)


def clean_fg_edges(im: Image.Image) -> Image.Image:
    """Ensure transparent foreground pixels carry RIM_RGB so Roblox bilinear sampling adds no dark fringe."""
    out = im.copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                px[x, y] = (RIM_RGB[0], RIM_RGB[1], RIM_RGB[2], 0)
    return out


def finish(im, name, out):
    im = shade(im)
    pad = 24 * S
    work_n = N + 2 * pad
    a0 = im.split()[3]
    a = a0.filter(ImageFilter.GaussianBlur(10 * S))
    a_work = Image.new("L", (work_n, work_n), 0)
    a_work.paste(a, (pad, pad))

    # Render drop shadow and rimmed foreground on separate layers so bright outer rim AA never blends with (0,0,0,0).
    shadow_work = Image.new("RGBA", (work_n, work_n), (0, 0, 0, 0))
    shadow_work.paste((0, 0, 0, 110), (0, 8 * S), a_work)

    fg_work = Image.new("RGBA", (work_n, work_n), (RIM_RGB[0], RIM_RGB[1], RIM_RGB[2], 0))
    rim = a0.filter(ImageFilter.MaxFilter(2 * 3 * S + 1)).point(lambda v: 255 if v > 40 else 0)
    fg_work.paste((RIM_RGB[0], RIM_RGB[1], RIM_RGB[2], 255), (pad, pad), rim)
    fg_work.alpha_composite(im, (pad, pad))

    combined_work = shadow_work.copy()
    combined_work.alpha_composite(fg_work, (0, 0))

    # Keep every tile's rim and drop shadow safely inside a >=10 px border on the 256x256 output.
    safe_margin = 10 * S
    max_span = N - 2 * safe_margin
    bbox = combined_work.getbbox()
    shadow_out = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    fg_out = Image.new("RGBA", (N, N), (RIM_RGB[0], RIM_RGB[1], RIM_RGB[2], 0))
    if bbox:
        sh_crop = shadow_work.crop(bbox)
        fg_crop = fg_work.crop(bbox)
        cw, ch = fg_crop.size
        scale = min(1.0, max_span / max(1, cw), max_span / max(1, ch))
        if scale < 1.0:
            new_sz = (max(1, int(round(cw * scale))), max(1, int(round(ch * scale))))
            sh_crop = sh_crop.resize(new_sz, Image.Resampling.LANCZOS)
            fg_crop = resize_straight_rgba(fg_crop, new_sz)
            cw, ch = fg_crop.size
        dx = clamp_offset(bbox[0] - pad + int(round((cw * (1.0 / scale - 1.0)) * 0.5)) if scale < 1.0 else bbox[0] - pad, cw, safe_margin, N)
        dy = clamp_offset(bbox[1] - pad + int(round((ch * (1.0 / scale - 1.0)) * 0.5)) if scale < 1.0 else bbox[1] - pad, ch, safe_margin, N)
        shadow_out.alpha_composite(sh_crop, (dx, dy))
        fg_out.alpha_composite(fg_crop, (dx, dy))

    sh_small = shadow_out.resize((256, 256), Image.Resampling.LANCZOS)
    fg_small = clean_fg_edges(resize_straight_rgba(fg_out, (256, 256)))
    out_im = sh_small
    out_im.alpha_composite(fg_small, (0, 0))
    out_im.save(os.path.join(out, name + ".png"))
    return out_im


def clamp_offset(pos, span, margin, total):
    return max(margin, min(total - margin - span, pos))


def u(v):
    return int(v * S)


def circle(d, cx, cy, r, fill, outline=None, w=0):
    d.ellipse([u(cx - r), u(cy - r), u(cx + r), u(cy + r)], fill=fill, outline=outline, width=u(w))


def rrect(d, x0, y0, x1, y1, r, fill, outline=None, w=0):
    d.rounded_rectangle([u(x0), u(y0), u(x1), u(y1)], radius=u(r), fill=fill, outline=outline, width=u(w))


def engine(d):
    rrect(d, 70, 100, 190, 180, 14, STEEL, DARK, 6)
    for i in range(4):
        rrect(d, 82 + i * 28, 70, 102 + i * 28, 108, 6, ORANGE, DARK, 5)
    rrect(d, 40, 125, 72, 155, 6, (70, 76, 92), DARK, 4)
    rrect(d, 190, 118, 216, 162, 6, (70, 76, 92), DARK, 4)
    circle(d, 130, 140, 20, LIGHT, DARK, 6)
    circle(d, 130, 140, 7, DARK)


def door(d):
    d.polygon([(u(60), u(190)), (u(60), u(110)), (u(95), u(60)), (u(200), u(60)), (u(200), u(190))], fill=BLUE, outline=DARK, width=u(6))
    d.polygon([(u(80), u(110)), (u(100), u(78)), (u(180), u(78)), (u(180), u(110))], fill=GLASS, outline=DARK, width=u(5))
    rrect(d, 150, 128, 184, 140, 5, LIGHT, DARK, 4)


def hood(d):
    d.polygon([(u(40), u(170)), (u(70), u(95)), (u(190), u(95)), (u(220), u(170))], fill=ORANGE, outline=DARK, width=u(6))
    d.line([u(128), u(100), u(128), u(165)], fill=DARK, width=u(5))
    rrect(d, 100, 150, 156, 175, 6, DARK)


def wheel(d):
    circle(d, 128, 128, 80, (70, 76, 92), DARK, 6)
    circle(d, 128, 128, 52, STEEL, LIGHT, 4)
    for i in range(5):
        a = math.radians(i * 72 - 90)
        d.line([u(128), u(128), u(128 + 44 * math.cos(a)), u(128 + 44 * math.sin(a))], fill=DARK, width=u(9))
    circle(d, 128, 128, 12, ORANGE, DARK, 4)


def glass(d):
    d.polygon([(u(55), u(185)), (u(85), u(75)), (u(195), u(75)), (u(205), u(185))], fill=GLASS, outline=DARK, width=u(6))
    d.line([u(105), u(170), u(135), u(90)], fill=LIGHT, width=u(9))
    d.line([u(135), u(170), u(155), u(115)], fill=LIGHT, width=u(5))


def seats(d):
    rrect(d, 75, 50, 140, 150, 20, ORANGE, DARK, 6)
    rrect(d, 75, 130, 185, 180, 16, ORANGE, DARK, 6)
    rrect(d, 92, 182, 108, 212, 4, STEEL, DARK, 4)
    rrect(d, 152, 182, 168, 212, 4, STEEL, DARK, 4)


def steel(d):
    d.polygon([(u(50), u(95)), (u(170), u(80)), (u(210), u(115)), (u(90), u(135))], fill=LIGHT, outline=DARK, width=u(5))
    d.polygon([(u(50), u(95)), (u(90), u(135)), (u(90), u(170)), (u(50), u(130))], fill=STEEL, outline=DARK, width=u(5))
    d.polygon([(u(90), u(135)), (u(210), u(115)), (u(210), u(150)), (u(90), u(170))], fill=(110, 120, 135), outline=DARK, width=u(5))


def wire(d):
    for k, c in enumerate((COPPER, (225, 150, 80))):
        pts = [(u(45 + 170 * i / 120), u(128 + (-18 if k == 0 else 18) + 32 * math.sin(i / 120 * 6.28))) for i in range(121)]
        d.line(pts, fill=DARK, width=u(30), joint="curve")
    for k, c in enumerate((COPPER, (225, 150, 80))):
        pts = [(u(45 + 170 * i / 120), u(128 + (-18 if k == 0 else 18) + 32 * math.sin(i / 120 * 6.28))) for i in range(121)]
        d.line(pts, fill=c, width=u(18), joint="curve")
    rrect(d, 30, 108, 60, 148, 6, DARK)
    rrect(d, 200, 108, 230, 148, 6, DARK)


def bundle(d):
    for i in range(3):
        rrect(d, 55 + i * 4, 70 + i * 36, 205 - i * 4, 100 + i * 36, 6, STEEL if i % 2 == 0 else LIGHT, DARK, 5)
    for x in (95, 160):
        rrect(d, x, 60, x + 12, 190, 3, ORANGE, DARK, 3)


def cube(d):
    d.polygon([(u(128), u(45)), (u(205), u(88)), (u(128), u(131)), (u(51), u(88))], fill=LIGHT, outline=DARK, width=u(5))
    d.polygon([(u(51), u(88)), (u(128), u(131)), (u(128), u(215)), (u(51), u(170))], fill=ORANGE, outline=DARK, width=u(5))
    d.polygon([(u(128), u(131)), (u(205), u(88)), (u(205), u(170)), (u(128), u(215))], fill=(200, 100, 20), outline=DARK, width=u(5))


def coins(d):
    for i, (x, y) in enumerate(((95, 170), (150, 150), (115, 105))):
        circle(d, x, y + 12, 52, (190, 140, 20), DARK, 5)
        circle(d, x, y, 52, GOLD, DARK, 5)
        circle(d, x, y, 34, None, (190, 140, 20), 6)


def gear(d):
    cx = cy = 128
    pts = []
    for i in range(16):
        a0 = math.radians(i * 22.5)
        r = 88 if i % 2 == 0 else 66
        for da in (-9, 9):
            pts.append((u(cx + r * math.cos(a0 + math.radians(da))), u(cy + r * math.sin(a0 + math.radians(da)))))
    d.polygon(pts, fill=STEEL, outline=DARK, width=u(6))
    circle(d, cx, cy, 30, (0, 0, 0, 0), DARK, 6)
    d.ellipse([u(98), u(98), u(158), u(158)], fill=(0, 0, 0, 0))


def mixed_scrap(d):
    rrect(d, 52, 130, 148, 194, 10, STEEL, DARK, 5)
    d.polygon([(u(110), u(80)), (u(196), u(96)), (u(178), u(156)), (u(96), u(142))], fill=COPPER, outline=DARK, width=u(5))
    circle(d, 168, 178, 34, ORANGE, DARK, 5)
    circle(d, 168, 178, 12, DARK)


def aluminium(d):
    d.polygon([(u(52), u(104)), (u(168), u(78)), (u(208), u(110)), (u(92), u(140))], fill=(242, 246, 252), outline=DARK, width=u(5))
    d.polygon([(u(52), u(104)), (u(92), u(140)), (u(92), u(176)), (u(52), u(140))], fill=(185, 200, 218), outline=DARK, width=u(5))
    d.polygon([(u(92), u(140)), (u(208), u(110)), (u(208), u(146)), (u(92), u(176))], fill=(140, 160, 185), outline=DARK, width=u(5))


def copper_bundle(d):
    for i in range(3):
        rrect(d, 55 + i * 4, 70 + i * 36, 205 - i * 4, 100 + i * 36, 6, COPPER if i % 2 == 0 else (225, 145, 80), DARK, 5)
    for x in (95, 160):
        rrect(d, x, 60, x + 12, 190, 3, GOLD, DARK, 3)


def aluminium_bundle(d):
    for i in range(3):
        rrect(d, 55 + i * 4, 70 + i * 36, 205 - i * 4, 100 + i * 36, 6, (215, 228, 244) if i % 2 == 0 else LIGHT, DARK, 5)
    for x in (95, 160):
        rrect(d, x, 60, x + 12, 190, 3, BLUE, DARK, 3)


def chrome_trim(d):
    d.polygon([(u(44), u(162)), (u(96), u(86)), (u(212), u(86)), (u(188), u(118)), (u(112), u(118)), (u(76), u(174))], fill=LIGHT, outline=DARK, width=u(5))
    d.line([u(98), u(96), u(198), u(96)], fill=GLASS, width=u(6))


def gold_wire(d):
    for k, c in enumerate((GOLD, (255, 230, 120))):
        pts = [(u(45 + 170 * i / 120), u(128 + (-18 if k == 0 else 18) + 32 * math.sin(i / 120 * 6.28))) for i in range(121)]
        d.line(pts, fill=DARK, width=u(30), joint="curve")
    for k, c in enumerate((GOLD, (255, 230, 120))):
        pts = [(u(45 + 170 * i / 120), u(128 + (-18 if k == 0 else 18) + 32 * math.sin(i / 120 * 6.28))) for i in range(121)]
        d.line(pts, fill=c, width=u(18), joint="curve")
    rrect(d, 30, 108, 60, 148, 6, DARK)
    rrect(d, 200, 108, 230, 148, 6, DARK)


def vintage_badge(d):
    d.polygon([(u(68), u(64)), (u(188), u(64)), (u(208), u(124)), (u(128), u(204)), (u(48), u(124))], fill=GOLD, outline=DARK, width=u(6))
    d.polygon([(u(86), u(84)), (u(170), u(84)), (u(184), u(122)), (u(128), u(178)), (u(72), u(122))], fill=ORANGE, outline=DARK, width=u(4))
    circle(d, 128, 120, 18, LIGHT, DARK, 4)


def spectral_chrome(d):
    d.polygon([(u(128), u(48)), (u(196), u(128)), (u(128), u(208)), (u(60), u(128))], fill=(120, 235, 250), outline=DARK, width=u(6))
    d.polygon([(u(128), u(74)), (u(168), u(128)), (u(128), u(182)), (u(88), u(128))], fill=LIGHT, outline=DARK, width=u(4))


def bed(d):
    rrect(d, 44, 114, 212, 186, 10, BLUE, DARK, 6)
    rrect(d, 58, 92, 198, 122, 6, STEEL, DARK, 5)
    rrect(d, 64, 134, 192, 152, 4, DARK)


def bumper(d):
    rrect(d, 40, 118, 216, 166, 12, STEEL, DARK, 6)
    rrect(d, 74, 88, 182, 124, 8, (70, 76, 92), DARK, 5)
    rrect(d, 56, 132, 82, 152, 4, ORANGE, DARK, 3)
    rrect(d, 174, 132, 200, 152, 4, ORANGE, DARK, 3)


def rack(d):
    rrect(d, 46, 136, 210, 166, 8, (70, 76, 92), DARK, 5)
    for x in (68, 108, 148, 178):
        rrect(d, x, 102, x + 20, 132, 6, GOLD, DARK, 4)


def frame_part(d):
    rrect(d, 44, 82, 212, 106, 6, STEEL, DARK, 5)
    rrect(d, 44, 150, 212, 174, 6, STEEL, DARK, 5)
    for x in (74, 122, 170):
        rrect(d, x, 98, x + 16, 158, 4, (110, 120, 135), DARK, 4)


def electrical(d):
    rrect(d, 64, 80, 192, 180, 14, COPPER, DARK, 6)
    for y in (100, 126, 152):
        rrect(d, 76, y, 180, y + 14, 4, GOLD, DARK, 3)
    rrect(d, 102, 54, 120, 82, 4, LIGHT, DARK, 4)
    rrect(d, 136, 54, 154, 82, 4, LIGHT, DARK, 4)


def torch(d):
    rrect(d, 52, 146, 152, 184, 10, ORANGE, DARK, 5)
    d.polygon([(u(144), u(152)), (u(188), u(108)), (u(204), u(124)), (u(160), u(168))], fill=STEEL, outline=DARK, width=u(5))
    d.polygon([(u(192), u(108)), (u(220), u(70)), (u(214), u(122))], fill=GOLD, outline=DARK, width=u(4))


def winch(d):
    circle(d, 114, 118, 48, STEEL, DARK, 6)
    circle(d, 114, 118, 20, ORANGE, DARK, 4)
    d.line([(u(148), u(146)), (u(192), u(190))], fill=DARK, width=u(14))
    d.arc([u(160), u(158), u(220), u(216)], start=280, end=180, fill=ORANGE, width=u(16))


def bolt(d):
    pts = [(u(128), u(52)), (u(194), u(90)), (u(194), u(166)), (u(128), u(204)), (u(62), u(166)), (u(62), u(90))]
    d.polygon(pts, fill=GOLD, outline=DARK, width=u(6))
    circle(d, 128, 128, 34, (210, 155, 25), DARK, 5)
    circle(d, 128, 128, 16, DARK)


def _tire(d, cx, cy, r_tire, r_rim, hub_color=ORANGE, lugs=0, paddle=False):
    if lugs > 0:
        for i in range(lugs):
            a = math.radians(i * (360.0 / lugs))
            if paddle:
                # Swept sand-paddle scoops around the rear buggy tire
                tx = cx + (r_tire + 5) * math.cos(a)
                ty = cy + (r_tire + 5) * math.sin(a)
                px = -math.sin(a) * 5
                py = math.cos(a) * 5
                bx = cx + (r_tire - 4) * math.cos(a)
                by = cy + (r_tire - 4) * math.sin(a)
                d.polygon(
                    [
                        (u(bx - px), u(by - py)),
                        (u(tx - px * 0.6), u(ty - py * 0.6)),
                        (u(tx + px * 0.6), u(ty + py * 0.6)),
                        (u(bx + px), u(by + py)),
                    ],
                    fill=DARK,
                )
            else:
                lx = cx + (r_tire + 1) * math.cos(a)
                ly = cy + (r_tire + 1) * math.sin(a)
                circle(d, lx, ly, 5.5, DARK)
    circle(d, cx, cy, r_tire, (70, 76, 92), DARK, 5)
    circle(d, cx, cy, r_rim, STEEL, DARK, 4)
    circle(d, cx, cy, max(5, r_rim * 0.4), hub_color, DARK, 3)


def _cage_tube(d, pts, w_outer=11, w_inner=5, color=STEEL):
    d.line([(u(x), u(y)) for x, y in pts], fill=DARK, width=u(w_outer), joint="curve")
    d.line([(u(x), u(y)) for x, y in pts], fill=color, width=u(w_inner), joint="curve")


def recovery_buggy(d):
    # Open tubular roll-cage with seat back inside
    rrect(d, 86, 92, 108, 124, 5, ORANGE, DARK, 4)
    _cage_tube(d, [(50, 134), (72, 76), (146, 76), (180, 124)])
    _cage_tube(d, [(112, 76), (112, 126)], w_outer=10, w_inner=4)
    _cage_tube(d, [(72, 76), (48, 134)], w_outer=10, w_inner=4)
    # Amber roof lightbar
    rrect(d, 94, 58, 138, 74, 4, GOLD, DARK, 4)
    rrect(d, 102, 62, 114, 70, 2, ORANGE)
    rrect(d, 118, 62, 130, 70, 2, ORANGE)
    # Compact off-road buggy body tub
    d.polygon(
        [(u(40), u(134)), (u(62), u(120)), (u(168), u(120)), (u(196), u(134)), (u(196), u(160)), (u(40), u(160))],
        fill=BLUE,
        outline=DARK,
        width=u(5),
    )
    rrect(d, 88, 130, 152, 146, 4, STEEL, DARK, 3)
    # Compact front winch & hook on nose
    rrect(d, 190, 136, 212, 156, 4, STEEL, DARK, 4)
    circle(d, 210, 146, 11, ORANGE, DARK, 4)
    circle(d, 210, 146, 4, DARK)
    # Knobby tires
    _tire(d, 72, 166, 31, 15, ORANGE, lugs=10)
    _tire(d, 170, 166, 31, 15, ORANGE, lugs=10)


def heavy_wrecker(d):
    # Raised crane boom & hydraulic cylinder at rear
    _cage_tube(d, [(106, 136), (76, 94)], w_outer=11, w_inner=5, color=STEEL)
    d.polygon(
        [(u(44), u(52)), (u(56), u(42)), (u(138), u(120)), (u(122), u(134))],
        fill=ORANGE,
        outline=DARK,
        width=u(5),
    )
    d.polygon(
        [(u(32), u(42)), (u(48), u(42)), (u(54), u(56)), (u(36), u(56))],
        fill=STEEL,
        outline=DARK,
        width=u(4),
    )
    # Cable and tow hook
    d.line([(u(40), u(56)), (u(40), u(96))], fill=DARK, width=u(5))
    d.arc([u(28), u(94), u(52), u(118)], start=30, end=270, fill=DARK, width=u(9))
    d.arc([u(29), u(95), u(51), u(117)], start=40, end=260, fill=GOLD, width=u(5))
    # Heavy rear utility deck & side lockers
    rrect(d, 44, 130, 144, 166, 6, STEEL, DARK, 5)
    rrect(d, 58, 140, 126, 158, 4, ORANGE, DARK, 3)
    # Exhaust stack & heavy cab
    rrect(d, 130, 66, 140, 132, 3, STEEL, DARK, 4)
    d.polygon(
        [(u(140), u(166)), (u(140), u(78)), (u(184), u(78)), (u(200), u(108)), (u(218), u(116)), (u(218), u(166))],
        fill=ORANGE,
        outline=DARK,
        width=u(5),
    )
    d.polygon(
        [(u(152), u(88)), (u(178), u(88)), (u(192), u(112)), (u(152), u(112))],
        fill=GLASS,
        outline=DARK,
        width=u(4),
    )
    rrect(d, 152, 66, 174, 78, 3, GOLD, DARK, 3)
    rrect(d, 206, 146, 224, 164, 4, STEEL, DARK, 4)
    # Twin rear axles + front wheel
    _tire(d, 62, 174, 22, 10, GOLD)
    _tire(d, 108, 174, 22, 10, GOLD)
    _tire(d, 184, 174, 24, 11, GOLD)


def rollback_wrecker(d):
    # Lower chassis rail
    rrect(d, 62, 148, 212, 166, 5, (70, 76, 92), DARK, 5)
    # Tilted steel rollback deck & rear loading ramp
    d.polygon(
        [(u(34), u(164)), (u(140), u(108)), (u(148), u(124)), (u(42), u(180))],
        fill=STEEL,
        outline=DARK,
        width=u(5),
    )
    d.polygon(
        [(u(24), u(178)), (u(40), u(168)), (u(44), u(180)), (u(26), u(188))],
        fill=ORANGE,
        outline=DARK,
        width=u(4),
    )
    d.line([(u(42), u(164)), (u(136), u(114))], fill=LIGHT, width=u(4))
    # Deck winch & cable
    circle(d, 134, 106, 12, ORANGE, DARK, 4)
    circle(d, 134, 106, 4, DARK)
    d.line([(u(124), u(112)), (u(72), u(140))], fill=DARK, width=u(4))
    # Rollback cab
    d.polygon(
        [(u(146), u(166)), (u(146), u(86)), (u(186), u(86)), (u(202), u(114)), (u(218), u(122)), (u(218), u(166))],
        fill=BLUE,
        outline=DARK,
        width=u(5),
    )
    d.polygon(
        [(u(156), u(96)), (u(180), u(96)), (u(194), u(118)), (u(156), u(118))],
        fill=GLASS,
        outline=DARK,
        width=u(4),
    )
    rrect(d, 156, 74, 176, 86, 3, GOLD, DARK, 3)
    rrect(d, 206, 146, 224, 164, 4, STEEL, DARK, 4)
    # Wheels
    _tire(d, 78, 174, 24, 11, ORANGE)
    _tire(d, 184, 174, 24, 11, ORANGE)


def dump_truck(d):
    # Chassis & hydraulic dump ram
    rrect(d, 50, 148, 212, 166, 5, (70, 76, 92), DARK, 5)
    _cage_tube(d, [(128, 152), (96, 114)], w_outer=11, w_inner=5, color=STEEL)
    # Angled quarry dump hopper bed with cab canopy overhang
    d.polygon(
        [
            (u(32), u(144)),
            (u(136), u(112)),
            (u(142), u(56)),
            (u(174), u(46)),
            (u(174), u(60)),
            (u(126), u(72)),
            (u(42), u(100)),
        ],
        fill=GOLD,
        outline=DARK,
        width=u(5),
    )
    for x0, y0, x1, y1 in ((62, 102, 68, 130), (92, 92, 98, 120), (120, 82, 126, 110)):
        d.line([(u(x0), u(y0)), (u(x1), u(y1))], fill=ORANGE, width=u(6))
    # Quarry cab
    d.polygon(
        [(u(144), u(166)), (u(144), u(90)), (u(186), u(90)), (u(198), u(118)), (u(218), u(124)), (u(218), u(166))],
        fill=ORANGE,
        outline=DARK,
        width=u(5),
    )
    d.polygon(
        [(u(156), u(100)), (u(180), u(100)), (u(190), u(120)), (u(156), u(120))],
        fill=GLASS,
        outline=DARK,
        width=u(4),
    )
    rrect(d, 206, 144, 224, 166, 4, STEEL, DARK, 4)
    # Rugged quarry tires
    _tire(d, 76, 172, 29, 13, GOLD, lugs=10)
    _tire(d, 182, 172, 29, 13, GOLD, lugs=10)


def dune_buggy(d):
    # Open sweeping desert roll-frame
    _cage_tube(d, [(66, 150), (92, 78), (140, 78), (196, 142)])
    _cage_tube(d, [(92, 78), (112, 140)], w_outer=10, w_inner=4)
    _cage_tube(d, [(140, 78), (132, 134)], w_outer=10, w_inner=4)
    # Visible coilover suspension shocks (rear & front)
    _cage_tube(d, [(92, 98), (68, 152)], w_outer=11, w_inner=5, color=GOLD)
    _cage_tube(d, [(158, 114), (184, 158)], w_outer=11, w_inner=5, color=GOLD)
    # Lightweight desert orange body shell
    d.polygon(
        [(u(72), u(156)), (u(94), u(126)), (u(154), u(126)), (u(206), u(146)), (u(198), u(162)), (u(72), u(162))],
        fill=ORANGE,
        outline=DARK,
        width=u(5),
    )
    d.polygon(
        [(u(108), u(136)), (u(150), u(136)), (u(178), u(148)), (u(108), u(148))],
        fill=GOLD,
        outline=DARK,
        width=u(3),
    )
    # Rear exhaust stinger
    d.line([(u(52), u(128)), (u(76), u(138))], fill=DARK, width=u(8))
    d.line([(u(52), u(128)), (u(76), u(138))], fill=STEEL, width=u(4))
    # Huge rear sand-paddle tire + nimble front desert tire
    _tire(d, 68, 162, 35, 16, GOLD, lugs=9, paddle=True)
    _tire(d, 186, 170, 24, 11, GOLD)


ICONS = dict(
    Engine=engine,
    Door=door,
    Hood=hood,
    Wheel=wheel,
    Glass=glass,
    Seats=seats,
    SteelSheet=steel,
    CopperWire=wire,
    Bundle=bundle,
    Cube=cube,
    Coins=coins,
    Gear=gear,
    MixedScrap=mixed_scrap,
    Aluminium=aluminium,
    CopperBundle=copper_bundle,
    AluminiumBundle=aluminium_bundle,
    ChromeTrim=chrome_trim,
    GoldWire=gold_wire,
    VintageBadge=vintage_badge,
    SpectralChrome=spectral_chrome,
    Bed=bed,
    Bumper=bumper,
    Rack=rack,
    Frame=frame_part,
    Electrical=electrical,
    Torch=torch,
    Winch=winch,
    Bolts=bolt,
    RecoveryBuggy=recovery_buggy,
    HeavyWrecker=heavy_wrecker,
    RollbackWrecker=rollback_wrecker,
    DumpTruck=dump_truck,
    DuneBuggy=dune_buggy,
)


def audit_icons(out):
    errors = []
    accents = {
        "ORANGE": ORANGE,
        "STEEL": STEEL,
        "LIGHT": LIGHT,
        "BLUE": BLUE,
        "COPPER": COPPER,
        "GOLD": GOLD,
        "GLASS": GLASS,
        "RIM": RIM_RGB,
        "SPECTRAL": (120, 235, 250),
        "COPPER_ALT": (225, 150, 80),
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
                errors.append(f"Icon accent {cname} on {sname} contrast {ratio:.2f} < {MIN_LUMINANCE_CONTRAST}")
    rim_dark_ratio = contrast_ratio(RIM_RGB, DARK)
    if rim_dark_ratio < MIN_LUMINANCE_CONTRAST:
        errors.append(f"Icon RIM on DARK contrast {rim_dark_ratio:.2f} < {MIN_LUMINANCE_CONTRAST}")

    for name in ICONS:
        path = os.path.join(out, f"icon_{name}.png")
        with Image.open(path) as img:
            if img.mode != "RGBA" or img.size != (256, 256):
                errors.append(f"Icon {name} unexpected mode/size {img.mode} {img.size}")
                continue
            bbox = img.getbbox()
            if not bbox:
                errors.append(f"Icon {name} is empty")
                continue
            margin = min(bbox[0], bbox[1], 256 - bbox[2], 256 - bbox[3])
            if margin < 10:
                errors.append(f"Icon {name} margin {margin} < 10")
            data = img.get_flattened_data()
            aa_edges = sum(1 for _, _, _, a in data if 0 < a < 255)
            if aa_edges < 500:
                errors.append(f"Icon {name} has insufficient AA edge pixels ({aa_edges})")
            blown_white = sum(1 for r, g, b, a in data if 0 < a < 255 and r == 255 and g == 255 and b == 255)
            if blown_white > 0:
                errors.append(f"Icon {name} has {blown_white} blown-out white semi-transparent pixels")

    cols = 7
    rows = math.ceil(len(ICONS) / cols)
    sheet_path = os.path.join(out, "icons_sheet.png")
    with Image.open(sheet_path) as sheet:
        if sheet.mode != "RGBA" or sheet.size != (256 * cols, 256 * rows):
            errors.append(f"icons_sheet.png unexpected mode/size {sheet.mode} {sheet.size}")
    if errors:
        raise RuntimeError("Icon audit failed: " + "; ".join(errors))
    print(
        f"Audit OK: {len(accents)} icon accents >= {MIN_LUMINANCE_CONTRAST:.1f}:1 WCAG contrast; "
        f"{len(ICONS)} icons 4x supersampled LANCZOS AA + straight-alpha rim edges (>=10 px margin) verified."
    )


def main(out):
    os.makedirs(out, exist_ok=True)
    tiles = []
    for name, fn in ICONS.items():
        im, d = canvas()
        fn(d)
        if name == "Gear":
            # punch a real hole
            m = Image.new("L", (N, N), 255)
            ImageDraw.Draw(m).ellipse([u(98), u(98), u(158), u(158)], fill=0)
            im.putalpha(Image.composite(im.split()[3], Image.new("L", (N, N), 0), m))
        tiles.append(finish(im, "icon_" + name, out))
    cols = 7
    rows = math.ceil(len(tiles) / cols)
    sheet = Image.new("RGBA", (256 * cols, 256 * rows), (*SHEET_BG_RGB, 255))
    for i, t in enumerate(tiles):
        sheet.alpha_composite(t, ((i % cols) * 256, (i // cols) * 256))
    sheet.save(os.path.join(out, "icons_sheet.png"))
    sheet.convert("RGB").save(os.path.join(out, "icons_sheet.jpg"), quality=90)
    print(f"Generated {len(tiles)} icons in {out}")
    audit_icons(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "ui", "icons"))
