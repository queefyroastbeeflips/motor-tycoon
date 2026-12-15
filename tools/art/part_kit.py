"""Loose car-part meshes for the physical parts system (door, hood, engine, wheel, seat, glass pane).
Usage: python3 tools/art/part_kit.py OUTDIR      Same frame and units as car_kit (studs, y up, front -Z).
Each part is centred on its own origin and untextured (Part.Color tints it). Small on purpose: 100 to 400 triangles."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402  (imports bpy first)
import bpy  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402


def part(name, bm, bevel, rgb, rough=0.5, metal=0.0, smooth=False):
    obj = ck.new_obj(name, bm)
    obj.data.materials.append(ck.material(name, rgb, rough, metal))
    ck.finish(obj, bevel, smooth=smooth)
    return obj


def door():
    bm = bmesh.new()
    ck.box(bm, -0.15, 0.15, -1.1, 1.1, -1.7, 1.7)
    ck.box(bm, -0.2, 0.2, 0.2, 1.0, -1.4, 1.2)  # window frame bump
    ck.box(bm, -0.3, 0.1, 0.0, 0.12, 0.8, 1.3)  # handle
    return part("Door", bm, 0.05, (0.7, 0.7, 0.72), 0.35, 0.3)


def hood():
    bm = bmesh.new()
    ck.box(bm, -2.1, 2.1, -0.15, 0.15, -1.7, 1.7)
    ck.box(bm, -0.7, 0.7, 0.1, 0.3, -1.4, 0.8)  # centre bulge
    return part("Hood", bm, 0.06, (0.7, 0.7, 0.72), 0.35, 0.3)


def engine():
    bm = bmesh.new()
    ck.box(bm, -1.3, 1.3, -0.8, 0.8, -1.0, 1.0)
    for i in range(4):
        ck.box(bm, -1.05 + i * 0.7, -0.65 + i * 0.7, 0.8, 1.3, -0.3, 0.3)
    ck.box(bm, -0.5, 0.5, -0.4, 0.4, 1.0, 1.5)  # gearbox
    ck.box(bm, -1.0, 1.0, -1.1, -0.8, -0.8, 0.8)  # sump
    return part("Engine", bm, 0.05, (0.45, 0.47, 0.5), 0.45, 0.7)


def seat():
    bm = bmesh.new()
    ck.box(bm, -0.8, 0.8, -0.3, 0.2, -0.8, 0.8)
    ck.box(bm, -0.8, 0.8, 0.2, 1.5, 0.5, 0.9)
    ck.box(bm, -0.55, 0.55, 1.5, 1.9, 0.5, 0.9)  # headrest
    return part("Seat", bm, 0.08, (0.35, 0.3, 0.28), 0.85, smooth=True)


def pane():
    bm = bmesh.new()
    ck.box(bm, -2.0, 2.0, -0.7, 0.7, -0.06, 0.06)
    return part("GlassPane", bm, 0.02, (0.55, 0.75, 0.85), 0.05, 0.1)


def obj_of(name, bm, rgb, rough=0.6, metal=0.0, bevel=0.04, smooth=False):
    return part(name, bm, bevel, rgb, rough, metal, smooth)


def ring_x(bm, x, r, n, phase=0.0):
    """Ring of n vertices around the X axis (the wheel axis), in the game frame."""
    return [bm.verts.new(ck.B(x, r * math.cos(phase + i * 6.2832 / n), r * math.sin(phase + i * 6.2832 / n))) for i in range(n)]


def loft(bm, rings, close_ends=True):
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new([a[i], a[j], b[j], b[i]])
    if close_ends:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])


def wheel():
    """Tyre with tread blocks and a rounded sidewall; rim with five spokes, lip, hub and lug nuts. Axis X, radius 1.5, width 1.0."""
    n = 32
    tb = bmesh.new()
    # profile (x, radius): bead, sidewall bulge, shoulder, then the tread (alternating blocks and grooves)
    prof = [(-0.5, 0.82), (-0.5, 1.1), (-0.42, 1.38), (-0.3, 1.5), (0.3, 1.5), (0.42, 1.38), (0.5, 1.1), (0.5, 0.82)]
    rings = []
    for i, (x, r) in enumerate(prof):
        rings.append(ring_x(tb, x, r, n))
    # tread blocks: push every other outer vertex out a little and the grooves in
    for ring in rings[3:5]:
        for k, v in enumerate(ring):
            f = 1.0 if k % 2 == 0 else 0.975
            y, z = v.co.y, v.co.z
            v.co.y, v.co.z = y * f, z * f
    loft(tb, rings, close_ends=False)
    inner = ring_x(tb, -0.5, 0.82, n), ring_x(tb, 0.5, 0.82, n)
    tyre = obj_of("Tyre", tb, (0.03, 0.03, 0.035), 0.9, 0.0, 0.015, True)
    rb = bmesh.new()
    loft(rb, [ring_x(rb, -0.42, 0.9, 16), ring_x(rb, -0.52, 0.86, 16), ring_x(rb, -0.52, 0.78, 16), ring_x(rb, 0.3, 0.78, 16), ring_x(rb, 0.3, 0.9, 16)], close_ends=False)
    for k in range(5):  # spokes
        a = k * 1.2566 + 0.3
        v0 = Vector(ck.B(-0.46, 0.0, 0.0))
        cx, cy = math.cos(a), math.sin(a)
        px, py = -math.sin(a), math.cos(a)
        pts = [(0.17, 0.24), (0.78, 0.2), (0.78, -0.2), (0.17, -0.24)]
        quad = []
        for r, w in pts:
            quad.append(rb.verts.new(ck.B(-0.46, r * cx + w * px, r * cy + w * py)))
        top = []
        for r, w in pts:
            top.append(rb.verts.new(ck.B(-0.34, r * cx + w * px * 0.85, r * cy + w * py * 0.85)))
        for i in range(4):
            j = (i + 1) % 4
            rb.faces.new([quad[i], quad[j], top[j], top[i]])
        rb.faces.new(top)
    loft(rb, [ring_x(rb, -0.44, 0.34, 12), ring_x(rb, -0.34, 0.34, 12), ring_x(rb, -0.3, 0.26, 12)])
    for k in range(5):  # lug nuts
        a = k * 1.2566
        cyl_x(rb, -0.5, 0.28 * math.cos(a), 0.28 * math.sin(a), 0.05, 0.1)
    rim = obj_of("Rim", rb, (0.72, 0.74, 0.78), 0.28, 0.85, 0.01)
    db = bmesh.new()
    loft(db, [ring_x(db, 0.12, 0.78, 20), ring_x(db, 0.2, 0.78, 20)])
    disc = obj_of("Brake", db, (0.3, 0.3, 0.32), 0.6, 0.7, 0.0)
    return tyre, rim, disc


def cyl_x(bm, x, y, z, r, h, n=6):
    lo = [bm.verts.new(ck.B(x, y + r * math.cos(i * 6.2832 / n), z + r * math.sin(i * 6.2832 / n))) for i in range(n)]
    hi = [bm.verts.new(ck.B(x - h, y + r * math.cos(i * 6.2832 / n), z + r * math.sin(i * 6.2832 / n))) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
    bm.faces.new(hi)


def main(out):
    os.makedirs(out, exist_ok=True)
    total = 0
    for name, fn in (("Door", door), ("Hood", hood), ("Engine", engine), ("Seat", seat), ("GlassPane", pane)):
        ck.reset()
        obj = fn()
        total += ck.export({name: obj}, out, "part")
    ck.reset()
    tyre, rim, disc = wheel()
    total += ck.export({"Tyre": tyre, "Rim": rim, "Brake": disc}, out, "part")
    print("part triangles", total)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    main(args[0] if args else "parts_out")
