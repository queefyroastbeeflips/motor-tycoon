"""Yard props for the junkyard and map: tyres, drums, crates, pallets, cones, jerry can, scrap heap, crushed cube.
Usage: python3 tools/art/prop_kit.py OUTDIR    -> OBJs (prop_<Name>_<Part>.obj, studs, y up, origin on the ground centre)
plus props_sheet.png. Low poly (60 to 700 triangles each), untextured so Part.Color can tint the main part."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402  (imports bpy first)
import bpy  # noqa: E402
import bmesh  # noqa: E402
import scene_kit as sk  # noqa: E402
from mathutils import Vector  # noqa: E402

box = ck.box  # box(bm, x0, x1, y0, y1, z0, z1) in the game frame


def obj_of(name, bm, rgb, rough=0.6, metal=0.0, bevel=0.04, smooth=False):
    o = ck.new_obj(name, bm)
    o.data.materials.append(ck.material(name, rgb, rough, metal))
    ck.finish(o, bevel, smooth=smooth)
    return o


def cyl(bm, cx, cz, r, y0, y1, n=14, taper=1.0):
    """Upright cylinder (game frame): ring of n sides, optional top taper."""
    lo = [bm.verts.new(ck.B(cx + r * math.cos(i * 6.2832 / n), y0, cz + r * math.sin(i * 6.2832 / n))) for i in range(n)]
    hi = [bm.verts.new(ck.B(cx + r * taper * math.cos(i * 6.2832 / n), y1, cz + r * taper * math.sin(i * 6.2832 / n))) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
    bm.faces.new(lo[::-1])
    bm.faces.new(hi)


def tyre(bm, cx, cz, y0, r=1.5, w=1.0, n=18):
    """A tyre lying flat: a torus-ish ring (outer wall, inner hole) with a rounded shoulder."""
    prof = [(r - 0.15, 0.0), (r, 0.12), (r, w - 0.12), (r - 0.15, w), (r - 0.75, w - 0.1), (r - 0.75, 0.1)]
    rings = []
    for rad, h in prof:
        rings.append([bm.verts.new(ck.B(cx + rad * math.cos(i * 6.2832 / n), y0 + h, cz + rad * math.sin(i * 6.2832 / n))) for i in range(n)])
    m = len(rings)
    for k in range(m):
        a, b = rings[k], rings[(k + 1) % m]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new([a[i], a[j], b[j], b[i]])


def tire_pile():
    bm = bmesh.new()
    for k, (x, z, y) in enumerate(((-1.5, -1.0, 0), (1.6, -0.6, 0), (0.0, 1.8, 0), (-0.4, -0.1, 1.0), (1.0, 1.3, 1.0))):
        tyre(bm, x, z, y)
    return {"Tyres": obj_of("Tyres", bm, (0.04, 0.04, 0.045), 0.9, bevel=0.02, smooth=True)}


def tire_stack():
    bm = bmesh.new()
    for k in range(5):
        tyre(bm, 0, 0, k * 1.0)
    return {"Tyres": obj_of("TyreStack", bm, (0.04, 0.04, 0.045), 0.9, bevel=0.02, smooth=True)}


def barrel():
    bm = bmesh.new()
    cyl(bm, 0, 0, 1.15, 0, 3.4, 14)
    body = obj_of("Barrel", bm, (0.75, 0.2, 0.1), 0.5, 0.4, 0.05, True)
    bm2 = bmesh.new()
    for y in (0.35, 1.7, 3.0):  # rolling hoops
        cyl(bm2, 0, 0, 1.22, y, y + 0.2, 14)
    cyl(bm2, 0, 0, 0.35, 3.4, 3.55, 10)
    return {"Drum": body, "Rings": obj_of("Rings", bm2, (0.4, 0.4, 0.42), 0.45, 0.6, 0.02)}


def crate():
    bm = bmesh.new()
    box(bm, -2, 2, 0, 3.6, -2, 2)
    wood = obj_of("Crate", bm, (0.55, 0.4, 0.22), 0.85, 0.0, 0.06)
    bm2 = bmesh.new()
    for y0, y1 in ((0.0, 0.35), (3.25, 3.6)):  # frame battens
        box(bm2, -2.06, 2.06, y0, y1, -2.06, 2.06)
    for sx in (-1.8, 1.8):
        for sz in (-1.8, 1.8):
            box(bm2, sx - 0.2, sx + 0.2, 0, 3.6, sz - 0.2, sz + 0.2)
    return {"Planks": wood, "Frame": obj_of("Frame", bm2, (0.4, 0.28, 0.14), 0.9, 0.0, 0.04)}


def pallet():
    bm = bmesh.new()
    for z in (-2.4, 0.0, 2.4):
        box(bm, -2.6, 2.6, 0, 0.5, z - 0.35, z + 0.35)  # runners
    for k in range(6):
        z = -2.55 + k * 1.02
        box(bm, -2.6, 2.6, 0.5, 0.75, z - 0.3, z + 0.3)  # deck boards
    return {"Pallet": obj_of("Pallet", bm, (0.62, 0.48, 0.28), 0.9, 0.0, 0.03)}


def cone():
    bm = bmesh.new()
    box(bm, -0.9, 0.9, 0, 0.18, -0.9, 0.9)
    cyl(bm, 0, 0, 0.62, 0.18, 2.2, 10, 0.18)
    base = obj_of("Cone", bm, (1.0, 0.4, 0.05), 0.6, 0.0, 0.03)
    bm2 = bmesh.new()
    cyl(bm2, 0, 0, 0.44, 1.0, 1.35, 10, 0.78)
    return {"Cone": base, "Band": obj_of("Band", bm2, (0.95, 0.95, 0.95), 0.6, 0.0, 0.01)}


def jerrycan():
    bm = bmesh.new()
    box(bm, -0.7, 0.7, 0, 1.7, -0.45, 0.45)
    box(bm, -0.55, 0.05, 1.7, 2.0, -0.2, 0.2)  # handle block
    box(bm, 0.2, 0.5, 1.7, 1.95, -0.12, 0.12)  # cap
    return {"Can": obj_of("Can", bm, (0.8, 0.12, 0.08), 0.55, 0.1, 0.05)}


def scrap_heap():
    rnd = random.Random(11)
    bm = bmesh.new()
    for k in range(16):
        x, z = rnd.uniform(-3.2, 3.2), rnd.uniform(-3.2, 3.2)
        h = max(0.2, 2.6 - math.hypot(x, z) * 0.7)
        sx, sz = rnd.uniform(0.7, 1.7), rnd.uniform(0.4, 1.4)
        y0 = rnd.uniform(0, h * 0.6)
        verts_before = len(bm.verts)
        box(bm, x - sx, x + sx, y0, y0 + rnd.uniform(0.3, 0.7) + h * 0.5, z - sz, z + sz)
        ang = rnd.uniform(-0.6, 0.6)
        for v in bm.verts[verts_before:]:
            c = Vector((ck.B(x, 0, z)))
            p = v.co - c
            v.co = c + Vector((p.x * math.cos(ang) - p.y * math.sin(ang), p.x * math.sin(ang) + p.y * math.cos(ang), p.z))
    return {"Scrap": obj_of("Scrap", bm, (0.45, 0.32, 0.26), 0.7, 0.5, 0.05)}


def crushed_cube():
    bm = bmesh.new()
    box(bm, -3.2, 3.2, 0, 2.2, -3.6, 3.6)
    cube = obj_of("Cube", bm, (0.5, 0.52, 0.56), 0.55, 0.6, 0.12)
    bm2 = bmesh.new()
    for z in (-2.4, -0.8, 0.8, 2.4):  # compression bands
        box(bm2, -3.28, 3.28, 0.1, 2.12, z - 0.12, z + 0.12)
        box(bm2, -3.28, 3.28, 2.0, 2.28, z - 0.2, z + 0.2)
    return {"Cube": cube, "Bands": obj_of("Bands", bm2, (0.22, 0.22, 0.25), 0.7, 0.4, 0.02)}


PROPS = dict(TyrePile=tire_pile, TyreStack=tire_stack, Barrel=barrel, Crate=crate, Pallet=pallet, Cone=cone, JerryCan=jerrycan, ScrapHeap=scrap_heap, CrushedCube=crushed_cube)


def main(out):
    os.makedirs(out, exist_ok=True)
    lines = []
    for name, fn in PROPS.items():
        ck.reset()
        objs = fn()
        tri = ck.export(objs, out, "prop_" + name)
        lines.append(f"{name}: {tri} triangles")
    print("\n".join(lines))
    # sheet: every prop in a row
    ck.reset()
    x = -34
    for name, fn in PROPS.items():
        for o in fn().values():
            o.location = Vector(ck.B(x, 0, 0))
        x += 8.5
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.72, 0.76, 0.82, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.1
    bpy.context.scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (0.9, 0.3, 0.6)
    bpy.context.scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=400, location=ck.B(0, 0, 0))
    bpy.context.object.data.materials.append(ck.material("floor", (0.55, 0.48, 0.4), 0.9))
    sk.render(os.path.join(out, "props_sheet.png"), 1800, 420, ck.B(0, 9, 62), ck.B(0, 1.6, 0), lens=34, samples=48)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "props_out")
