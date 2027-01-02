"""Promo renders for Motor Tycoon: thumbnails and the icon (planner, own work, original art).
Usage: python3 tools/art/make_promo.py OUTDIR [main|night|icon ...]
Writes <name>_raw.png (3D render) and <name>.png (with the title)."""
import math
import os
import random
import shutil
import subprocess
import sys

try:
    import bpy
    from mathutils import Vector

    sys.path.insert(0, os.path.dirname(__file__))
    import car_kit as ck  # noqa: E402
    import scene_kit as sk  # noqa: E402
except ModuleNotFoundError:
    bpy = None
    Vector = None
    ck = None
    sk = None


RES, SAMPLES = (1920, 1080), 96


def beam(a, b, r, material):
    a, b = ck.B(*a), ck.B(*b)
    d = b - a
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=r, depth=d.length, location=(a + b) / 2)
    o = bpy.context.object
    o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    o.data.materials.append(material)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return o


TOW = dict(
    top=[(-6.0, 1.2, 2.4), (-5.3, 2.0, 2.7), (-3.4, 2.2, 2.8), (-2.0, 4.1, 2.5), (0.0, 4.1, 2.5), (0.5, 1.5, 3.2), (5.9, 1.5, 3.2)],
    screen=(-3.4, -2.0), rear=(0.0, 0.5), windows=[(-1.8, -0.1)], color=(0.8, 0.16, 0.04),
)


def tow_truck(loc, yaw, hook=None):
    objs = ck.build_car("Hatchback", TOW, clear=False)  # same builder, tow-truck profile
    for o in objs.values():
        o.name = "Tow_" + o.name
    dark, yellow = sk.mat("tt_dark", (0.07, 0.07, 0.08), 0.7), sk.mat("tt_yellow", (0.95, 0.72, 0.1), 0.45, 0.2)
    extra = []
    # flatbed rails, headboard, A-frame and boom
    for s in (-1, 1):
        extra.append(beam((s * 3.6, 1.6, 0.9), (s * 3.6, 1.6, 5.8), 0.18, dark))
        extra.append(beam((s * 2.2, 1.6, 1.4), (s * 0.5, 4.7, 0.9), 0.22, yellow))
    extra.append(beam((-2.8, 3.3, 0.55), (2.8, 3.3, 0.55), 0.25, dark))  # headboard
    extra.append(beam((0, 4.7, 0.9), (0, 3.6, 7.6), 0.28, yellow))  # boom out over the tail
    extra.append(beam((0, 3.6, 7.6), (0, 1.9, 8.0) if hook is None else hook, 0.07, dark))  # cable
    extra.append(beam((-0.4, 4.45, -0.7), (0.4, 4.45, -0.7), 0.0, dark)) if False else None
    for s in (-1, 1):  # roof light bar
        pass
    bpy.ops.mesh.primitive_cube_add(location=ck.B(0, 4.5, -1.0), scale=(1.3, 0.3, 0.25))
    bar = bpy.context.object
    bar.data.materials.append(sk.mat("bar", (1.0, 0.7, 0.1), 0.3, 0, 2.5))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    parts = list(objs.values()) + [e for e in extra if e] + [bar]
    sk.move(parts, (loc[0], loc[1], loc[2] + 2.5), yaw)
    return parts + sk.wheels((loc[0], loc[1], loc[2] + 2.5), yaw, zs=(-4.0, 2.2, 5.0))


def junk(rng, x0, x1, y0, y1, count):
    palette = [(0.4, 0.15, 0.1), (0.2, 0.3, 0.45), (0.5, 0.45, 0.2), (0.3, 0.3, 0.32), (0.45, 0.2, 0.1)]
    for _ in range(count):
        name = rng.choice(["Sedan", "Hatchback", "Wagon", "Van", "Coupe"])
        x, y = rng.uniform(x0, x1), rng.uniform(y0, y1)
        sk.car(name, (x, y, 0), rng.uniform(0, 360), rng.choice(palette), crushed=True)
        if rng.random() < 0.45:
            sk.car(rng.choice(["Sedan", "Wagon"]), (x, y, 1.9), rng.uniform(0, 360), rng.choice(palette), crushed=True)


def props(rng):
    barrel = sk.mat("barrel", (0.55, 0.15, 0.1), 0.5, 0.4)
    for _ in range(14):
        bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=1.1, depth=2.4, location=(rng.uniform(-60, 60), rng.uniform(25, 70), 1.2))
        bpy.context.object.data.materials.append(barrel)
        bpy.ops.object.shade_smooth()
    tyre = sk.mat("tyre2", (0.03, 0.03, 0.035), 0.9)
    for i in range(10):
        x, y = rng.uniform(-70, 70), rng.uniform(30, 80)
        for k in range(rng.randint(2, 4)):
            bpy.ops.mesh.primitive_torus_add(major_radius=1.5, minor_radius=0.6, location=(x, y, 0.6 + k * 1.1))
            bpy.context.object.data.materials.append(tyre)


def scene_main(out, night=False):
    ck.reset()
    rng = random.Random(7)
    if night:
        sk.sky(top=(0.01, 0.015, 0.06), mid=(0.03, 0.04, 0.12), horizon=(0.1, 0.12, 0.3), strength=0.8)
    else:
        sk.sky(strength=0.9)
    sk.ground((0.33, 0.2, 0.13) if not night else (0.12, 0.09, 0.09))
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.6 if not night else 0.5
    sun.color = (1.0, 0.62, 0.35) if not night else (0.5, 0.6, 1.0)
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(84), 0, math.radians(35))
    bpy.context.scene.collection.objects.link(so)
    junk(rng, -55, 70, 22, 70, 22)
    props(rng)
    # the hero: tow truck facing left, crushed car hooked behind it on the right
    tow_truck((4, 0, 0), 90, hook=(0, 1.2, 8.2))
    tow = sk.car("Sedan", (0, 0, 0), 0, (0.2, 0.4, 0.75), crushed=True)
    sk.move(tow, (18.0, 1.0, 0.2), 82, (1.0, 0.8, 0.62))
    if night:  # a rare find glowing in the dark
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1.0, location=(-3, 12, 3.2))
        glow = bpy.context.object
        glow.data.materials.append(sk.mat("glow", (0.3, 0.9, 1.0), 0.2, 0, 14.0))
        pl = bpy.data.lights.new("g", "POINT")
        pl.energy = 9000
        pl.color = (0.4, 0.9, 1.0)
        po = bpy.data.objects.new("g", pl)
        po.location = (-3, 12, 6)
        bpy.context.scene.collection.objects.link(po)
        sk.car("Coupe", (-3, 12, 0), 20, (0.95, 0.75, 0.05))
    sk.render(out, RES[0], RES[1], (-4, -31, 2.0), (10, 0, 4.6), lens=32, samples=SAMPLES, exposure=0.0 if not night else 1.1)


def scene_icon(out):
    ck.reset()
    sk.sky(strength=0.9)
    sk.ground((0.33, 0.2, 0.13), 200)
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 5.5
    sun.color = (1.0, 0.7, 0.45)
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(70), 0, math.radians(35))
    bpy.context.scene.collection.objects.link(so)
    tow_truck((0, 0, 0), 112, hook=(0, 1.5, 8.2))
    sk.render(out, 1024, 1024, (-24, -17, 5.0), (1, 0, 3.6), lens=44, samples=96)


def fonts(size):
    import glob
    from PIL import ImageFont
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


def title(src, dst, text=("MOTOR", "TYCOON"), size=210, xy=(90, 70)):
    from PIL import Image, ImageDraw, ImageFilter
    with Image.open(src) as opened:
        im = opened.convert("RGB")
    layer = Image.new("RGBA", im.size, (255, 236, 170, 0))
    shadow_layer = Image.new("RGBA", im.size, (20, 12, 16, 0))
    d = ImageDraw.Draw(layer)
    sd = ImageDraw.Draw(shadow_layer)
    f = fonts(size)
    y = xy[1]
    for line in text:
        sd.text((xy[0] + 10, y + 10), line, font=f, fill=(20, 12, 16, 255))
        d.text((xy[0], y), line, font=f, fill=(255, 236, 170, 255))
        y += int(size * 0.95)
    w, h = im.size
    glow = Image.new("RGBA", im.size, (255, 190, 90, 0))
    gd = ImageDraw.Draw(glow)
    cx, cy = int(w * 0.86), int(h * 0.47)
    for r in range(int(h * 0.55), 0, -6):
        a = int(70 * (1 - r / (h * 0.55)) ** 2)
        gd.ellipse([cx - r * 1.6, cy - r, cx + r * 1.6, cy + r], fill=(255, 190, 90, a))
    im = Image.alpha_composite(im.convert("RGBA"), glow).convert("RGB")
    vig = Image.new("L", im.size, 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-w * 0.25, -h * 0.35, w * 1.25, h * 1.35], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(120))
    dark = Image.new("RGB", im.size, (20, 8, 16))
    im = Image.composite(im, Image.blend(im, dark, 0.55), vig)
    shadow = shadow_layer.filter(ImageFilter.GaussianBlur(14))
    im.paste(shadow, (0, 0), shadow)
    im.paste(layer, (0, 0), layer)
    im.save(dst)


def _composite_item(out, n):
    raw = os.path.join(out, f"{n}_raw.png")
    if n == "icon":
        from PIL import Image
        with Image.open(raw) as opened:
            opened.convert("RGB").resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(out, "icon_512.png"))
        return
    from PIL import Image
    with Image.open(raw) as opened:
        scale = opened.size[0] / 1920.0
    if n == "main":
        title(raw, os.path.join(out, f"thumb_{n}.png"), size=max(24, int(190 * scale)), xy=(int(90 * scale), int(70 * scale)))
    else:
        title(raw, os.path.join(out, f"thumb_{n}.png"), text=("MOTOR TYCOON",), size=max(20, int(108 * scale)), xy=(int(60 * scale), int(44 * scale)))


def main():
    global RES, SAMPLES
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    if args and args[0] == "--composite":
        out = args[1]
        for n in args[2:]:
            _composite_item(out, n)
        return
    if bpy is None:
        raise RuntimeError("make_promo.py render mode requires Blender or bpy; pass --composite OUT [name ...] for Pillow-only compositing")
    if os.environ.get("DRAFT"):
        RES, SAMPLES = (960, 540), 32
    out = args[0] if len(args) > 0 else "."
    names = args[1:] or ["main", "night", "icon"]
    os.makedirs(out, exist_ok=True)
    need_python_composite = []
    for n in names:
        raw = os.path.join(out, f"{n}_raw.png")
        if n == "icon":
            scene_icon(raw)
        else:
            scene_main(raw, night=(n == "night"))
        try:
            _composite_item(out, n)
        except ModuleNotFoundError:
            need_python_composite.append(n)
    if need_python_composite:
        py_exe = shutil.which("python") or shutil.which("python3") or sys.executable
        subprocess.run([py_exe, os.path.abspath(__file__), "--composite", out, *need_python_composite], check=True)


if __name__ == "__main__":
    main()
