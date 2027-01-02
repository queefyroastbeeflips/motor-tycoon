"""Flat illustrated key art (vector look, PIL only): sunset junkyard, tow truck, crushed car, title.
Usage: python3 tools/art/make_illustration.py OUT.png   (1920x1080, drawn at 2x then reduced)"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import glob

W, H, K = 1920, 1080, 2
w, h = W * K, H * K
INK = (34, 22, 38)


def p(x, y):
    return (x * K, y * K)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def sky(im):
    d = ImageDraw.Draw(im)
    stops = [(0, (46, 36, 98)), (0.45, (190, 76, 110)), (0.72, (255, 150, 80)), (1, (255, 214, 130))]
    for y in range(h):
        t = y / (h * 0.72)
        t = min(t, 1)
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                u = (t - stops[i][0]) / (stops[i + 1][0] - stops[i][0])
                d.line([(0, y), (w, y)], fill=lerp(stops[i][1], stops[i + 1][1], u))
                break
    # sun
    sun = Image.new("RGBA", im.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sun)
    cx, cy = int(w * 0.72), int(h * 0.58)
    for r in range(520 * K, 0, -8):
        sd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 220, 140, int(70 * (1 - r / (520 * K)) ** 2)))
    sd.ellipse([cx - 150 * K, cy - 150 * K, cx + 150 * K, cy + 150 * K], fill=(255, 240, 190, 255))
    im.alpha_composite(sun)


def ridge(im, base, amp, color, seed, step=60):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(im)
    pts = [(0, h)]
    x = 0
    y = base
    while x <= W + step:
        y = base + rnd.uniform(-amp, amp)
        pts.append(p(x, y))
        x += step
    pts.append((w, h))
    d.polygon(pts, fill=color)


def junk_stack(d, x, y, n, rnd, color):
    for i in range(n):
        cw, ch = rnd.randint(150, 210), rnd.randint(46, 62)
        cx = x + rnd.randint(-18, 18)
        cy = y - i * (ch + 4)
        d.rounded_rectangle([*p(cx, cy - ch), *p(cx + cw, cy)], radius=10 * K, fill=color)
        d.polygon([p(cx + 30, cy - ch), p(cx + 55, cy - ch - 26), p(cx + cw - 55, cy - ch - 26), p(cx + cw - 30, cy - ch)], fill=color)


def wheel(d, cx, cy, r):
    d.ellipse([*p(cx - r, cy - r), *p(cx + r, cy + r)], fill=(20, 16, 24), outline=INK, width=4 * K)
    d.ellipse([*p(cx - r * 0.55, cy - r * 0.55), *p(cx + r * 0.55, cy + r * 0.55)], fill=(190, 196, 208))
    d.ellipse([*p(cx - r * 0.2, cy - r * 0.2), *p(cx + r * 0.2, cy + r * 0.2)], fill=(255, 140, 40))


def tow_truck(d, x, y):
    """Faces left. (x, y) = ground line. Cab, short hood, long flat deck, A-frame boom, stripe, lights."""
    red, dark, glass, steel, yel = (214, 62, 30), (150, 40, 24), (150, 215, 240), (150, 160, 175), (255, 200, 40)
    chrome = (214, 220, 230)
    # deck and rails
    d.rounded_rectangle([*p(x + 250, y - 175), *p(x + 760, y - 128)], radius=8 * K, fill=steel, outline=INK, width=5 * K)
    d.rectangle([*p(x + 250, y - 200), *p(x + 275, y - 175)], fill=dark, outline=INK, width=4 * K)
    d.rectangle([*p(x + 735, y - 190), *p(x + 760, y - 175)], fill=dark, outline=INK, width=4 * K)
    # headboard behind the cab
    d.rectangle([*p(x + 250, y - 290), *p(x + 275, y - 175)], fill=dark, outline=INK, width=5 * K)
    # cab
    d.polygon([p(x - 30, y - 128), p(x - 30, y - 250), p(x + 20, y - 345), p(x + 140, y - 350), p(x + 205, y - 250), p(x + 250, y - 245), p(x + 250, y - 128)], fill=red, outline=INK, width=6 * K)
    d.polygon([p(x + 5, y - 255), p(x + 38, y - 318), p(x + 130, y - 322), p(x + 180, y - 255)], fill=glass, outline=INK, width=5 * K)
    d.line([p(x + 90, y - 255), p(x + 95, y - 322)], fill=INK, width=4 * K)
    d.line([p(x + 80, y - 245), p(x + 80, y - 135)], fill=dark, width=4 * K)  # door line
    d.rounded_rectangle([*p(x + 55, y - 215), *p(x + 78, y - 205)], radius=3 * K, fill=chrome, outline=INK, width=2 * K)
    # hood and bumper
    d.polygon([p(x - 215, y - 128), p(x - 215, y - 215), p(x - 160, y - 245), p(x - 30, y - 250), p(x - 30, y - 128)], fill=red, outline=INK, width=6 * K)
    d.rounded_rectangle([*p(x - 232, y - 160), *p(x - 205, y - 118)], radius=6 * K, fill=chrome, outline=INK, width=4 * K)
    d.ellipse([*p(x - 215, y - 212), *p(x - 178, y - 184)], fill=(255, 246, 195), outline=INK, width=3 * K)
    # orange stripe along the body
    d.polygon([p(x - 215, y - 150), p(x + 250, y - 150), p(x + 250, y - 138), p(x - 215, y - 138)], fill=(255, 140, 40))
    # exhaust stack
    d.rectangle([*p(x + 215, y - 400), *p(x + 235, y - 245)], fill=(70, 74, 86), outline=INK, width=4 * K)
    # boom: A-frame with a hook cable
    d.line([p(x + 470, y - 178), p(x + 560, y - 440)], fill=INK, width=30 * K)
    d.line([p(x + 470, y - 178), p(x + 560, y - 440)], fill=yel, width=18 * K)
    d.line([p(x + 640, y - 178), p(x + 560, y - 440)], fill=INK, width=30 * K)
    d.line([p(x + 640, y - 178), p(x + 560, y - 440)], fill=yel, width=18 * K)
    d.line([p(x + 560, y - 440), p(x + 905, y - 330)], fill=INK, width=26 * K)
    d.line([p(x + 560, y - 440), p(x + 905, y - 330)], fill=yel, width=15 * K)
    d.line([p(x + 905, y - 330), p(x + 905, y - 215)], fill=INK, width=5 * K)
    d.ellipse([*p(x + 893, y - 215), *p(x + 917, y - 190)], fill=(60, 60, 70), outline=INK, width=4 * K)
    # beacon on the cab roof
    d.rectangle([*p(x + 40, y - 368), *p(x + 110, y - 350)], fill=(255, 170, 30), outline=INK, width=4 * K)
    # chassis, wheels, mud flaps
    d.rounded_rectangle([*p(x - 232, y - 130), *p(x + 765, y - 108)], radius=6 * K, fill=(40, 40, 52), outline=INK, width=4 * K)
    wheel(d, x - 120, y - 62, 64)
    wheel(d, x + 520, y - 62, 64)
    wheel(d, x + 620, y - 62, 64)
    d.rectangle([*p(x + 700, y - 110), *p(x + 715, y - 60)], fill=(30, 30, 38))


def tire_stack(d, x, y, n):
    for i in range(n):
        cy = y - i * 34
        d.ellipse([*p(x - 62, cy - 56), *p(x + 62, cy)], fill=(30, 22, 38), outline=(70, 44, 74), width=3 * K)
        d.ellipse([*p(x - 26, cy - 40), *p(x + 26, cy - 14)], fill=(52, 28, 52))


def fence(d, x0, x1, y):
    for x in range(x0, x1, 46):
        d.line([p(x, y), p(x, y - 90)], fill=(48, 26, 56), width=3 * K)
    d.line([p(x0, y - 90), p(x1, y - 90)], fill=(48, 26, 56), width=5 * K)
    d.line([p(x0, y - 45), p(x1, y - 45)], fill=(48, 26, 56), width=2 * K)


def birds(d):
    for bx, by, sc in ((1100, 220, 1.0), (1180, 190, 0.8), (1260, 245, 0.7), (460, 360, 0.6)):
        d.arc([*p(bx - 18 * sc, by - 10 * sc), *p(bx, by + 10 * sc)], 200, 340, fill=(40, 20, 44), width=4 * K)
        d.arc([*p(bx, by - 10 * sc), *p(bx + 18 * sc, by + 10 * sc)], 200, 340, fill=(40, 20, 44), width=4 * K)


def crushed_car(d, x, y):
    blue, dark = (66, 120, 200), (40, 80, 150)
    d.polygon([p(x, y - 40), p(x + 20, y - 110), p(x + 110, y - 140), p(x + 200, y - 120), p(x + 330, y - 100), p(x + 360, y - 40)], fill=blue, outline=INK, width=6 * K)
    d.polygon([p(x + 90, y - 140), p(x + 130, y - 190), p(x + 220, y - 175), p(x + 250, y - 115)], fill=dark, outline=INK, width=5 * K)
    d.polygon([p(x + 120, y - 138), p(x + 148, y - 175), p(x + 205, y - 165), p(x + 225, y - 122)], fill=(120, 170, 200), outline=INK, width=4 * K)
    wheel(d, x + 70, y - 28, 34)
    wheel(d, x + 290, y - 28, 34)


def fonts(size):
    win_fonts = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")
    candidates = [
        os.path.join(win_fonts, "impact.ttf"),
        os.path.join(win_fonts, "arialbd.ttf"),
        os.path.join(win_fonts, "segoeuib.ttf"),
        os.path.join(win_fonts, "verdanab.ttf"),
    ]
    for pat in ("/usr/share/fonts/**/*Bold*Italic*.ttf", "/usr/share/fonts/**/*Bold*.ttf"):
        candidates.extend(sorted(glob.glob(pat, recursive=True)))
    for f in candidates:
        if os.path.exists(f):
            try:
                return ImageFont.truetype(f, size)
            except Exception:
                pass
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def main(out):
    rnd = random.Random(4)
    im = Image.new("RGBA", (w, h))
    sky(im)
    ridge(im, 640, 22, (120, 54, 96), 1)
    d = ImageDraw.Draw(im)
    ridge(im, 700, 16, (84, 40, 82), 2, 90)
    for i, x in enumerate((60, 330, 1480, 1700)):
        junk_stack(d, x, 760, 3 + i % 3, rnd, (58, 30, 62))
    # crane silhouette
    d.line([p(1180, 760), p(1180, 380)], fill=(48, 26, 56), width=14 * K)
    d.line([p(1180, 390), p(1420, 470)], fill=(48, 26, 56), width=12 * K)
    d.line([p(1420, 470), p(1420, 560)], fill=(48, 26, 56), width=4 * K)
    ridge(im, 790, 10, (52, 28, 52), 3, 120)
    d.rectangle([0, int(790 * K), w, h], fill=(52, 28, 52))
    d.rectangle([0, int(925 * K), w, h], fill=(36, 20, 40))
    tire_stack(d, 215, 905, 3)
    tire_stack(d, 1860, 905, 4)
    fence(d, 0, 1920, 800)
    birds(d)
    # a rare find glowing in the yard
    glow = Image.new("RGBA", im.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gx, gy = 1320 * K, 880 * K
    for r in range(150 * K, 0, -6):
        gd.ellipse([gx - r, gy - r, gx + r, gy + r], fill=(90, 230, 255, int(110 * (1 - r / (150 * K)) ** 2)))
    im.alpha_composite(glow)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([*p(1295, 855), *p(1345, 900)], radius=8 * K, fill=(150, 240, 255), outline=INK, width=4 * K)
    d.line([p(1308, 870), p(1332, 870)], fill=(255, 255, 255), width=4 * K)
    crushed_car(d, 1390, 925)
    tow_truck(d, 560, 925)
    d.line([p(1465, 600), p(1530, 840)], fill=INK, width=5 * K)
    # dust
    rnd2 = random.Random(9)
    for _ in range(40):
        dx, dy, dr = rnd2.randint(250, 1750), rnd2.randint(880, 940), rnd2.randint(4, 12)
        d.ellipse([*p(dx - dr, dy - dr), *p(dx + dr, dy + dr)], fill=(120, 76, 96))
    # grain and vignette
    g = Image.effect_noise((w, h), 18).convert("L").point(lambda v: v // 6)
    im = Image.composite(Image.new("RGBA", im.size, (0, 0, 0, 255)), im, g)
    vig = Image.new("L", im.size, 0)
    ImageDraw.Draw(vig).ellipse([-w * 0.2, -h * 0.3, w * 1.2, h * 1.3], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(160 * K))
    im = Image.composite(im, Image.blend(im, Image.new("RGBA", im.size, (20, 8, 24, 255)), 0.55), vig)
    im = im.resize((W, H), Image.Resampling.LANCZOS).convert("RGB")
    # title
    layer = Image.new("RGBA", (W, H), (255, 226, 150, 0))
    shadow_layer = Image.new("RGBA", (W, H), (30, 12, 28, 0))
    ld = ImageDraw.Draw(layer)
    sd = ImageDraw.Draw(shadow_layer)
    f = fonts(190)
    for i, line in enumerate(("MOTOR", "TYCOON")):
        xy = (90, 50 + i * 172)
        sd.text((xy[0] + 10, xy[1] + 10), line, font=f, fill=(30, 12, 28, 255))
        ld.text(xy, line, font=f, fill=(255, 226, 150, 255))
    sh = shadow_layer.filter(ImageFilter.GaussianBlur(14))
    im.paste(sh, (0, 0), sh)
    im.paste(layer, (0, 0), layer)
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    im.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "illustration.png")
