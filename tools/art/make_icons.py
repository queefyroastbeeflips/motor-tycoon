"""UI icon set for Motor Tycoon. Flat vector style drawn with PIL at 4x then downsampled.
Usage: python3 tools/art/make_icons.py OUTDIR   -> 256x256 transparent PNGs + contact sheet.
Palette matches the game: warm orange accent, dark slate base."""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter

S = 4
N = 256 * S
ORANGE, DARK, STEEL, LIGHT, BLUE, COPPER, GOLD, GLASS = (
    (255, 140, 40), (38, 42, 52), (150, 160, 175), (235, 238, 242), (70, 150, 220), (200, 110, 50), (250, 200, 50), (150, 210, 240))


def canvas():
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def shade(im):
    """Soft top light and bottom shadow inside the icon plus a thin top-left highlight, so flat fills read as volume."""
    a = im.split()[3]
    g = Image.new("RGBA", im.size, (0, 0, 0, 0))
    px = g.load()
    for y in range(N):
        t = y / (N - 1)
        c = (255, 255, 255, int(85 * max(0.0, 1 - t * 2.2))) if t < 0.45 else (10, 10, 30, int(95 * max(0.0, (t - 0.45) / 0.55) ** 1.4))
        for x in range(0, N, 1):
            px[x, y] = c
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


def finish(im, name, out):
    im = shade(im)
    sh = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    a0 = im.split()[3]
    a = a0.filter(ImageFilter.GaussianBlur(10 * S))
    sh.paste((0, 0, 0, 110), (0, 8 * S), a)
    rim = a0.filter(ImageFilter.MaxFilter(2 * 3 * S + 1)).point(lambda v: 255 if v > 40 else 0)
    sh.paste((236, 240, 247, 255), (0, 0), rim)  # light rim so dark outlines read on dark UI
    sh.alpha_composite(im)
    sh = sh.resize((256, 256), Image.LANCZOS)
    sh.save(os.path.join(out, name + ".png"))
    return sh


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
    sheet = Image.new("RGBA", (256 * cols, 256 * rows), (44, 48, 60, 255))
    for i, t in enumerate(tiles):
        sheet.alpha_composite(t, ((i % cols) * 256, (i // cols) * 256))
    sheet.save(os.path.join(out, "icons_sheet.png"))
    sheet.convert("RGB").save(os.path.join(out, "icons_sheet.jpg"), quality=90)
    print(f"Generated {len(tiles)} icons in {out}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "ui", "icons"))
