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


def wheel():
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=1.5, depth=1.0, rotation=(0, math.radians(90), 0))
    tyre = bpy.context.object
    tyre.name = "Tyre"
    tyre.data.materials.append(ck.material("tyre", (0.03, 0.03, 0.035), 0.9))
    ck.finish(tyre, 0.1, smooth=True)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.85, depth=1.05, rotation=(0, math.radians(90), 0))
    hub = bpy.context.object
    hub.name = "Rim"
    hub.data.materials.append(ck.material("rim", (0.6, 0.6, 0.65), 0.3, 0.8))
    ck.finish(hub, 0.04, smooth=True)
    return tyre, hub


def main(out):
    os.makedirs(out, exist_ok=True)
    total = 0
    for name, fn in (("Door", door), ("Hood", hood), ("Engine", engine), ("Seat", seat), ("GlassPane", pane)):
        ck.reset()
        obj = fn()
        total += ck.export({name: obj}, out, "part")
    ck.reset()
    tyre, hub = wheel()
    total += ck.export({"Tyre": tyre, "Rim": hub}, out, "part")
    print("part triangles", total)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "parts_out")
