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


def obj_of(name, bm, rgb, rough=0.6, metal=0.0, bevel=0.04, smooth=False, recalc_normals=True):
    o = ck.new_obj(name, bm)
    mat = ck.material(name, rgb, rough, metal)
    o.data.materials.append(mat)
    ck.finish(o, bevel, smooth=smooth, recalc_normals=recalc_normals)
    ck.ensure_uv_and_materials(o, mat)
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


def tyre(bm, cx, cz, y0, r=1.5, w=1.0, n=14):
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
    return {"Tyres": obj_of("Tyres", bm, (0.04, 0.04, 0.045), 0.9, bevel=0.0, smooth=True)}


def tire_stack():
    bm = bmesh.new()
    for k in range(5):
        tyre(bm, 0, 0, k * 1.0)
    return {"Tyres": obj_of("TyreStack", bm, (0.04, 0.04, 0.045), 0.9, bevel=0.0, smooth=True)}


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
    box(bm, -1.96, 1.96, 0.04, 3.56, -1.96, 1.96)
    wood = obj_of("Crate", bm, (0.55, 0.4, 0.22), 0.85, 0.0, 0.06)
    bm2 = bmesh.new()
    for y0, y1 in ((0.0, 0.35), (3.25, 3.6)):  # top/bottom frame caps proud of planks (no coplanar Z-fighting)
        box(bm2, -2.06, 2.06, y0, y1, -2.06, 2.06)
    for sx in (-1.88, 1.88):
        for sz in (-1.88, 1.88):
            box(bm2, sx - 0.18, sx + 0.18, 0.35, 3.25, sz - 0.18, sz + 0.18)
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


def wheel_x(bm, cx, cy, cz, r, w, n=12):
    """Cylinder lying along X (a plain wheel) centred at (cx, cy, cz) in the game frame."""
    a = [bm.verts.new(ck.B(cx - w / 2, cy + r * math.cos(i * 6.2832 / n), cz + r * math.sin(i * 6.2832 / n))) for i in range(n)]
    b = [bm.verts.new(ck.B(cx + w / 2, cy + r * math.cos(i * 6.2832 / n), cz + r * math.sin(i * 6.2832 / n))) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([a[i], a[j], b[j], b[i]])
    bm.faces.new(a[::-1])
    bm.faces.new(b)


def forklift():
    """Counterbalance forklift, front is -Z. Origin on the ground under the middle. About 6 wide, 10 long, 8 tall."""
    bm = bmesh.new()
    box(bm, -2.4, 2.4, 1.2, 3.2, -2.5, 4.6)  # chassis
    box(bm, -2.4, 2.4, 1.2, 4.6, 2.6, 5.0)  # counterweight
    box(bm, -2.4, 2.4, 3.2, 3.6, -1.5, 2.6)  # footplate / floor
    body = obj_of("Body", bm, (0.98, 0.72, 0.08), 0.55, 0.15, 0.08)
    bm2 = bmesh.new()
    for x in (-2.2, 2.2):  # overhead guard: four posts and a roof grille
        box(bm2, x - 0.15, x + 0.15, 3.6, 8.0, -1.3, -1.0)
        box(bm2, x - 0.15, x + 0.15, 3.6, 7.2, 1.9, 2.2)
    box(bm2, -2.4, 2.4, 7.8, 8.1, -1.4, 2.3)
    for z in (-0.8, 0.0, 0.8, 1.6):
        box(bm2, -2.3, 2.3, 8.1, 8.2, z - 0.06, z + 0.06)
    box(bm2, -0.7, 0.7, 3.6, 4.2, 0.6, 1.8)  # seat base
    box(bm2, -0.7, 0.7, 4.2, 5.6, 1.6, 1.9)  # seat back
    box(bm2, -0.12, 0.12, 3.6, 5.2, -0.5, -0.3)  # steering column
    for sx in (-1.4, 1.4):  # mast rails and carriage
        box(bm2, sx - 0.2, sx + 0.2, 1.4, 8.6, -3.3, -2.7)
    box(bm2, -1.6, 1.6, 8.2, 8.6, -3.3, -2.7)
    box(bm2, -2.0, 2.0, 2.0, 3.6, -3.7, -3.3)  # carriage plate
    mast = obj_of("Mast", bm2, (0.12, 0.12, 0.14), 0.5, 0.5, 0.03)
    bm3 = bmesh.new()
    for sx in (-1.4, 1.4):  # forks
        box(bm3, sx - 0.3, sx + 0.3, 1.5, 1.9, -7.4, -3.7)
        box(bm3, sx - 0.3, sx + 0.3, 1.5, 3.6, -3.9, -3.7)
    forks = obj_of("Forks", bm3, (0.6, 0.62, 0.66), 0.4, 0.8, 0.03)
    bm4 = bmesh.new()
    for sx in (-2.7, 2.7):
        wheel_x(bm4, sx, 1.2, -1.0, 1.2, 0.9)
    for sx in (-2.3, 2.3):
        wheel_x(bm4, sx, 0.9, 3.6, 0.9, 0.8)
    wheels = obj_of("Wheels", bm4, (0.04, 0.04, 0.045), 0.9, 0.0, 0.03, True)
    return {"Body": body, "Mast": mast, "Forks": forks, "Wheels": wheels}


def street_lamp():
    bm = bmesh.new()
    cyl(bm, 0, 0, 0.35, 0, 11.0, 8, 0.7)
    box(bm, -0.6, 0.6, 0, 0.5, -0.6, 0.6)
    pole = obj_of("Pole", bm, (0.25, 0.27, 0.3), 0.5, 0.6, 0.03)
    bm2 = bmesh.new()
    box(bm2, -0.15, 0.15, 10.8, 11.1, -3.4, 0.2)  # arm
    box(bm2, -0.7, 0.7, 10.5, 10.9, -4.4, -2.9)  # lamp housing
    lamp = obj_of("Head", bm2, (0.2, 0.22, 0.25), 0.5, 0.5, 0.03)
    bm3 = bmesh.new()
    box(bm3, -0.5, 0.5, 10.4, 10.55, -4.2, -3.1)
    return {"Pole": pole, "Head": lamp, "Glow": obj_of("Glow", bm3, (1.0, 0.9, 0.55), 0.3, 0.0, 0.01)}


def jersey_barrier():
    bm = bmesh.new()
    prof = [(-1.1, 0), (1.1, 0), (0.9, 1.3), (0.45, 3.6), (-0.45, 3.6), (-0.9, 1.3)]
    lo = [bm.verts.new(ck.B(x, y, -3.0)) for x, y in prof]
    hi = [bm.verts.new(ck.B(x, y, 3.0)) for x, y in prof]
    for i in range(len(prof)):
        j = (i + 1) % len(prof)
        bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
    bm.faces.new(lo[::-1])
    bm.faces.new(hi)
    body = obj_of("Barrier", bm, (0.72, 0.72, 0.7), 0.9, 0.0, 0.04)
    bm2 = bmesh.new()
    for z in (-2.2, -0.4, 1.4):
        box(bm2, -0.5, 0.5, 2.0, 2.6, z, z + 0.8)  # hazard blocks
    return {"Barrier": body, "Hazard": obj_of("Hazard", bm2, (0.95, 0.4, 0.05), 0.6, 0.0, 0.02)}


def cable_drum():
    bm = bmesh.new()
    for x in (-1.6, 1.6):
        wheel_x(bm, x, 2.1, 0, 2.1, 0.3, 14)
    wheel_x(bm, 0, 2.1, 0, 0.6, 3.0, 8)
    drum = obj_of("Drum", bm, (0.6, 0.45, 0.25), 0.9, 0.0, 0.03)
    bm2 = bmesh.new()
    wheel_x(bm2, 0, 2.1, 0, 1.45, 2.9, 14)
    return {"Drum": drum, "Cable": obj_of("Cable", bm2, (0.08, 0.08, 0.09), 0.7, 0.2, 0.03, True)}


def engine_hoist():
    bm = bmesh.new()
    for sx in (-1, 1):
        box(bm, sx * 2.2 - 0.2, sx * 2.2 + 0.2, 0.4, 0.8, -3.2, 2.0)  # legs
    box(bm, -2.4, 2.4, 0.4, 0.8, 1.6, 2.0)
    box(bm, -0.3, 0.3, 0.8, 6.8, 1.4, 2.0)  # mast
    for z in (-3.0, 0):
        box(bm, -0.3, 0.3, 6.4, 6.9, z - 0.2, 2.0) if z == -3.0 else None
    box(bm, -0.25, 0.25, 6.4, 6.9, -3.6, 2.0)  # boom
    frame = obj_of("Hoist", bm, (0.8, 0.12, 0.08), 0.55, 0.3, 0.04)
    bm2 = bmesh.new()
    box(bm2, -0.05, 0.05, 3.3, 6.4, -3.6, -3.5)  # chain
    box(bm2, -0.4, 0.4, 2.9, 3.4, -3.9, -3.2)  # hook block
    for sx in (-2.2, 2.2):
        wheel_x(bm2, sx, 0.3, -3.0, 0.3, 0.3, 8)
        wheel_x(bm2, sx, 0.3, 1.8, 0.3, 0.3, 8)
    return {"Hoist": frame, "Chain": obj_of("Chain", bm2, (0.12, 0.12, 0.14), 0.5, 0.6, 0.02)}


def tool_chest():
    bm = bmesh.new()
    box(bm, -1.6, 1.6, 0.5, 4.2, -1.0, 1.0)
    body = obj_of("Chest", bm, (0.7, 0.1, 0.08), 0.5, 0.3, 0.05)
    bm2 = bmesh.new()
    for k in range(4):
        y = 0.9 + k * 0.85
        box(bm2, -1.5, 1.5, y, y + 0.06, 1.0, 1.08)  # drawer seams
        box(bm2, -0.6, 0.6, y + 0.3, y + 0.4, 1.0, 1.2)  # handles
    for sx in (-1.3, 1.3):
        wheel_x(bm2, sx, 0.3, -0.6, 0.3, 0.3, 8)
        wheel_x(bm2, sx, 0.3, 0.6, 0.3, 0.3, 8)
    box(bm2, -1.7, 1.7, 4.2, 4.4, -1.1, 1.1)
    return {"Chest": body, "Trim": obj_of("Trim", bm2, (0.12, 0.12, 0.14), 0.5, 0.5, 0.02)}


def pipe_stack():
    bm = bmesh.new()
    k = 0
    for row, n in enumerate((4, 3, 2)):
        for i in range(n):
            x = (i - (n - 1) / 2) * 1.35
            wheel_x(bm, 0, 0.65 + row * 1.15, x, 0.65, 8.0, 10)
    return {"Pipes": obj_of("Pipes", bm, (0.45, 0.47, 0.5), 0.55, 0.7, 0.02, True)}


def water_tank():
    bm = bmesh.new()
    cyl(bm, 0, 0, 3.2, 6.0, 11.0, 14)
    cyl(bm, 0, 0, 3.2, 11.0, 12.3, 14, 0.2)
    tank = obj_of("Tank", bm, (0.6, 0.62, 0.66), 0.6, 0.5, 0.05, True)
    bm2 = bmesh.new()
    for sx, sz in ((-2.2, -2.2), (2.2, -2.2), (-2.2, 2.2), (2.2, 2.2)):
        box(bm2, sx - 0.25, sx + 0.25, 0, 6.0, sz - 0.25, sz + 0.25)
    box(bm2, -2.4, 2.4, 2.8, 3.1, -2.4, 2.4)
    for h in (7.2, 9.2):
        cyl(bm2, 0, 0, 3.3, h, h + 0.2, 14)
    return {"Tank": tank, "Legs": obj_of("Legs", bm2, (0.25, 0.27, 0.3), 0.6, 0.5, 0.03)}


def billboard():
    bm = bmesh.new()
    for sx in (-4.5, 4.5):
        box(bm, sx - 0.4, sx + 0.4, 0, 9.55, -0.4, 0.4)  # stop posts under sign frame so sign face stays unobstructed
    box(bm, -5.6, 5.6, 9.5, 13.0, -0.7, -0.3)
    frame = obj_of("Frame", bm, (0.25, 0.27, 0.3), 0.6, 0.5, 0.04)
    bm2 = bmesh.new()
    box(bm2, -5.2, 5.2, 9.9, 12.6, -0.3, -0.2)
    return {"Frame": frame, "Panel": obj_of("Panel", bm2, (0.15, 0.4, 0.28), 0.6, 0.0, 0.02)}


def scrap_bin():
    bm = bmesh.new()
    box(bm, -3.6, 3.6, 0.6, 0.9, -2.2, 2.2)  # floor
    box(bm, -3.6, -3.3, 0.6, 3.8, -2.2, 2.2)
    box(bm, 3.3, 3.6, 0.6, 3.8, -2.2, 2.2)
    box(bm, -3.6, 3.6, 0.6, 3.8, -2.2, -1.9)
    box(bm, -3.6, 3.6, 0.6, 3.8, 1.9, 2.2)
    for sx in (-3.0, 3.0):  # skid feet
        box(bm, sx - 0.3, sx + 0.3, 0, 0.6, -2.4, 2.4)
    bin_ = obj_of("Bin", bm, (0.15, 0.4, 0.28), 0.6, 0.3, 0.05)
    bm2 = bmesh.new()
    for x in (-3.7, 3.7):
        box(bm2, x - 0.12, x + 0.12, 3.4, 3.95, -2.3, 2.3)  # top rim bars
    box(bm2, -3.7, 3.7, 3.7, 3.95, -2.3, -2.05)
    box(bm2, -3.7, 3.7, 3.7, 3.95, 2.05, 2.3)
    return {"Bin": bin_, "Rim": obj_of("Rim", bm2, (0.1, 0.1, 0.12), 0.6, 0.4, 0.03)}


def container():
    bm = bmesh.new()
    box(bm, -2.4, 2.4, 0.4, 5.2, -9.0, 9.0)
    shell = obj_of("Container", bm, (0.7, 0.28, 0.12), 0.65, 0.3, 0.06)
    bm2 = bmesh.new()
    for k in range(14):  # corrugation ribs down each side
        z = -8.4 + k * 1.3
        for sx in (-2.4, 2.4):
            box(bm2, sx - (0.18 if sx < 0 else 0.0), sx + (0.0 if sx < 0 else 0.18), 0.55, 5.05, z, z + 0.5)
    for sx in (-2.3, 2.3):
        box(bm2, sx - 0.18, sx + 0.18, 0.0, 0.5, -9.0, 9.0)
    bm3 = bmesh.new()
    for sx in (-1.0, 1.0):  # door lock bars at the back, plus a frame and handles
        box(bm3, sx - 0.1, sx + 0.1, 0.8, 4.8, 9.0, 9.18)
        box(bm3, sx - 0.3, sx + 0.3, 2.2, 2.5, 9.0, 9.3)
    box(bm3, -2.3, 2.3, 0.45, 0.65, 9.0, 9.12)
    box(bm3, -2.3, 2.3, 4.95, 5.15, 9.0, 9.12)
    box(bm3, -0.05, 0.05, 0.6, 5.0, 9.0, 9.1)
    doors = obj_of("Doors", bm2_doors(), (0.62, 0.24, 0.1), 0.65, 0.3, 0.02)
    return {
        "Shell": shell,
        "Ribs": obj_of("Ribs", bm2, (0.55, 0.2, 0.08), 0.7, 0.3, 0.02),
        "Doors": doors,
        "Hardware": obj_of("Hardware", bm3, (0.62, 0.64, 0.68), 0.4, 0.8, 0.01),
    }


def bm2_doors():
    bm = bmesh.new()
    box(bm, -2.3, 2.3, 0.65, 4.95, 9.0, 9.07)  # door panels, proud of the shell end
    return bm


def crane():
    bm = bmesh.new()
    box(bm, -3, 3, 0, 1.2, -3, 3)  # base
    box(bm, -0.9, 0.9, 1.2, 17, -0.9, 0.9)  # mast
    for z in (-0.9, 0.9):
        for x in (-0.9, 0.9):
            box(bm, x - 0.12, x + 0.12, 1.2, 17, z - 0.12, z + 0.12)
    box(bm, -0.6, 0.6, 16, 17.4, -1.4, 10)  # jib
    box(bm, -0.8, 0.8, 16, 17.6, -5, -1.4)  # counterweight arm
    box(bm, -1.4, 1.4, 15.2, 17.6, -6.6, -4.4)  # counterweight block
    box(bm, -1.0, 1.0, 17.4, 19.2, -0.4, 1.4)  # cab on top
    beam = obj_of("Crane", bm, (0.95, 0.72, 0.1), 0.55, 0.3, 0.05)
    bm2 = bmesh.new()
    box(bm2, -0.1, 0.1, 7, 16, 8.9, 9.1)  # cable
    cyl(bm2, 0, 9.0, 1.1, 5.9, 6.6, 10)  # magnet
    return {"Mast": beam, "Magnet": obj_of("Magnet", bm2, (0.12, 0.12, 0.14), 0.5, 0.7, 0.03)}


def fence():
    bm = bmesh.new()
    for x in (-6, 0, 6):
        box(bm, x - 0.2, x + 0.2, 0, 5.4, -0.2, 0.2)
    box(bm, -6, 6, 5.0, 5.3, -0.12, 0.12)
    box(bm, -6, 6, 0.4, 0.6, -0.12, 0.12)
    posts = obj_of("Posts", bm, (0.45, 0.47, 0.5), 0.5, 0.7, 0.03)
    bm2 = bmesh.new()
    for k in range(-11, 12):  # mesh as slim diagonals
        x = k * 0.5
        box(bm2, x - 0.04, x + 0.04, 0.6, 5.0, -0.04, 0.04)
    return {"Posts": posts, "Mesh": obj_of("Mesh", bm2, (0.6, 0.62, 0.66), 0.5, 0.8, 0.0)}


def shack():
    bm = bmesh.new()
    box(bm, -6, 6, 0, 5.6, -4.5, 4.5)
    walls = obj_of("Walls", bm, (0.78, 0.74, 0.62), 0.85, 0.0, 0.05)
    bm2 = bmesh.new()
    box(bm2, -6.8, 6.8, 5.6, 6.1, -5.2, 5.2)  # flat roof slab
    box(bm2, -6.8, 6.8, 6.1, 6.5, -5.2, -4.7)  # parapet
    roof = obj_of("Roof", bm2, (0.3, 0.3, 0.34), 0.8, 0.1, 0.04)
    bm3 = bmesh.new()
    box(bm3, -1.0, 1.0, 0, 4.1, 4.5, 4.62)  # door
    box(bm3, -4.8, -2.2, 2.2, 4.0, 4.5, 4.62)  # windows
    box(bm3, 2.2, 4.8, 2.2, 4.0, 4.5, 4.62)
    box(bm3, -5.2, 5.2, 4.4, 5.3, 4.5, 4.62)  # sign board
    return {"Walls": walls, "Roof": roof, "Doors": obj_of("Doors", bm3, (0.2, 0.28, 0.34), 0.5, 0.2, 0.02)}


def fuel_pump():
    bm = bmesh.new()
    box(bm, -1.1, 1.1, 0, 4.6, -0.9, 0.9)
    box(bm, -1.3, 1.3, 4.6, 5.2, -1.1, 1.1)
    body = obj_of("Pump", bm, (0.8, 0.12, 0.08), 0.5, 0.3, 0.06)
    bm2 = bmesh.new()
    box(bm2, -0.8, 0.8, 3.0, 4.3, 0.9, 0.98)  # display
    box(bm2, 1.1, 1.5, 1.6, 2.6, -0.2, 0.2)  # nozzle holster
    box(bm2, -1.2, 1.2, 0, 0.5, -1.0, 1.0)
    return {"Pump": body, "Details": obj_of("Details", bm2, (0.1, 0.12, 0.14), 0.4, 0.4, 0.02)}


def workbench():
    bm = bmesh.new()
    box(bm, -3.0, 3.0, 2.6, 3.0, -1.2, 1.2)
    top = obj_of("Top", bm, (0.55, 0.4, 0.22), 0.85, 0.0, 0.04)
    bm2 = bmesh.new()
    for x in (-2.7, 2.7):
        for z in (-0.9, 0.9):
            box(bm2, x - 0.15, x + 0.15, 0, 2.6, z - 0.15, z + 0.15)
    box(bm2, -2.8, 2.8, 0.9, 1.1, -1.0, 1.0)
    box(bm2, -0.6, 0.6, 3.0, 3.5, -0.5, 0.5)  # vise
    return {"Top": top, "Legs": obj_of("Legs", bm2, (0.22, 0.24, 0.28), 0.6, 0.5, 0.03)}


def sign_post():
    bm = bmesh.new()
    box(bm, -0.2, 0.2, 0, 8.0, -0.2, 0.2)
    post = obj_of("Post", bm, (0.3, 0.3, 0.34), 0.6, 0.4, 0.03)
    bm2 = bmesh.new()
    box(bm2, -3.2, 3.2, 5.4, 8.6, -0.3, -0.2)
    return {"Post": post, "Board": obj_of("Board", bm2, (0.96, 0.78, 0.08), 0.5, 0.0, 0.05)}


WRECK_FILE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "meshes", "wrecks", "Wreck_Sedan_Lite.obj"))


def wreck():
    """A real wrecked sedan (the Lite wreck mesh, about 600 faces) sitting on cinder blocks, rusty and wheel-less."""
    before = set(bpy.data.objects)
    bpy.ops.wm.obj_import(filepath=WRECK_FILE, forward_axis="NEGATIVE_Z", up_axis="Y")
    shell = [o for o in bpy.data.objects if o not in before][0]
    shell.name = "Shell"
    shell_mat = ck.material("Shell", (0.46, 0.22, 0.14), 0.85, 0.35)
    shell.data.materials.clear()
    shell.data.materials.append(shell_mat)
    bpy.context.view_layer.objects.active = shell
    bpy.ops.object.select_all(action="DESELECT")
    shell.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)  # the importer may leave an axis rotation on the object
    low = min(v.co.z for v in shell.data.vertices)  # blender z is game up (y)
    shell.location.z += 0.9 - low  # rest the shell on blocks
    bpy.ops.object.select_all(action="DESELECT")
    shell.select_set(True)
    bpy.ops.object.transform_apply(location=True)
    ck.clean_mesh(shell, smooth=True)
    ck.ensure_uv_and_materials(shell, shell_mat)
    bm2 = bmesh.new()
    for sx in (-2.6, 2.6):
        for z in (-3.8, 3.8):
            box(bm2, sx - 0.5, sx + 0.5, 0, 0.9, z - 0.8, z + 0.8)  # cinder blocks
    rust = rust_patches(shell, seed=7)
    return {"Shell": shell, "Rust": rust, "Blocks": obj_of("Blocks", bm2, (0.45, 0.45, 0.44), 0.9, 0.0, 0.04)}


def rust_patches(shell, seed=7, blobs=9, lift=0.03):
    """Copy the shell faces inside a few random blobs, lift them off the surface and colour them dark rust, so a wreck
    reads weathered instead of one flat colour. Whole patches, not scattered faces. A separate part, so Part.Color can tint it."""
    import random

    rng = random.Random(seed)
    src = bmesh.new()
    src.from_mesh(shell.data)
    src.faces.ensure_lookup_table()
    cs = [f.calc_center_median() for f in src.faces]
    lo = [min(c[i] for c in cs) for i in range(3)]
    hi = [max(c[i] for c in cs) for i in range(3)]
    spots = [([rng.uniform(lo[i], hi[i]) for i in range(3)], rng.uniform(1.3, 2.6)) for _ in range(blobs)]
    out = bmesh.new()
    for f, c in zip(src.faces, cs):
        n = f.normal
        if n.z < -0.3:
            continue
        if any(sum((c[i] - p[i]) ** 2 for i in range(3)) < r * r for p, r in spots):
            vs = [out.verts.new(v.co + n * lift) for v in f.verts]
            try:
                out.faces.new(vs)
            except ValueError:
                pass
    src.free()
    mesh = bpy.data.meshes.new("RustMesh")
    ck._bm_to_mesh_keep_mats(out, mesh)
    out.free()
    obj = bpy.data.objects.new("Rust", mesh)
    bpy.context.scene.collection.objects.link(obj)
    rust_mat = ck.material("Rust", (0.1, 0.04, 0.025), 0.95, 0.1)
    obj.data.materials.append(rust_mat)
    # Rust patches are open lifted sheets; preserve outward shell normals while merging duplicates.
    ck.clean_mesh(obj, recalc_normals=False, smooth=False)
    ck.ensure_uv_and_materials(obj, rust_mat)
    return obj


def barrel_rust():
    """Rusted OldSmokey / Ironworks twin oil barrel cluster."""
    bm = bmesh.new()
    for cx, cz, h in ((-1.1, -0.3, 3.3), (1.15, 0.35, 3.1)):
        cyl(bm, cx, cz, 1.05, 0, h, 14)
    drums = obj_of("Drum", bm, (0.42, 0.20, 0.12), 0.85, 0.35, 0.04, True)
    bm2 = bmesh.new()
    for cx, cz, h in ((-1.1, -0.3, 3.3), (1.15, 0.35, 3.1)):
        for y in (0.35, 1.55, h - 0.3):
            cyl(bm2, cx, cz, 1.12, y, y + 0.16, 14)
        cyl(bm2, cx, cz, 0.3, h, h + 0.14, 10)
    return {"Drum": drums, "Rings": obj_of("Rings", bm2, (0.28, 0.24, 0.22), 0.75, 0.5, 0.02)}


def barrel_hazard():
    """CrusherQuarry / Bogwater hazard yellow & charcoal barrel pair."""
    bm = bmesh.new()
    for cx, cz in ((-1.05, 0), (1.05, 0.2)):
        cyl(bm, cx, cz, 1.02, 0, 3.35, 14)
    drums = obj_of("Drum", bm, (0.90, 0.68, 0.10), 0.45, 0.3, 0.04, True)
    bm2 = bmesh.new()
    for cx, cz in ((-1.05, 0), (1.05, 0.2)):
        cyl(bm2, cx, cz, 1.08, 1.35, 1.95, 14)
        cyl(bm2, cx, cz, 0.32, 3.35, 3.5, 10)
    return {"Drum": drums, "Band": obj_of("Band", bm2, (0.16, 0.17, 0.20), 0.55, 0.5, 0.02)}


def tyre_wall():
    """Stacked 2x3 race / Dustbowl barrier tyre wall."""
    bm = bmesh.new()
    for row in range(2):
        for col in (-2.9, 0.0, 2.9):
            tyre(bm, col, 0, row * 1.05, r=1.42, w=1.0, n=12)
    return {"Tyres": obj_of("Tyres", bm, (0.04, 0.04, 0.045), 0.9, bevel=0.0, smooth=True)}


def tyre_big():
    """Oversized quarry / swamp crawler tractor tyre resting upright on a wedge block."""
    bm = bmesh.new()
    wheel_x(bm, 0, 2.3, 0, 2.3, 1.45, 16)
    tire = obj_of("Tyres", bm, (0.05, 0.05, 0.055), 0.9, bevel=0.04, smooth=True)
    bm2 = bmesh.new()
    box(bm2, -1.0, 1.0, 0, 0.7, 1.5, 2.5)
    box(bm2, -1.0, 1.0, 0, 0.7, -2.5, -1.5)
    return {"Tyres": tire, "Chock": obj_of("Chock", bm2, (0.55, 0.40, 0.22), 0.85, 0.0, 0.03)}


def fence_wood():
    """PineRidge split-rail rustic timber fence section (12 studs wide)."""
    bm = bmesh.new()
    for x in (-5.4, 0.0, 5.4):
        box(bm, x - 0.25, x + 0.25, 0, 4.4, -0.25, 0.25)
    posts = obj_of("Posts", bm, (0.42, 0.29, 0.16), 0.9, 0.0, 0.04)
    bm2 = bmesh.new()
    for y in (1.4, 2.9):
        box(bm2, -5.8, 5.8, y - 0.18, y + 0.18, -0.35, -0.15)
    return {"Posts": posts, "Rails": obj_of("Rails", bm2, (0.56, 0.41, 0.24), 0.88, 0.0, 0.03)}


def fence_rust():
    """OldSmokey / Dustbowl corrugated weathered metal panel fence."""
    bm = bmesh.new()
    for x in (-5.2, 5.2):
        cyl(bm, x, 0, 0.22, 0, 5.2, 8)
    posts = obj_of("Posts", bm, (0.34, 0.26, 0.22), 0.75, 0.55, 0.02)
    bm2 = bmesh.new()
    box(bm2, -5.1, 5.1, 0.4, 4.6, -0.12, 0.12)
    return {"Posts": posts, "Sheets": obj_of("Sheets", bm2, (0.50, 0.27, 0.17), 0.85, 0.4, 0.02)}


def fence_steel():
    """Westfield / Ironworks bolted safety steel guardrail."""
    bm = bmesh.new()
    for x in (-4.8, 0.0, 4.8):
        box(bm, x - 0.2, x + 0.2, 0, 3.1, -0.22, 0.22)
    posts = obj_of("Posts", bm, (0.28, 0.30, 0.34), 0.5, 0.7, 0.03)
    bm2 = bmesh.new()
    box(bm2, -5.6, 5.6, 1.5, 2.5, -0.45, -0.15)
    return {"Posts": posts, "Rail": obj_of("Rail", bm2, (0.76, 0.78, 0.82), 0.35, 0.8, 0.03)}


def sloped_box(bm, x0, x1, z0, z1, y0_f, y1_f, y0_b, y1_b):
    """Box in game frame with distinct front (z0) and back (z1) Y bounds."""
    vs = [
        bm.verts.new(ck.B(x, y, z))
        for z, ya, yb in ((z0, y0_f, y1_f), (z1, y0_b, y1_b))
        for y in (ya, yb)
        for x in (x0, x1)
    ]
    for idx in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([vs[i] for i in idx])


def cyl_between(bm, a, b, r0, r1=None, n=10):
    """Cylinder/frustum between two game-frame 3-tuples a -> b."""
    if r1 is None:
        r1 = r0
    pa, pb = Vector(ck.B(*a)), Vector(ck.B(*b))
    axis = pb - pa
    d = axis.normalized()
    up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    u = d.cross(up).normalized()
    v = d.cross(u).normalized()
    lo = [bm.verts.new(pa + (u * math.cos(i * 6.2832 / n) + v * math.sin(i * 6.2832 / n)) * r0) for i in range(n)]
    hi = [bm.verts.new(pb + (u * math.cos(i * 6.2832 / n) + v * math.sin(i * 6.2832 / n)) * r1) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
    bm.faces.new(lo[::-1])
    bm.faces.new(hi)


def tilted_box(bm, cx, cy, cz, sx, sy, sz, rx=0.0, ry=0.0, rz=0.0):
    """Game-frame box centered at (cx, cy, cz) with half-extents (sx, sy, sz) and Euler tilt (rx, ry, rz)."""
    crx, srx = math.cos(rx), math.sin(rx)
    cry, sry = math.cos(ry), math.sin(ry)
    crz, srz = math.cos(rz), math.sin(rz)

    def xform(lx, ly, lz):
        y1, z1 = ly * crx - lz * srx, ly * srx + lz * crx
        x2, z2 = lx * cry + z1 * sry, -lx * sry + z1 * cry
        x3, y3 = x2 * crz - y1 * srz, x2 * srz + y1 * crz
        return ck.B(cx + x3, cy + y3, cz + z2)

    vs = [bm.verts.new(xform(x, y, z)) for z in (-sz, sz) for y in (-sy, sy) for x in (-sx, sx)]
    for idx in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([vs[i] for i in idx])


def crew_shed():
    """Season 1 compact corrugated yard-crew storage shed/locker with sloped roof, double doors, louvers & shelf."""
    bm_walls = bmesh.new()
    box(bm_walls, -4.3, 4.3, 0.0, 0.30, -3.3, 3.3)  # base sill
    sloped_box(bm_walls, -4.1, 4.1, -3.1, 3.1, 0.30, 5.85, 0.30, 4.95)  # sloped locker shell
    for z in (-2.2, -1.1, 0.0, 1.1, 2.2):  # side corrugation ribs
        box(bm_walls, -4.24, -4.10, 0.45, 4.75, z - 0.16, z + 0.16)
        box(bm_walls, 4.10, 4.24, 0.45, 4.75, z - 0.16, z + 0.16)
    for x in (-3.0, -1.5, 0.0, 1.5, 3.0):  # back corrugation ribs
        box(bm_walls, x - 0.16, x + 0.16, 0.45, 4.75, 3.10, 3.24)
    walls = obj_of("Walls", bm_walls, (0.36, 0.44, 0.48), 0.72, 0.35, 0.0)

    bm_roof = bmesh.new()
    sloped_box(bm_roof, -4.6, 4.6, -3.65, 3.65, 5.85, 6.20, 4.95, 5.30)
    for x in (-3.6, -1.8, 0.0, 1.8, 3.6):  # standing-seam roof ridges
        sloped_box(bm_roof, x - 0.10, x + 0.10, -3.55, 3.55, 6.20, 6.34, 5.30, 5.44)
    box(bm_roof, -4.6, 4.6, 5.70, 5.85, -3.68, -3.48)  # front fascia drip edge
    roof = obj_of("Roof", bm_roof, (0.78, 0.34, 0.14), 0.60, 0.35, 0.0)

    bm_doors = bmesh.new()
    box(bm_doors, -2.18, -1.94, 0.30, 4.55, -3.30, -3.10)  # left jamb
    box(bm_doors, 1.94, 2.18, 0.30, 4.55, -3.30, -3.10)  # right jamb
    box(bm_doors, -2.18, 2.18, 4.46, 4.74, -3.34, -3.10)  # header
    box(bm_doors, -1.90, -0.05, 0.32, 4.42, -3.22, -3.10)  # left metal door
    box(bm_doors, 0.05, 1.90, 0.32, 4.42, -3.22, -3.10)  # right metal door
    box(bm_doors, -0.30, -0.14, 1.95, 2.65, -3.34, -3.22)  # left handle
    box(bm_doors, 0.14, 0.30, 1.95, 2.65, -3.34, -3.22)  # right handle
    for sx in (-1, 1):  # front vent louvers
        cx = sx * 3.05
        box(bm_doors, cx - 0.58, cx + 0.58, 3.40, 4.55, -3.20, -3.10)
        for ly in (3.55, 3.92, 4.28):
            box(bm_doors, cx - 0.48, cx + 0.48, ly, ly + 0.14, -3.30, -3.20)
    box(bm_doors, -2.35, 2.35, 4.95, 5.42, -3.26, -3.10)  # nameplate bar
    box(bm_doors, 4.24, 4.92, 2.15, 2.35, -1.85, 1.85)  # exterior tool shelf
    for z in (-1.35, 1.35):
        ck.beam(bm_doors, (4.24, 1.45, z), (4.82, 2.15, z), 0.10)
    doors = obj_of("Doors", bm_doors, (0.18, 0.21, 0.25), 0.50, 0.55, 0.0)
    return {"Walls": walls, "Roof": roof, "Doors": doors}


def hydraulic_shear():
    """Season 1 Ironworks hydraulic scrap shear stand with H-frame base, angled upper jaw & hydraulic piston."""
    bm_frame = bmesh.new()
    for z0, z1 in ((-2.5, -1.6), (1.4, 2.3)):  # H-frame skids
        box(bm_frame, -3.0, 3.0, 0.0, 0.45, z0, z1)
    box(bm_frame, -1.15, 1.15, 0.0, 0.45, -1.6, 1.4)  # H-frame spine
    for sx in (-2.5, 2.5):
        for sz in (-2.05, 1.85):
            box(bm_frame, sx - 0.30, sx + 0.30, 0.45, 0.62, sz - 0.30, sz + 0.30)  # anchor pads
    for sx in (-1.50, 1.50):  # gantry columns
        box(bm_frame, sx - 0.35, sx + 0.35, 0.45, 6.40, -0.55, 1.15)
    box(bm_frame, -2.05, 2.05, 5.95, 6.65, -0.70, 1.25)  # top crosshead
    box(bm_frame, -0.95, 0.95, 0.45, 2.20, -2.55, 0.25)  # lower anvil pedestal
    box(bm_frame, -0.88, 0.88, 2.20, 2.50, -2.45, -0.15)  # fixed lower shear bed
    box(bm_frame, -1.15, 1.15, 1.20, 3.55, 1.15, 2.05)  # rear hazard shroud
    box(bm_frame, 1.85, 2.45, 2.10, 3.45, -0.35, 0.65)  # side control cabinet
    frame = obj_of("Frame", bm_frame, (0.90, 0.50, 0.08), 0.48, 0.35, 0.0)

    bm_jaw = bmesh.new()
    # Angled upper shear jaw beam pivoting at (z=0.75, y=3.20) and extending forward to sharp open blade nose (z=-2.65)
    pts = [(-0.72, 3.25, 1.45), (-0.72, 4.45, 1.45), (-0.72, 3.65, -2.65), (-0.72, 4.85, -2.45)]
    for x0, x1 in ((-0.72, 0.72),):
        vs_l = [bm_jaw.verts.new(ck.B(x0, y, z)) for _, y, z in pts]
        vs_r = [bm_jaw.verts.new(ck.B(x1, y, z)) for _, y, z in pts]
        bm_jaw.faces.new([vs_l[0], vs_l[2], vs_l[3], vs_l[1]])
        bm_jaw.faces.new([vs_r[0], vs_r[1], vs_r[3], vs_r[2]])
        bm_jaw.faces.new([vs_l[0], vs_r[0], vs_r[2], vs_l[2]])
        bm_jaw.faces.new([vs_l[1], vs_l[3], vs_r[3], vs_r[1]])
        bm_jaw.faces.new([vs_l[0], vs_l[1], vs_r[1], vs_r[0]])
        bm_jaw.faces.new([vs_l[2], vs_r[2], vs_r[3], vs_l[3]])
    bmesh.ops.recalc_face_normals(bm_jaw, faces=bm_jaw.faces)
    wheel_x(bm_jaw, 0.0, 3.20, 0.75, 0.42, 4.0, 10)  # main pivot pin through gantry columns
    for tz in (-2.05, -1.25, -0.45):  # hardened shear blade teeth along lower jaw edge
        ty = 3.56 - (tz + 2.05) * 0.10
        box(bm_jaw, -0.82, -0.72, ty - 0.12, ty + 0.18, tz - 0.16, tz + 0.16)
        box(bm_jaw, 0.72, 0.82, ty - 0.12, ty + 0.18, tz - 0.16, tz + 0.16)
    jaw = obj_of("Jaw", bm_jaw, (0.16, 0.17, 0.20), 0.45, 0.70, 0.0)

    bm_piston = bmesh.new()
    box(bm_piston, -0.55, 0.55, 5.65, 5.95, -0.65, 0.15)  # top clevis mount under crosshead
    cyl_between(bm_piston, (0.0, 5.80, -0.35), (0.0, 5.05, -1.10), 0.44, 0.44, 10)  # cylinder barrel
    cyl_between(bm_piston, (0.0, 5.10, -1.05), (0.0, 4.25, -1.85), 0.21, 0.21, 10)  # chrome piston rod
    box(bm_piston, -0.45, 0.45, 4.05, 4.45, -2.05, -1.55)  # jaw clevis bracket
    bmesh.ops.recalc_face_normals(bm_piston, faces=bm_piston.faces)
    piston = obj_of("Piston", bm_piston, (0.82, 0.85, 0.90), 0.22, 0.88, 0.0, True)
    return {"Frame": frame, "Jaw": jaw, "Piston": piston}


def press_wreck():
    """Season 1 Ironworks compacted crushed-chassis press wreck bundle with buckled slabs & axle stub."""
    bm_shell = bmesh.new()
    box(bm_shell, -3.15, 3.15, 0.0, 0.72, -2.75, 2.75)  # flat grounded chassis pan
    tilted_box(bm_shell, 0.04, 1.08, 0.02, 3.20, 0.40, 2.82, rx=0.03, ry=0.04, rz=-0.03)
    tilted_box(bm_shell, -0.08, 1.78, -0.06, 3.05, 0.38, 2.58, rx=-0.04, ry=-0.05, rz=0.04)
    tilted_box(bm_shell, 0.02, 2.40, 0.08, 2.88, 0.32, 2.25, rx=0.05, ry=0.04, rz=-0.03)
    tilted_box(bm_shell, -0.85, 1.28, -2.25, 1.55, 0.48, 0.65, rx=0.14, ry=-0.10, rz=0.08)
    bmesh.ops.recalc_face_normals(bm_shell, faces=bm_shell.faces)
    shell = obj_of("Shell", bm_shell, (0.24, 0.42, 0.46), 0.72, 0.35, 0.06)

    bm_bands = bmesh.new()
    for z in (-1.65, 0.0, 1.65):  # baler compression straps hugging shell tightly with non-coplanar corners
        box(bm_bands, -3.38, 3.38, 2.72, 2.90, z - 0.14, z + 0.14)
        for sx in (-1, 1):
            x0, x1 = (3.20, 3.38) if sx > 0 else (-3.38, -3.20)
            box(bm_bands, x0, x1, 0.08, 2.72, z - 0.14, z + 0.14)
    ck.beam(bm_bands, (-2.55, 0.42, -2.96), (2.35, 2.10, -2.86), 0.14)  # twisted front bumper strap
    bands = obj_of("Bands", bm_bands, (0.14, 0.15, 0.17), 0.55, 0.65, 0.0)

    bm_trim = bmesh.new()
    cyl_between(bm_trim, (2.20, 1.18, -0.95), (3.85, 1.26, -1.05), 0.22, 0.20, 10)  # protruding axle stub
    wheel_x(bm_trim, 3.72, 1.26, -1.05, 0.92, 0.38, 12)  # protruding crushed wheel rim
    wheel_x(bm_trim, 3.88, 1.26, -1.05, 0.52, 0.16, 10)  # hub cap
    cyl_between(bm_trim, (-2.40, 0.85, 1.05), (-3.65, 0.98, 1.15), 0.18, 0.15, 8)  # opposite suspension stub
    box(bm_trim, -0.90, 0.85, 0.35, 0.68, -3.38, -2.65)  # crushed bumper bracket / exhaust stub
    bmesh.ops.recalc_face_normals(bm_trim, faces=bm_trim.faces)
    trim = obj_of("Trim", bm_trim, (0.64, 0.66, 0.70), 0.42, 0.75, 0.0, True)
    return {"Shell": shell, "Bands": bands, "Trim": trim}


def crew_trophy():
    """Season 1 stepped timber/steel yard plinth topped with a golden wrench/wheel emblem."""
    bm_base = bmesh.new()
    box(bm_base, -2.20, 2.20, 0.0, 0.75, -2.20, 2.20)  # bottom timber plinth
    box(bm_base, -1.65, 1.65, 0.75, 2.15, -1.65, 1.65)  # mid pedestal tier
    box(bm_base, -1.25, 1.25, 2.15, 2.75, -1.25, 1.25)  # top pedestal cap
    for sx in (-1.62, 1.62):  # corner pilasters (stop below y=2.15 to avoid coplanar z-fighting)
        for sz in (-1.62, 1.62):
            box(bm_base, sx - 0.12, sx + 0.12, 0.75, 2.10, sz - 0.12, sz + 0.12)
    box(bm_base, -1.05, 1.05, 1.02, 1.88, -1.80, -1.65)  # front plaque backing
    base = obj_of("Base", bm_base, (0.28, 0.21, 0.15), 0.82, 0.15, 0.0)

    bm_trophy = bmesh.new()
    cyl(bm_trophy, 0, 0, 0.76, 2.75, 3.05, 12)  # collar
    cyl(bm_trophy, 0, 0, 0.40, 3.05, 3.45, 10)  # stem
    box(bm_trophy, -0.84, 0.84, 1.16, 1.74, -1.88, -1.80)  # front gold plaque plate
    # Golden wheel ring centered at (0, 4.75, 0), facing -Z
    n_seg = 12
    r_in, r_out, cy, hz = 0.96, 1.36, 4.75, 0.22
    for i in range(n_seg):
        a0, a1 = i * 6.2832 / n_seg, (i + 1) * 6.2832 / n_seg
        c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
        pts_f = [
            bm_trophy.verts.new(ck.B(r_in * c0, cy + r_in * s0, -hz)),
            bm_trophy.verts.new(ck.B(r_out * c0, cy + r_out * s0, -hz)),
            bm_trophy.verts.new(ck.B(r_out * c1, cy + r_out * s1, -hz)),
            bm_trophy.verts.new(ck.B(r_in * c1, cy + r_in * s1, -hz)),
        ]
        pts_b = [
            bm_trophy.verts.new(ck.B(r_in * c0, cy + r_in * s0, hz)),
            bm_trophy.verts.new(ck.B(r_out * c0, cy + r_out * s0, hz)),
            bm_trophy.verts.new(ck.B(r_out * c1, cy + r_out * s1, hz)),
            bm_trophy.verts.new(ck.B(r_in * c1, cy + r_in * s1, hz)),
        ]
        bm_trophy.faces.new(pts_f)
        bm_trophy.faces.new(pts_b[::-1])
        bm_trophy.faces.new([pts_f[1], pts_b[1], pts_b[2], pts_f[2]])
        bm_trophy.faces.new([pts_f[0], pts_f[3], pts_b[3], pts_b[0]])
    ck.cyl_z(bm_trophy, 0.0, cy, 0.34, -0.26, 0.26, 10)  # wheel hub
    for ang in (0.0, math.pi * 0.5, math.pi, math.pi * 1.5):  # 4 wheel spokes
        ck.beam(bm_trophy, (0.0, cy, 0.0), (1.02 * math.cos(ang), cy + 1.02 * math.sin(ang), 0.0), 0.10)
    # Crossed golden open-end mechanic wrench proudly in front (-Z) with C-jaw prongs
    ck.beam(bm_trophy, (-1.05, 3.70, -0.36), (1.05, 5.80, -0.36), 0.13)
    for cx, cy_w, sgn in ((1.15, 5.90, 1.0), (-1.15, 3.60, -1.0)):
        tilted_box(bm_trophy, cx - 0.08 * sgn, cy_w - 0.08 * sgn, -0.36, 0.34, 0.16, 0.14, rz=0.785)  # jaw neck
        tilted_box(bm_trophy, cx + 0.06 * sgn, cy_w + 0.32 * sgn, -0.36, 0.24, 0.10, 0.14, rz=0.785)  # upper jaw prong
        tilted_box(bm_trophy, cx + 0.32 * sgn, cy_w + 0.06 * sgn, -0.36, 0.24, 0.10, 0.14, rz=0.785)  # lower jaw prong
    bmesh.ops.recalc_face_normals(bm_trophy, faces=bm_trophy.faces)
    trophy = obj_of("Trophy", bm_trophy, (0.96, 0.76, 0.18), 0.24, 0.88, 0.0, True)
    return {"Base": base, "Trophy": trophy}


def dust_beacon():
    """Season 1 Dustbowl desert storm warning tripod mast with solar battery box & glowing amber beacon."""
    bm_mast = bmesh.new()
    rad = 2.35
    angles = (math.radians(-150), math.radians(-30), math.radians(90))
    feet = [(rad * math.cos(a), 0.15, rad * math.sin(a)) for a in angles]
    tops = [(0.28 * math.cos(a), 4.35, 0.28 * math.sin(a)) for a in angles]
    for fx, _, fz in feet:
        box(bm_mast, fx - 0.32, fx + 0.32, 0.0, 0.24, fz - 0.32, fz + 0.32)  # tripod footpads
    for f_pt, t_pt in zip(feet, tops):
        ck.beam(bm_mast, f_pt, t_pt, 0.14)
    # Cross-brace ring at mid height
    braces = [(1.45 * math.cos(a), 1.80, 1.45 * math.sin(a)) for a in angles]
    for i in range(3):
        ck.beam(bm_mast, braces[i], braces[(i + 1) % 3], 0.09)
    cyl(bm_mast, 0, 0, 0.52, 4.15, 4.55, 10)  # tripod collar hub
    cyl(bm_mast, 0, 0, 0.24, 1.85, 9.20, 10, 0.72)  # central pole
    for y in (5.6, 6.9, 8.2):  # lattice cross-arms
        box(bm_mast, -0.85, 0.85, y, y + 0.14, -0.10, 0.10)
    box(bm_mast, -0.78, 0.78, 2.00, 3.05, -0.95, 0.15)  # solar battery box
    box(bm_mast, -0.14, 0.14, 3.05, 3.55, -0.58, -0.28)  # solar mount post
    tilted_box(bm_mast, 0.0, 3.60, -0.45, 0.95, 0.08, 0.65, rx=0.35)  # angled solar panel facing -Z/+Y
    cyl(bm_mast, 0, 0, 0.68, 9.15, 9.45, 12)  # top beacon mount flange
    bmesh.ops.recalc_face_normals(bm_mast, faces=bm_mast.faces)
    mast = obj_of("Mast", bm_mast, (0.48, 0.45, 0.40), 0.62, 0.55, 0.0)

    bm_dome = bmesh.new()
    cyl(bm_dome, 0, 0, 0.52, 9.45, 10.05, 12, 0.92)  # amber lens drum
    cyl(bm_dome, 0, 0, 0.48, 10.05, 10.45, 12, 0.42)  # rounded dome top
    dome = obj_of("Dome", bm_dome, (1.0, 0.48, 0.04), 0.20, 0.0, 0.0, True)
    return {"Mast": mast, "Dome": dome}


PROPS = dict(TyrePile=tire_pile, TyreStack=tire_stack, Barrel=barrel, Crate=crate, Pallet=pallet, Cone=cone, JerryCan=jerrycan, ScrapHeap=scrap_heap, CrushedCube=crushed_cube,
             ScrapBin=scrap_bin, Container=container, Crane=crane, FenceSection=fence, Shack=shack, FuelPump=fuel_pump, WorkBench=workbench, SignPost=sign_post, Wreck=wreck, Forklift=forklift, StreetLamp=street_lamp, JerseyBarrier=jersey_barrier, CableDrum=cable_drum, EngineHoist=engine_hoist, ToolChest=tool_chest, PipeStack=pipe_stack, WaterTank=water_tank, Billboard=billboard,
             BarrelRust=barrel_rust, BarrelHazard=barrel_hazard, TyreWall=tyre_wall, TyreBig=tyre_big, FenceWood=fence_wood, FenceRust=fence_rust, FenceSteel=fence_steel,
             CrewShed=crew_shed, HydraulicShear=hydraulic_shear, PressWreck=press_wreck, CrewTrophy=crew_trophy, DustBeacon=dust_beacon)



def verify_uv_bounds(obj, label):
    """Verify ensure_uv_and_materials populated a valid [0, 1] UV layer and non-empty material slots."""
    meta = ck.ensure_uv_and_materials(obj)
    mesh = obj.data
    if meta["uv_layers"] < 1 or meta["mat_slots"] < 1 or meta["empty_mats"] != 0:
        raise RuntimeError(f"{label}: invalid UV/material state: {meta}")
    uv_layer = mesh.uv_layers[0]
    if len(uv_layer.data) == 0:
        raise RuntimeError(f"{label}: empty UV layer")
    for entry in uv_layer.data:
        u, v = entry.uv[0], entry.uv[1]
        if not (math.isfinite(u) and math.isfinite(v)):
            raise RuntimeError(f"{label}: non-finite UV ({u}, {v})")
        if u < -1e-5 or u > 1.0 + 1e-5 or v < -1e-5 or v > 1.0 + 1e-5:
            raise RuntimeError(f"{label}: UV out of [0, 1] bounds ({u:.6f}, {v:.6f})")
    return meta


def main(out, only=None):
    os.makedirs(out, exist_ok=True)
    names = list(only) if only else list(PROPS)
    lines = []
    for name in names:
        fn = PROPS[name]
        ck.reset()
        objs = fn()
        for sub_name, sub_obj in objs.items():
            verify_uv_bounds(sub_obj, f"prop_{name}_{sub_name}")
        tri = ck.export(objs, out, "prop_" + name)
        lines.append(f"{name}: {tri} triangles")
    print("\n".join(lines))
    if os.environ.get("NOPREVIEW") == "1":
        return
    # sheet: every prop in a row
    ck.reset()
    for i, name in enumerate(names):
        col, row = i % 7, i // 7
        for o in PROPS[name]().values():
            o.location = Vector(ck.B(-48 + col * 16, 0, -40 + row * 16))
    world = bpy.data.worlds.new("w")
    if getattr(world, "node_tree", None) is None:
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
    sk.render(os.path.join(out, "props_sheet.png"), 1800, 1000, ck.B(0, 105, 115), ck.B(0, 2.0, 0), lens=28, samples=48)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    main(args[0] if args else "props_out", args[1:] or None)
