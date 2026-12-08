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
    """Faces left. (x, y) = ground contact of the rear wheel centre line."""
    red, dark, glass, steel, yel = (214, 62, 30), (140, 38, 24), (150, 215, 240), (150, 160, 175), (255, 200, 40)
    # deck
    d.rounded_rectangle([*p(x - 20, y - 190), *p(x + 520, y - 130)], radius=8 * K, fill=steel, outline=INK, width=5 * K)
    # cab
    d.polygon([p(x + 10, y - 130), p(x + 10, y - 330), p(x + 90, y - 400), p(x + 250, y - 400), p(x + 300, y - 330), p(x + 300, y - 130)], fill=red, outline=INK, width=6 * K)
    d.polygon([p(x + 50, y - 330), p(x + 100, y - 375), p(x + 235, y - 375), p(x + 262, y - 330)], fill=glass, outline=INK, width=5 * K)
    # hood
    d.polygon([p(x - 190, y - 130), p(x - 190, y - 240), p(x - 120, y - 270), p(x + 10, y - 270), p(x + 10, y - 130)], fill=red, outline=INK, width=6 * K)
    d.rectangle([*p(x - 196, y - 190), *p(x - 170, y - 150)], fill=(60, 60, 70), outline=INK, width=4 * K)
    d.ellipse([*p(x - 188, y - 235), *p(x - 150, y - 205)], fill=(255, 245, 190), outline=INK, width=3 * K)
    # boom
    d.line([p(x + 440, y - 190), p(x + 300, y - 470)], fill=INK, width=30 * K)
    d.line([p(x + 440, y - 190), p(x + 300, y - 470)], fill=yel, width=20 * K)
    d.line([p(x + 300, y - 470), p(x + 150, y - 405)], fill=INK, width=26 * K)
    d.line([p(x + 300, y - 470), p(x + 150, y - 405)], fill=yel, width=16 * K)
    d.line([p(x + 160, y - 405), p(x + 150, y - 330)], fill=INK, width=6 * K)
    # beacon
    d.rectangle([*p(x + 120, y - 418), *p(x + 190, y - 400)], fill=(255, 170, 30), outline=INK, width=4 * K)
    # wheels
    wheel(d, x - 100, y - 60, 66)
    wheel(d, x + 360, y - 60, 66)
    wheel(d, x + 460, y - 60, 66)
    d.rounded_rectangle([*p(x - 200, y - 134), *p(x + 530, y - 112)], radius=6 * K, fill=(40, 40, 52), outline=INK, width=4 * K)


def crushed_car(d, x, y):
    blue, dark = (66, 120, 200), (40, 80, 150)
    d.polygon([p(x, y - 40), p(x + 20, y - 110), p(x + 110, y - 140), p(x + 200, y - 120), p(x + 330, y - 100), p(x + 360, y - 40)], fill=blue, outline=INK, width=6 * K)
    d.polygon([p(x + 90, y - 140), p(x + 130, y - 190), p(x + 220, y - 175), p(x + 250, y - 115)], fill=dark, outline=INK, width=5 * K)
    d.polygon([p(x + 120, y - 138), p(x + 148, y - 175), p(x + 205, y - 165), p(x + 225, y - 122)], fill=(120, 170, 200), outline=INK, width=4 * K)
    wheel(d, x + 70, y - 28, 34)
    wheel(d, x + 290, y - 28, 34)


def fonts(size):
    for pat in ("/usr/share/fonts/**/*Bold*Italic*.ttf", "/usr/share/fonts/**/*Bold*.ttf"):
        for f in sorted(glob.glob(pat, recursive=True)):
            try:
                return ImageFont.truetype(f, size)
            except Exception:
                pass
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
    d.rectangle([0, int(900 * K), w, h], fill=(36, 20, 40))
    crushed_car(d, 1330, 905)
    tow_truck(d, 700, 905)
    d.line([p(1050, 700), p(1330, 840)], fill=INK, width=6 * K)
    # grain and vignette
    g = Image.effect_noise((w, h), 18).convert("L").point(lambda v: v // 6)
    im = Image.composite(Image.new("RGBA", im.size, (0, 0, 0, 255)), im, g)
    vig = Image.new("L", im.size, 0)
    ImageDraw.Draw(vig).ellipse([-w * 0.2, -h * 0.3, w * 1.2, h * 1.3], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(160 * K))
    im = Image.composite(im, Image.blend(im, Image.new("RGBA", im.size, (20, 8, 24, 255)), 0.55), vig)
    im = im.resize((W, H), Image.LANCZOS).convert("RGB")
    # title
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    f = fonts(190)
    for i, line in enumerate(("MOTOR", "TYCOON")):
        xy = (90, 50 + i * 172)
        ld.text((xy[0] + 10, xy[1] + 10), line, font=f, fill=(30, 12, 28, 255))
        ld.text(xy, line, font=f, fill=(255, 226, 150, 255))
    sh = layer.filter(ImageFilter.GaussianBlur(14))
    im.paste(sh, (0, 0), sh)
    im.paste(layer, (0, 0), layer)
    im.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "illustration.png")
