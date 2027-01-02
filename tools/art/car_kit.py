"""Low-poly car generator for Motor Tycoon (planner, own work, no third-party assets). Needs the `bpy` pip package.

Usage: python3 tools/art/car_kit.py OUTDIR [car ...]       (no names = every car)
       NARROW=1 python3 ...   narrower road cars (chassis width = 2 * (track - 0.9)); default is the game's 3.9
For each car it writes five untextured OBJ parts and a preview PNG:
  <Car>_Body.obj   paint colour (Part.Color = chosen paint)    <Car>_Glass.obj  glass, Transparency about 0.4
  <Car>_Trim.obj   dark bumpers, grille, sills                  <Car>_LampF.obj / <Car>_LampR.obj  light parts
Frame is the game's: studs, origin = centre of the 6 x 1 x 12 Chassis part, front = -Z, up = +Y, chassis top y = 0.5,
wheels (code-built) at x +-3.9, z +-4, radius 1.5, centre y -1. The body drops to y -1.25 and has wheel arches,
so the tyres sit in it; it hides the chassis block. 1 OBJ unit = 1 stud. Budget: under 1,500 triangles.
"""
import math
import os
import sys

try:
    import bpy
    import bmesh
    from mathutils import Vector
except ImportError:
    bpy = None
    bmesh = None
    Vector = None

BELLY, SHOULDER = -1.25, 1.55
TRACK, WHEEL_R, WHEEL_Y = 3.9, 1.5, -1.0
HW = TRACK + 0.2


def set_track(track):
    """Wheel track (x of the wheel centres). The game uses 3.9; a car can be narrower once VehicleService reads
    a per-vehicle `track`. Body width follows it."""
    global TRACK, HW
    TRACK = track
    HW = track + 0.2


# Upper line of each car front to back: (z, top height, half width of the top). The cabin is wherever top > SHOULDER.
# windows: z ranges of side windows; screen / rear: (z start, z end) of the windscreen and rear glass slopes.
CARS = {
    # Hot hatch: short, tall tail, roof spoiler.
    "Hatchback": dict(
        nt=3.1,
        len=1.1,
        top=[(-5.9, 1.1, 2.2), (-5.2, 1.6, 2.5), (-3.0, 1.9, 2.6), (-1.5, 3.4, 2.3), (3.2, 3.5, 2.3), (5.2, 2.6, 2.45), (5.9, 2.0, 2.6)],
        screen=(-3.0, -1.5), rear=(3.2, 5.2), windows=[(-1.2, 0.9), (1.2, 3.0)], color=(0.85, 0.2, 0.1), spoiler="roof", stripe=None,
    ),
    # Three-box family sedan.
    "Sedan": dict(
        nt=3.2,
        len=1.35,
        top=[(-6.0, 1.1, 2.2), (-5.3, 1.7, 2.5), (-2.6, 1.95, 2.6), (-1.0, 3.4, 2.3), (2.0, 3.45, 2.3), (3.4, 2.0, 2.5), (5.6, 1.95, 2.6), (5.95, 1.5, 2.55)],
        screen=(-2.6, -1.0), rear=(2.0, 3.4), windows=[(-0.8, 0.9), (1.2, 1.9)], color=(0.2, 0.4, 0.75),
    ),
    # Low sports coupe: long nose, fastback, big wing.
    "Coupe": dict(
        nt=3.0,
        top=[(-6.0, 0.8, 2.2), (-5.3, 1.3, 2.5), (-2.8, 1.55, 2.6), (-0.7, 2.85, 2.2), (1.2, 2.9, 2.2), (4.2, 1.8, 2.45), (5.9, 1.7, 2.6)],
        screen=(-2.8, -0.7), rear=(1.2, 4.2), windows=[(-0.5, 1.4)], color=(0.95, 0.75, 0.05), spoiler="wing", scoop=False,
    ),
    # Muscle fastback: long hood with a scoop, short deck, racing stripes.
    "Muscle": dict(
        nt=3.2,
        len=1.35,
        top=[(-6.0, 1.3, 2.4), (-5.4, 2.0, 2.7), (-3.6, 2.35, 2.8), (-1.8, 2.3, 2.8), (-0.2, 3.25, 2.4), (1.6, 3.25, 2.4), (4.6, 2.1, 2.6), (5.6, 2.05, 2.8), (5.95, 1.65, 2.75)],
        screen=(-1.8, -0.2), rear=(1.6, 4.6), windows=[(0.0, 1.5)], color=(0.08, 0.1, 0.35), scoop=True, stripe=(0.95, 0.95, 0.95), spoiler="lip",
    ),
    # Estate with roof rails.
    "Wagon": dict(
        nt=3.3,
        len=1.3,
        top=[(-6.0, 1.2, 2.3), (-5.3, 1.75, 2.55), (-3.0, 2.0, 2.65), (-1.6, 3.5, 2.4), (5.2, 3.55, 2.4), (5.9, 3.0, 2.5)],
        screen=(-3.0, -1.6), rear=(5.2, 5.9), windows=[(-1.3, 0.8), (1.1, 3.0), (3.3, 4.9)], color=(0.25, 0.5, 0.35), rack=True,
    ),
    # Retro camper van: rounded nose, two-tone roof.
    "Van": dict(
        nt=3.3,
        len=1.12,
        top=[(-6.0, 1.3, 2.3), (-5.6, 2.7, 2.5), (-4.6, 3.6, 2.7), (-3.4, 4.4, 2.75), (5.9, 4.5, 2.75)],
        screen=(-4.6, -3.4), rear=(5.9, 5.9), windows=[(-3.1, -1.2), (-0.8, 1.2), (1.6, 3.6)], color=(0.35, 0.65, 0.7), rack=True,
    ),
    # Work pickup with bull bar and cab lights.
    "Pickup": dict(
        nt=3.4,
        lamp="round",
        top=[(-6.0, 1.2, 2.4), (-5.3, 2.1, 2.7), (-2.8, 2.3, 2.8), (-1.6, 3.9, 2.5), (0.3, 3.9, 2.5), (0.9, 1.75, 3.4), (5.9, 1.75, 3.4)],
        screen=(-2.8, -1.6), rear=(0.3, 0.9), windows=[(-1.4, 0.1)], color=(0.8, 0.4, 0.1), bed=(1.0, 5.9), bullbar=True,
    ),
    # Fifties cruiser: round-ish lamps, tailfins, two-tone.
    "Cruiser": dict(
        nt=3.3,
        lamp="round",
        len=1.5,
        top=[(-6.0, 1.0, 2.4), (-5.3, 1.7, 2.7), (-2.6, 1.95, 2.8), (-1.3, 3.0, 2.5), (2.6, 3.05, 2.5), (3.8, 1.95, 2.7), (5.6, 1.95, 2.8), (5.95, 1.5, 2.75)],
        screen=(-2.6, -1.3), rear=(2.6, 3.8), windows=[(-1.1, 0.9), (1.2, 2.4)], color=(0.45, 0.8, 0.75), fins=True, stripe=(0.98, 0.96, 0.9), round=True,
    ),
    # Supercar: very low, wide, long tail, big wing (VEHICLE_ROSTER dream car).
    "Supercar": dict(
        nt=3.2,
        len=1.4,
        top=[(-6.0, 0.9, 2.5), (-5.4, 1.4, 2.8), (-3.2, 1.7, 2.9), (-1.6, 2.7, 2.5), (1.2, 2.75, 2.5), (3.4, 1.95, 2.7), (5.6, 1.9, 2.9), (5.95, 1.4, 2.8)],
        screen=(-3.2, -1.6), rear=(1.2, 3.4), windows=[(-1.4, 0.9)], color=(0.8, 0.05, 0.08), spoiler="wing", scoop=False, stripe=(0.95, 0.95, 0.95),
    ),
    # Roadster: open two-seater, low windscreen only, flat tail (VEHICLE_ROSTER convertible).
    "Roadster": dict(
        nt=3.1,
        len=1.3,
        top=[(-6.0, 1.1, 2.3), (-5.3, 1.7, 2.6), (-2.8, 1.95, 2.7), (-1.9, 2.55, 2.4), (-1.2, 2.55, 2.4), (-0.4, 1.9, 2.6), (5.5, 1.85, 2.7), (5.95, 1.45, 2.6)],
        screen=(-2.8, -1.9), rear=(0.0, 0.1), windows=[(-1.6, -1.2)], color=(0.1, 0.55, 0.6),
    ),
    # Box truck: short cab and a tall enclosed box (VEHICLE_ROSTER work truck).
    "BoxTruck": dict(
        top=[(-6.0, 1.3, 2.4), (-5.3, 2.2, 2.7), (-3.6, 2.5, 2.8), (-2.9, 4.1, 2.6), (-2.1, 4.1, 2.6), (-2.0, 6.2, 3.0), (5.9, 6.2, 3.0)],
        screen=(-3.6, -2.9), rear=(5.9, 5.9), windows=[(-3.3, -2.2)], color=(0.9, 0.9, 0.92), bullbar=True,
    ),
    # Crew cab pickup: four doors, shorter bed (VEHICLE_ROSTER work truck).
    "CrewCab": dict(
        nt=3.4,
        lamp="round",
        top=[(-6.0, 1.2, 2.4), (-5.3, 2.1, 2.7), (-2.8, 2.3, 2.8), (-1.6, 3.9, 2.5), (1.6, 3.9, 2.5), (2.3, 1.75, 3.4), (5.9, 1.75, 3.4)],
        screen=(-2.8, -1.6), rear=(1.6, 2.3), windows=[(-1.4, -0.2), (0.1, 1.4)], color=(0.28, 0.31, 0.36), bed=(2.4, 5.9), bullbar=True,
    ),
    # Hot rod: chopped roof, exposed blower on the hood, side pipes.
    "HotRod": dict(
        nt=3.0,
        len=1.2,
        top=[(-6.0, 1.2, 2.3), (-5.3, 1.9, 2.6), (-3.4, 2.2, 2.7), (-2.0, 2.3, 2.5), (-1.3, 3.0, 2.3), (0.4, 3.0, 2.3), (2.2, 2.0, 2.5), (5.6, 1.95, 2.6), (5.95, 1.5, 2.55)],
        screen=(-2.0, -1.3), rear=(0.4, 2.2), windows=[(-1.1, 0.2)], color=(0.85, 0.33, 0.04), stripe=(0.08, 0.08, 0.08), blower=True,
    ),
    # Dune buggy: open tub with a roll cage (VEHICLE_ROSTER off-road light).
    "DuneBuggy": dict(
        nt=3.3,
        len=1.1,
        top=[(-6.0, 1.0, 2.3), (-5.3, 1.6, 2.5), (-3.0, 1.8, 2.6), (-1.0, 1.9, 2.4), (1.5, 1.9, 2.4), (3.0, 1.7, 2.6), (5.9, 1.5, 2.5)],
        screen=(-3.0, -2.95), rear=(1.0, 1.05), windows=[(-0.6, -0.4)], color=(0.55, 0.8, 0.1), cage=True, bullbar=True,
    ),
    # UTV side-by-side: caged cab and a small bed.
    "UTV": dict(
        nt=3.3,
        lamp="round",
        top=[(-6.0, 1.2, 2.4), (-5.3, 1.9, 2.6), (-3.0, 2.1, 2.7), (-1.5, 2.2, 2.5), (1.0, 2.2, 2.5), (1.6, 1.75, 3.3), (5.9, 1.75, 3.3)],
        screen=(-3.0, -2.95), rear=(1.0, 1.05), windows=[(-0.6, -0.4)], color=(0.3, 0.5, 0.25), cage=True, bed=(1.7, 5.9),
    ),
    # Rally wagon: estate with livery stripes, spare wheel and a roof light bar.
    "RallyWagon": dict(
        nt=3.3,
        len=1.25,
        lamp="round", spare=True, lightbar=True,
        top=[(-6.0, 1.2, 2.3), (-5.3, 1.75, 2.55), (-3.0, 2.0, 2.65), (-1.6, 3.5, 2.4), (5.0, 3.55, 2.4), (5.9, 3.0, 2.5)],
        screen=(-3.0, -1.6), rear=(5.0, 5.9), windows=[(-1.3, 0.8), (1.1, 3.0), (3.3, 4.7)], color=(0.1, 0.25, 0.65), stripe=(0.97, 0.97, 0.97), rack=True,
    ),
    # Lowrider: long, low three-box with chrome-ish round lamps and a stripe.
    "Lowrider": dict(
        nt=3.2,
        len=1.6,
        lamp="round",
        top=[(-6.0, 0.9, 2.3), (-5.3, 1.4, 2.6), (-2.6, 1.7, 2.7), (-1.1, 2.9, 2.4), (2.2, 2.95, 2.4), (3.6, 1.7, 2.6), (5.6, 1.7, 2.7), (5.95, 1.3, 2.65)],
        screen=(-2.6, -1.1), rear=(2.2, 3.6), windows=[(-0.9, 0.8), (1.0, 2.0)], color=(0.5, 0.1, 0.55), stripe=(0.9, 0.75, 0.2),
    ),
    # Tow truck: cab, flat deck, A-frame boom (the game's hero vehicle).
    "TowTruck": dict(
        top=[(-6.0, 1.2, 2.4), (-5.3, 2.0, 2.7), (-3.4, 2.2, 2.8), (-2.0, 4.1, 2.5), (0.0, 4.1, 2.5), (0.5, 1.5, 3.2), (5.9, 1.5, 3.2)],
        screen=(-3.4, -2.0), rear=(0.0, 0.5), windows=[(-1.8, -0.1)], color=(0.8, 0.16, 0.04), lamp="round", tow=True,
    ),
    # Recovery buggy: agile open/caged off-road tow rig with lightbar, bullbar, beacon and A-frame boom.
    "RecoveryBuggy": dict(
        nt=3.4,
        len=1.1,
        top=[(-6.0, 1.15, 2.3), (-5.3, 1.75, 2.5), (-3.1, 1.95, 2.6), (-1.0, 2.05, 2.4), (0.8, 2.05, 2.4), (1.4, 1.65, 3.2), (5.9, 1.65, 3.2)],
        screen=(-3.1, -2.5), rear=(0.8, 1.4), windows=[(-0.6, -0.4)], color=(0.90, 0.45, 0.06),
        lamp="round", cage=True, cage_h=2.1, tow=True, beacon=True, bullbar=True, lightbar=True,
    ),
    # Heavy wrecker: tall industrial cab, wide rear wrecker shoulders, heavy A-frame boom and bullbar.
    "HeavyWrecker": dict(
        nt=3.9,
        len=1.2,
        top=[(-6.0, 1.35, 2.55), (-5.3, 2.35, 2.8), (-3.5, 2.55, 2.85), (-2.4, 4.4, 2.65), (-0.1, 4.4, 2.65), (0.5, 1.65, 3.4), (5.9, 1.65, 3.4)],
        screen=(-3.5, -2.4), rear=(-0.1, 0.5), windows=[(-2.1, -0.3)], color=(0.72, 0.16, 0.06),
        lamp="round", tow=True, wrecker=True, beacon=True, bullbar=True, lightbar=True,
    ),
    # Flatbed truck: long deck with stake posts, for bundle crates.
    "Flatbed": dict(
        top=[(-6.0, 1.3, 2.4), (-5.3, 2.1, 2.7), (-3.2, 2.3, 2.8), (-1.8, 4.0, 2.5), (0.2, 4.0, 2.5), (0.7, 1.45, 3.2), (5.9, 1.45, 3.2)],
        screen=(-3.2, -1.8), rear=(0.2, 0.7), windows=[(-1.6, 0.0)], color=(0.15, 0.4, 0.65), lamp="round", beacon=True, flat=True, bullbar=True,
    ),
    # Rollback wrecker: cab-forward carrier with a long low rollback bed.
    "RollbackWrecker": dict(
        nt=3.9,
        len=1.25,
        top=[(-6.0, 1.25, 2.5), (-5.4, 2.25, 2.75), (-3.3, 2.45, 2.8), (-2.1, 4.15, 2.6), (0.3, 4.15, 2.6), (0.8, 1.35, 3.3), (5.9, 1.35, 3.3)],
        screen=(-3.3, -2.1), rear=(0.3, 0.8), windows=[(-1.9, 0.0)], color=(0.14, 0.46, 0.62),
        lamp="round", beacon=True, flat=True, bullbar=True,
    ),
    # Dump truck: heavy quarry dumper with tall, wide dump bed walls.
    "DumpTruck": dict(
        nt=3.9,
        len=1.25,
        top=[(-6.0, 1.35, 2.55), (-5.3, 2.45, 2.8), (-3.2, 2.65, 2.85), (-2.2, 4.35, 2.65), (-0.2, 4.35, 2.65), (0.4, 1.75, 3.45), (5.9, 1.75, 3.45)],
        screen=(-3.2, -2.2), rear=(-0.2, 0.4), windows=[(-2.0, -0.4)], color=(0.86, 0.62, 0.08),
        lamp="round", bed=(0.5, 5.9), bed_h=3.55, bed_w=0.15, beacon=True, bullbar=True,
    ),
    # Mud crawler: narrow, tall, roll cage and bull bar (game width 4.4, track 3.1).
    "Crawler": dict(
        nt=3.1,
        lightbar=True, winch=True,
        top=[(-6.0, 1.9, 1.7), (-5.4, 2.6, 1.9), (-3.4, 2.8, 2.0), (-2.4, 4.1, 1.8), (2.2, 4.2, 1.8), (3.4, 3.2, 1.9), (5.9, 3.0, 2.0)],
        screen=(-3.4, -2.4), rear=(2.2, 3.4), windows=[(-2.0, 0.0), (0.4, 2.0)], color=(0.35, 0.4, 0.2), rack=True, bullbar=True,
    ),
    # Boxy trail 4x4: tall, roof rack, bull bar.
    "Trail": dict(
        nt=3.4,
        lamp="round", spare=True,
        top=[(-6.0, 1.6, 2.5), (-5.4, 2.3, 2.8), (-3.2, 2.5, 2.9), (-2.8, 3.9, 2.7), (5.4, 4.0, 2.7), (5.9, 3.6, 2.7)],
        screen=(-3.2, -2.8), rear=(5.4, 5.9), windows=[(-2.6, -0.4), (-0.1, 2.2), (2.5, 5.0)], color=(0.5, 0.55, 0.25), rack=True, bullbar=True,
    ),
}


def interp(top, z):
    for (z0, y0, w0), (z1, y1, w1) in zip(top, top[1:]):
        if z0 <= z <= z1:
            t = 0 if z1 == z0 else (z - z0) / (z1 - z0)
            return y0 + (y1 - y0) * t, w0 + (w1 - w0) * t
    z0, y0, w0 = top[0] if z < top[0][0] else top[-1]
    return y0, w0


def B(x, y, z):
    """Game frame (x, y up, z back) to Blender (x, -z, y): a rotation, so winding is kept."""
    return Vector((x, -z, y))


def new_obj(name, bm):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def box(bm, x0, x1, y0, y1, z0, z1):
    vs = [bm.verts.new(B(x, y, z)) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    for idx in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([vs[i] for i in idx])


def stretch(car, k):
    """Scales every z coordinate of a car spec by k (length only; widths and heights stay)."""
    out = dict(car)
    out["top"] = [(z * k, y, w) for z, y, w in car["top"]]
    for key in ("screen", "rear", "bed"):
        if key in car:
            out[key] = tuple(z * k for z in car[key])
    out["windows"] = [(a * k, b * k) for a, b in car["windows"]]
    return out


def chaikin(top, rounds=1):
    """Corner cutting on the (z, top y, top half-width) profile: bevelled roof, hood and screen lines instead of hard folds.
    Ends are kept, so nose and tail stay where they are."""
    pts = [tuple(p) for p in top]
    for _ in range(rounds):
        out = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            out.append(tuple(0.75 * x + 0.25 * y for x, y in zip(a, b)))
            out.append(tuple(0.25 * x + 0.75 * y for x, y in zip(a, b)))
        out.append(pts[-1])
        pts = out
    return pts


def body_shell(car):
    bm = bmesh.new()
    top = car["top"]
    rings = []
    for z, ytop, wtop in top:
        ysh = min(SHOULDER, ytop - 0.1)
        lowhw = HW - 0.25 if abs(z) > 5.4 else HW  # the nose and tail pull in a little
        wsh = lowhw - 0.1
        wt = wtop + 0.45  # the cabin is narrower than the body: a car-like shoulder
        if ytop <= SHOULDER + 0.2:  # hood and boot lids: a crowned panel
            wt = min(wsh - 0.5, wtop + 0.8)
        pts = [(-lowhw + 0.3, BELLY), (lowhw - 0.3, BELLY), (lowhw, BELLY + 0.5), (lowhw, ysh - 0.5), (wsh, ysh), (wt, ytop), (-wt, ytop), (-wsh, ysh), (-lowhw, ysh - 0.5), (-lowhw, BELLY + 0.5)]
        rings.append([bm.verts.new(B(x, y, z)) for x, y in pts])
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new([a[i], a[j], b[j], b[i]])
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    ztail = top[-1][0]
    if car.get("spoiler") == "roof":
        zr = car["rear"][0] + 1.5
        yr, wr = interp(top, zr)
        box(bm, -wr, wr, yr + 0.12, yr + 0.35, zr - 0.2, zr + 0.5)
    elif car.get("spoiler") == "lip":
        box(bm, -2.9, 2.9, 2.2, 2.5, ztail - 0.9, ztail - 0.3)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def tail_fins(car):
    """Swept blade on each rear fender, built apart so the arch boolean cannot swallow it."""
    bm = bmesh.new()
    top = car["top"]
    ztail = car["tail"] if "tail" in car else top[-1][0]
    for sx in ((-1, 1) if car.get("fins") else ()):
        xo = sx * (HW - 0.6)
        yb0, _ = interp(top, ztail - 2.6)
        yb1, _ = interp(top, ztail - 0.1)
        # side profile (z, y): low at the front, swept up to a point behind the tail lamp
        prof = [(ztail - 2.6, yb0 - 0.1), (ztail - 0.1, yb1 - 0.1), (ztail + 0.35, yb1 + 1.35), (ztail - 0.4, yb1 + 0.95), (ztail - 1.5, yb0 + 0.35)]
        lo = [bm.verts.new(B(xo - 0.15, y, z)) for z, y in prof]
        hi = [bm.verts.new(B(xo + 0.15, y, z)) for z, y in prof]
        for i in range(len(prof)):
            j = (i + 1) % len(prof)
            bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
        bm.faces.new(lo[::-1])
        bm.faces.new(hi)
    if car.get("spoiler") == "wing":  # rear wing on two posts, kept out of the arch boolean
        ztail2 = top[-1][0]
        ydeck, _ = interp(top, ztail2 - 0.9)
        box(bm, -3.0, 3.0, ydeck + 0.95, ydeck + 1.15, ztail2 - 1.4, ztail2 - 0.5)
        for sx in (-2.6, 2.6):
            box(bm, sx - 0.15, sx + 0.15, ydeck - 0.1, ydeck + 0.95, ztail2 - 1.1, ztail2 - 0.7)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def bed_walls(car):
    """Pickup bed walls (or heavy wrecker side shoulders), built apart from the body so the arch boolean cannot swallow them."""
    bm = bmesh.new()
    if car.get("wrecker"):
        zt = car["top"][-1][0]
        zc = car["rear"][1]
        w = HW - 0.05
        for sx in (-1, 1):
            x0, x1 = (w - 1.5, w) if sx > 0 else (-w, -w + 1.5)
            box(bm, x0, x1, 1.55, 2.55, zc + 0.4, zt - 0.1)
    else:
        z0, z1 = car["bed"]
        w = HW - 0.1 + car.get("bed_w", 0.0)
        bh = car.get("bed_h", 2.75)
        front_h = bh + 0.3 if car.get("bed_h") else 3.0
        box(bm, -w, -w + 0.45, 1.6, bh, z0 + 0.35, z1 - 0.3)
        box(bm, w - 0.45, w, 1.6, bh, z0 + 0.35, z1 - 0.3)
        box(bm, -w, w, 1.6, bh, z1 - 0.3, z1)
        box(bm, -w, w, 1.6, front_h, z0, z0 + 0.35)
        # Solid bed floor slab spans the full bed width so tapered rear fenders leave no open bed seam
        box(bm, -w, w, 1.45, 1.78, z0, z1)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def cylinder_cutter(sx, zc, radius, depth):
    bpy.ops.mesh.primitive_cylinder_add(vertices=28, radius=radius, depth=depth, location=B(sx * (TRACK + 0.1), WHEEL_Y, zc), rotation=(0, math.radians(90), 0))
    obj = bpy.context.object
    return obj


def cut_arches(body):
    bpy.context.view_layer.objects.active = body
    for sx in (-1, 1):
        for zc in (-4.0, 4.0):
            cutter = cylinder_cutter(sx, zc, WHEEL_R + 0.3, 2.0)
            mod = body.modifiers.new("arch", "BOOLEAN")
            mod.operation = "DIFFERENCE"
            mod.solver = "EXACT"
            mod.object = cutter
            bpy.context.view_layer.objects.active = body
            bpy.ops.object.modifier_apply(modifier="arch")
            bpy.data.objects.remove(cutter, do_unlink=True)


def quad_out(bm, pts, centre=None):
    if centre is None:
        centre = Vector((0, 0, 1.5))
    vs = [bm.verts.new(B(*p)) for p in pts]
    face = bm.faces.new(vs)
    face.normal_update()
    if face.normal.dot(face.calc_center_median() - centre) < 0:
        face.normal_flip()


def side_point(top, z, t):
    """A point t (0 shoulder .. 1 roof edge) up the slanted cabin side at z, on the right-hand side."""
    ytop, w = interp(top, z)
    ysh = min(SHOULDER, ytop - 0.1)
    wsh = HW - 0.1
    wt = w + 0.45
    return wsh + (wt - wsh) * t + 0.05, ysh + (ytop - ysh) * t


def glass(car):
    bm = bmesh.new()
    top = car["top"]
    centre = Vector((0, 0, 1.0))
    wins = sorted(car["windows"])
    grown = []
    for i, (a, b) in enumerate(wins):  # bigger side glass: grow each window, keeping a 0.4 pillar between neighbours
        lo = wins[i - 1][1] + 0.4 if i else a - 0.45
        hi = wins[i + 1][0] - 0.4 if i + 1 < len(wins) else b + 0.45
        grown.append((max(min(a - 0.3, a), lo) if a - 0.3 < lo else a - 0.3, min(b + 0.3, hi) if b + 0.3 > hi else b + 0.3))
    if not car.get("cage"):
        for s in (-1, 1):
            for z0, z1 in grown:
                pts = []
                for z, t in ((z0, 0.06), (z1, 0.06), (z1 - 0.2, 0.93), (z0 + 0.2, 0.93)):
                    x, y = side_point(top, z, t)
                    pts.append((s * x, y + 0.12, z))
                quad_out(bm, pts, centre)
    rear_pairs = (car["screen"],) if car.get("cage") else (car["screen"], car["rear"])
    for z0, z1 in rear_pairs:
        if z1 - z0 < 0.2:
            continue
        zs = [z0 + 0.03] + [z for z, _, _ in top if z0 + 0.05 < z < z1 - 0.05] + [z1 - 0.03]
        lift = 0.07
        for za, zb in zip(zs, zs[1:]):
            ya, wa = interp(top, za)
            yb, wb = interp(top, zb)
            wa, wb = wa + 0.12, wb + 0.12  # a little inside the roof edge (the body top is w + 0.45 wide)
            quad_out(bm, [(-wa, ya + lift, za), (wa, ya + lift, za), (wb, yb + lift, zb), (-wb, yb + lift, zb)], centre)
    return bm


def panel_lines(car, bm):
    """Thin dark seams so a flat colour reads as separate panels: hood edges and cross cut, boot lid, and a side crease."""
    top = car["top"]
    zf, zr = top[0][0], top[-1][0]
    zs = car["screen"][0]
    z0, z1 = zf + 1.0, zs - 0.35
    if z1 - z0 > 1.5:
        n = 6
        for sx in (-1, 1):
            for k in range(n):
                za, zb = z0 + (z1 - z0) * k / n, z0 + (z1 - z0) * (k + 1) / n
                ya, wa = interp(top, za)
                yb, wb = interp(top, zb)
                beam(bm, (sx * (wa - 0.75), ya + 0.02, za), (sx * (wb - 0.75), yb + 0.02, zb), 0.035)
        y, w = interp(top, z1)
        beam(bm, (-(w - 0.75), y + 0.02, z1), (w - 0.75, y + 0.02, z1), 0.035)
    if "bed" not in car and not car.get("rack") and car["rear"][1] < zr - 1.6:
        zb = car["rear"][1] + 0.9
        y, w = interp(top, zb)
        beam(bm, (-(w - 0.6), y + 0.02, zb), (w - 0.6, y + 0.02, zb), 0.035)
    for sx in (-1, 1):  # character line along the flank
        x = HW + 0.02
        x0, x1 = (x, x + 0.07) if sx > 0 else (-x - 0.07, -x)
        box(bm, x0, x1, BELLY + 1.15, BELLY + 1.22, -2.0, 2.0)


def trim(car):
    bm = bmesh.new()
    top = car["top"]
    zf, zr = top[0][0], top[-1][0]
    box(bm, -HW + 0.4, HW - 0.4, -1.05, -0.2, zf - 0.3, zf + 0.35)  # front bumper
    box(bm, -HW + 0.4, HW - 0.4, -1.05, -0.2, zr - 0.35, zr + 0.3)  # rear bumper
    box(bm, -2.0, 2.0, -0.1, 0.45, zf - 0.02, zf + 0.12)  # grille
    box(bm, -1.0, 1.0, -0.62, -0.3, zf - 0.45, zf - 0.28)  # plate holder
    if car.get("tow") or car.get("flat"):
        deck_trim(car, bm)
    if car.get("flat"):  # lockable toolboxes under the deck, between the axles
        for sx in (-1, 1):
            x0, x1 = (HW, HW + 0.5) if sx > 0 else (-HW - 0.5, -HW)
            box(bm, x0, x1, BELLY + 0.3, BELLY + 1.5, 0.9, 2.5)
            hx0, hx1 = (HW + 0.5, HW + 0.58) if sx > 0 else (-HW - 0.58, -HW - 0.5)
            box(bm, hx0, hx1, BELLY + 0.8, BELLY + 1.0, 1.4, 2.0)
    for s in (-1, 1):
        x = HW + 0.02
        x0, x1 = (x, x + 0.1) if s > 0 else (-x - 0.1, -x)
        box(bm, x0, x1, BELLY, BELLY + 0.4, -3.0, 3.0)  # sill
        for z in [w[0] - 0.12 for w in car["windows"][1:]] + [car["windows"][0][0] - 0.25]:
            box(bm, x0, x1, BELLY + 0.5, SHOULDER, z, z + 0.07)  # door cut
        mx = (HW - 0.35) * s
        yf, wf = interp(top, car["screen"][0])
        box(bm, mx - 0.4 if s > 0 else mx - 0.4, mx + 0.4, SHOULDER + 0.1, SHOULDER + 0.6, car["screen"][1] + 0.2, car["screen"][1] + 0.7)  # mirrors
    for k in () if os.environ.get("LITE") else (-1, 0, 1):  # grille slats
        box(bm, -1.7, 1.7, 0.02 + k * 0.17, 0.1 + k * 0.17, zf - 0.07, zf + 0.0)
    for sx in (-1, 1):  # exhaust tips
        box(bm, sx * 1.9 - 0.28, sx * 1.9 + 0.28, -0.95, -0.55, zr + 0.2, zr + 0.75)
        for z in (w[0] + 0.15 for w in car["windows"]):  # door handles
            xh = HW + 0.02
            box(bm, (xh if sx > 0 else -xh - 0.18), (xh + 0.18 if sx > 0 else -xh), SHOULDER - 0.38, SHOULDER - 0.22, z, z + 0.55)
        box(bm, sx * (HW - 1.4) - 0.8, sx * (HW - 1.4) + 0.8, 0.12, 0.2, zr - 0.2, zr + 0.1)  # tail lamp bezel
    box(bm, -0.4, 0.4, 0.0, 0.2, zr - 0.16, zr + 0.06)  # rear badge plate
    if not car.get("tow") and not car.get("flat") and not os.environ.get("LITE"):
        panel_lines(car, bm)
    zw = car["screen"][0] + 0.15
    yw, ww = interp(top, zw + 0.2)
    if not os.environ.get("LITE"):
        box(bm, -ww + 0.3, -0.2, yw + 0.1, yw + 0.17, zw, zw + 0.12)  # wipers
        box(bm, 0.1, ww - 0.5, yw + 0.1, yw + 0.17, zw, zw + 0.12)
    box(bm, HW - 0.15, HW + 0.1, SHOULDER - 0.6, SHOULDER - 0.1, car["rear"][0] + 0.2, car["rear"][0] + 0.75)  # fuel flap
    if not car.get("rack") and not car.get("tow") and not car.get("flat") and "bed" not in car:
        ya, _ = interp(top, car["rear"][0])
        box(bm, -0.04 - 2.0, 0.04 - 2.0, ya + 0.1, ya + 1.5, car["rear"][0] + 0.2, car["rear"][0] + 0.28)  # antenna
    if car.get("scoop"):
        box(bm, -0.9, 0.9, 2.1, 2.45, -4.0, -2.4)
    if car.get("rack"):
        z0, z1 = car["screen"][1] + 0.6, car["rear"][0] - 0.2
        samples = (z0, (z0 + z1) / 2, z1)
        ytop = max(interp(top, z)[0] for z in samples)
        _, wtop = interp(top, (z0 + z1) / 2)
        for sx in (-1, 1):
            box(bm, sx * (wtop + 0.2) - 0.1, sx * (wtop + 0.2) + 0.1, ytop + 0.14, ytop + 0.26, z0, z1)
            for z in (z0 + 0.15, (z0 + z1) / 2, z1 - 0.15):
                yz, _ = interp(top, z)
                box(bm, sx * (wtop + 0.2) - 0.1, sx * (wtop + 0.2) + 0.1, yz - 0.05, ytop + 0.14, z - 0.06, z + 0.06)
        for z in samples:
            box(bm, -wtop - 0.3, wtop + 0.3, ytop + 0.15, ytop + 0.26, z - 0.08, z + 0.08)
    if car.get("blower"):  # exposed supercharger on the hood and chrome side pipes
        zb = car["screen"][0] - 1.1
        yb, _ = interp(top, zb)
        box(bm, -0.9, 0.9, yb, yb + 0.85, zb - 0.8, zb + 0.8)
        for sx in (-0.45, 0.45):
            cyl_z(bm, sx, yb + 1.0, 0.2, zb - 0.5, zb + 0.5, 8)
        for sx in (-1, 1):
            x0, x1 = (HW + 0.05, HW + 0.4) if sx > 0 else (-HW - 0.4, -HW - 0.05)
            box(bm, x0, x1, BELLY + 0.35, BELLY + 0.7, -2.4, 2.4)
    if car.get("cage"):  # roll cage over the seats
        zc0, zc1 = car["screen"][0] + 0.6, car["rear"][0] + 0.4
        ytop, wtop = interp(top, (zc0 + zc1) / 2)
        wc = wtop + 0.2
        h = car.get("cage_h", 2.4)
        for sx in (-1, 1):
            beam(bm, (sx * wc, ytop, zc0), (sx * (wc - 0.3), ytop + h, zc0 + 0.5), 0.12)
            beam(bm, (sx * wc, ytop, zc1), (sx * (wc - 0.3), ytop + h, zc1 - 0.2), 0.12)
            beam(bm, (sx * (wc - 0.3), ytop + h, zc0 + 0.5), (sx * (wc - 0.3), ytop + h, zc1 - 0.2), 0.12)
        for z in (zc0 + 0.5, zc1 - 0.2):
            beam(bm, (-(wc - 0.3), ytop + h, z), (wc - 0.3, ytop + h, z), 0.12)
        beam(bm, (-(wc - 0.3), ytop + h, (zc0 + zc1) / 2), (wc - 0.3, ytop + h, (zc0 + zc1) / 2), 0.1)
    if car.get("spare"):  # spare wheel on the tailgate and a snorkel up the right A-pillar
        zt = top[-1][0]
        cyl_z(bm, 0.0, top[-1][1] - 0.2, 1.35, zt, zt + 0.7, 14)
        zs = car["screen"][0]
        yroof, _ = interp(top, car["screen"][1])
        box(bm, HW - 0.3, HW - 0.05, 0.6, yroof + 0.15, zs - 0.3, zs - 0.1)
        box(bm, HW - 0.3, HW - 0.05, yroof - 0.05, yroof + 0.25, zs - 0.3, zs + 0.5)
    if car.get("winch"):  # heavy front bumper with a winch drum and fairlead
        zf = top[0][0]
        box(bm, -HW, HW, -0.5, 0.7, zf - 0.9, zf - 0.2)
        box(bm, -1.0, 1.0, 0.1, 0.9, zf - 1.3, zf - 0.9)
        box(bm, -0.4, 0.4, 0.2, 0.6, zf - 1.5, zf - 1.3)
        for sx in (-1, 1):
            box(bm, sx * HW - 0.12, sx * HW + 0.12, 0.7, 1.5, zf - 0.8, zf - 0.4)
    if car.get("bullbar"):
        zf = top[0][0]
        box(bm, -2.4, 2.4, -0.2, 0.0, zf - 0.7, zf - 0.5)
        for sx in (-2.0, 2.0):
            box(bm, sx - 0.1, sx + 0.1, -0.2, 1.2, zf - 0.7, zf - 0.5)
        box(bm, -2.1, 2.1, 1.1, 1.3, zf - 0.7, zf - 0.5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def beam(bm, a, b, r):
    """Square beam of half-width r between two game-frame points."""
    a, b = Vector(B(*a)), Vector(B(*b))
    d = (b - a).normalized()
    up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    u = d.cross(up).normalized() * r
    v = d.cross(u).normalized() * r
    ra = [bm.verts.new(a + u + v), bm.verts.new(a - u + v), bm.verts.new(a - u - v), bm.verts.new(a + u - v)]
    rb = [bm.verts.new(b + u + v), bm.verts.new(b - u + v), bm.verts.new(b - u - v), bm.verts.new(b + u - v)]
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new([ra[i], ra[j], rb[j], rb[i]])
    bm.faces.new(ra[::-1])
    bm.faces.new(rb)


def boom(car):
    """Tow truck boom and A-frame (own part, so it can be yellow), or flatbed stake posts."""
    bm = bmesh.new()
    top = car["top"]
    zt = top[-1][0]
    zc = car["rear"][1]
    if car.get("tow"):
        for s in (-1, 1):
            beam(bm, (s * 2.4, 1.6, zc + 0.9), (s * 0.5, 4.8, zc + 0.5), 0.24)
        beam(bm, (0, 4.8, zc + 0.5), (0, 3.7, zt + 1.7), 0.3)
        beam(bm, (-0.5, 4.8, zc + 0.5), (0.5, 4.8, zc + 0.5), 0.3)
        box(bm, -0.45, 0.45, 3.2, 3.8, zt + 1.5, zt + 2.0)  # hook block
    if car.get("flat"):
        for s in (-1, 1):
            for z in (zc + 0.8, zc + 3.2, zt - 0.6):
                box(bm, s * (HW - 0.3) - 0.15, s * (HW - 0.3) + 0.15, 1.6, 2.9, z - 0.15, z + 0.15)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def deck_trim(car, bm):
    """Rails, headboard and bumper for work trucks (added to the dark trim part)."""
    top = car["top"]
    zt = top[-1][0]
    zc = car["rear"][1]
    rail_y0, rail_y1 = (2.55, 2.85) if car.get("wrecker") else (1.55, 2.1)
    rail_x = HW - 0.75 if car.get("wrecker") else HW - 0.35
    for s in (-1, 1):
        box(bm, s * rail_x - 0.12, s * rail_x + 0.12, rail_y0, rail_y1, zc + 0.4, zt - (0.1 if car.get("wrecker") else 0.0))
    box(bm, -HW + 0.4, HW - 0.4, 1.55, 3.4, zc + 0.35, zc + 0.75)  # headboard
    box(bm, -HW + 0.4, HW - 0.4, 1.55, 2.0, zt - 0.2, zt + 0.05)  # tail board


def stripe(car):
    """Two racing stripes (or one two-tone band) over the roof line: its own part, so it takes any colour."""
    bm = bmesh.new()
    top = car["top"]
    zs = [z for z, y, w in top]
    for cx in ((-0.55, 0.55) if car.get("stripe") and not car.get("fins") else (0.0,)):
        zz = zs[0] + 0.5
        step = 0.5
        while zz < zs[-1] - 0.5:
            y0, w0 = interp(top, zz)
            y1, w1 = interp(top, zz + step)
            hw = 0.22 if not car.get("fins") else 0.0
            if hw:
                bm_quad = [bm.verts.new(B(cx - hw, y0 + 0.06, zz)), bm.verts.new(B(cx + hw, y0 + 0.06, zz)), bm.verts.new(B(cx + hw, y1 + 0.06, zz + step)), bm.verts.new(B(cx - hw, y1 + 0.06, zz + step))]
                f = bm.faces.new(bm_quad)
                f.normal_update()
                if f.normal.z < 0:
                    f.normal_flip()
            zz += step
    if car.get("fins") and car.get("stripe"):
        # a chrome-style side band along the doors
        for sx in (-1, 1):
            x = HW + 0.07
            x0, x1 = (x, x + 0.04) if sx > 0 else (-x - 0.04, -x)
            box(bm, x0, x1, 0.25, 0.55, -2.3, 2.3)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def interior(car):
    """Dash, steering wheel and seats, seen through the glass. One dark part."""
    bm = bmesh.new()
    top = car["top"]
    zs = car["screen"][1]
    zr = car["rear"][0]
    hw = HW - 0.9
    box(bm, -hw, hw, -0.2, 1.0, zs - 1.0, zs + 0.15)  # dash
    for s in (-1, 1):
        x = s * 1.5
        box(bm, x - 0.7, x + 0.7, -0.3, 0.3, zs + 0.5, zs + 1.9)  # front seat base
        box(bm, x - 0.7, x + 0.7, 0.3, 1.9, zs + 1.7, zs + 2.1)  # backrest
        box(bm, x - 0.35, x + 0.35, 1.9, 2.3, zs + 1.75, zs + 2.05)  # headrest
    box(bm, -0.18, 0.18, 0.15, 0.95, zs + 0.15, zs + 0.3)  # steering column
    box(bm, -1.9, -0.9, 0.85, 1.05, zs + 0.0, zs + 0.2)  # wheel rim (driver side is left)
    if zr - zs > 3.2:  # rear bench when there is room
        zb = zs + 3.6
        box(bm, -hw + 0.3, hw - 0.3, -0.3, 0.3, zb, zb + 1.4)
        box(bm, -hw + 0.3, hw - 0.3, 0.3, 1.8, zb + 1.2, zb + 1.6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def cyl_z(bm, x, y, r, z0, z1, n=10):
    """Prism along the Z (length) axis in the game frame: round lamps, spare tyres."""
    lo = [bm.verts.new(B(x + r * math.cos(i * 6.2832 / n), y + r * math.sin(i * 6.2832 / n), z0)) for i in range(n)]
    hi = [bm.verts.new(B(x + r * math.cos(i * 6.2832 / n), y + r * math.sin(i * 6.2832 / n), z1)) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
    bm.faces.new(lo[::-1])
    bm.faces.new(hi)


def beacon(car):
    """Amber warning light bar on the cab roof (or roll cage top): a bar with a dome at each end."""
    bm = bmesh.new()
    top = car["top"]
    if car.get("cage"):
        zc0, zc1 = car["screen"][0] + 0.6, car["rear"][0] + 0.4
        ytop, _ = interp(top, (zc0 + zc1) / 2)
        y = ytop + car.get("cage_h", 2.4)
        zc = zc1 - 0.2
    else:
        y = max(p[1] for p in top)  # the spec is smoothed by now, so find the roof by height, not by index
        flat = [p[0] for p in top if p[1] >= y - 0.05]
        zc = sum(flat) / len(flat)
    box(bm, -1.7, 1.7, y + 0.05, y + 0.32, zc - 0.35, zc + 0.35)
    for sx in (-1, 1):
        cyl_z(bm, sx * 1.55, y + 0.5, 0.33, zc - 0.3, zc + 0.3, 10)
    cyl_z(bm, 0.0, y + 0.55, 0.38, zc - 0.32, zc + 0.32, 10)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def lamps(car, front):
    bm = bmesh.new()
    zf, zr = car["top"][0][0], car["top"][-1][0]
    for s in (-1, 1):
        if front and car.get("lamp") == "round":
            cyl_z(bm, s * (HW - 1.3), 0.55, 0.42, zf - 0.12, zf + 0.15, 10)
        elif front:  # wider lamp plus a thin daytime strip running toward the grille
            x0 = s * (HW - 1.4)
            box(bm, x0 - 0.85, x0 + 0.85, 0.3, 0.8, zf - 0.08, zf + 0.2)
            inner = x0 - s * 0.85
            box(bm, min(inner, inner - s * 1.1), max(inner, inner - s * 1.1), 0.14, 0.3, zf - 0.06, zf + 0.2)
        else:
            box(bm, s * (HW - 1.4) - 0.8, s * (HW - 1.4) + 0.8, 0.35, 0.8, zr - 0.2, zr + 0.08)
    if front and car.get("lightbar"):
        if car.get("cage"):
            zc0, zc1 = car["screen"][0] + 0.6, car["rear"][0] + 0.4
            ytop, _ = interp(car["top"], (zc0 + zc1) / 2)
            zl = zc0 + 0.5
            yroof = ytop + car.get("cage_h", 2.4)
        else:
            zl = car["screen"][1] + 0.4
            yroof, _ = interp(car["top"], zl)
        for k in range(5):
            cyl_z(bm, -1.4 + k * 0.7, yroof + 0.3, 0.28, zl - 0.35, zl + 0.05, 8)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def _face_is_degenerate(face, area_eps=1e-8):
    if not face.is_valid or len(face.verts) < 3 or face.calc_area() < area_eps:
        return True
    # Check at OBJ %.6f precision so bevel/boolean slivers cannot collapse to zero area on export.
    pts = [(round(v.co.x, 6), round(v.co.y, 6), round(v.co.z, 6)) for v in face.verts]
    ax, ay, az = pts[0]
    q_area = 0.0
    for k in range(1, len(pts) - 1):
        bx, by, bz = pts[k]
        cx, cy, cz = pts[k + 1]
        ux, uy, uz = bx - ax, by - ay, bz - az
        vx, vy, vz = cx - ax, cy - ay, cz - az
        q_area += 0.5 * math.sqrt(
            (uy * vz - uz * vy) ** 2 + (uz * vx - ux * vz) ** 2 + (ux * vy - uy * vx) ** 2
        )
    return q_area < area_eps


def clean_bmesh(bm, merge_dist=1e-4, area_eps=1e-8, triangulate=True, recalc_normals=True):
    """Deterministically merge duplicate verts, dissolve degenerate edges/faces, drop zero-area faces & loose geometry."""
    verts_before = len(bm.verts)
    faces_before = len(bm.faces)
    if not verts_before or not faces_before:
        return {
            "verts_before": verts_before,
            "verts_after": verts_before,
            "faces_before": faces_before,
            "faces_after": faces_before,
        }

    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=merge_dist)
    bmesh.ops.dissolve_degenerate(bm, edges=list(bm.edges), dist=merge_dist)

    bad_faces = [f for f in bm.faces if _face_is_degenerate(f, area_eps=area_eps)]
    if bad_faces:
        bmesh.ops.delete(bm, geom=bad_faces, context="FACES")

    if triangulate and len(bm.faces):
        bmesh.ops.triangulate(bm, faces=list(bm.faces))
        bad_tris = [f for f in bm.faces if _face_is_degenerate(f, area_eps=area_eps)]
        if bad_tris:
            bmesh.ops.delete(bm, geom=bad_tris, context="FACES")

    loose_edges = [e for e in bm.edges if not e.link_faces]
    if loose_edges:
        bmesh.ops.delete(bm, geom=loose_edges, context="EDGES")
    loose_verts = [v for v in bm.verts if not v.link_faces]
    if loose_verts:
        bmesh.ops.delete(bm, geom=loose_verts, context="VERTS")

    if recalc_normals and len(bm.faces):
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))

    return {
        "verts_before": verts_before,
        "verts_after": len(bm.verts),
        "faces_before": faces_before,
        "faces_after": len(bm.faces),
    }


def _bm_to_mesh_keep_mats(bm, mesh):
    """Copy BMesh geometry into a Blender Mesh while preserving non-null material slots."""
    saved_mats = [m for m in mesh.materials if m is not None]
    bm.to_mesh(mesh)
    mesh.update()
    if saved_mats and not any(m is not None for m in mesh.materials):
        mesh.materials.clear()
        for mat in saved_mats:
            mesh.materials.append(mat)


def clean_mesh(obj, merge_dist=1e-4, area_eps=1e-8, triangulate=True, recalc_normals=True, smooth=False):
    """Run clean_bmesh in-place on a Blender mesh object and optionally reapply angle-based smooth shading."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    stats = clean_bmesh(
        bm,
        merge_dist=merge_dist,
        area_eps=area_eps,
        triangulate=triangulate,
        recalc_normals=recalc_normals,
    )
    _bm_to_mesh_keep_mats(bm, obj.data)
    bm.free()
    if smooth:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
        obj.select_set(False)
    return stats


def finish(obj, bevel=0.0, smooth=False, recalc_normals=True):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    if bevel:
        mod = obj.modifiers.new("b", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(30)
        bpy.ops.object.modifier_apply(modifier="b")
    tri = obj.modifiers.new("t", "TRIANGULATE")
    bpy.ops.object.modifier_apply(modifier="t")
    obj.select_set(False)
    clean_mesh(obj, recalc_normals=recalc_normals, smooth=smooth)


def material(name, rgb, rough=0.55, metal=0.0, alpha=1.0, emit=0.0):
    mat = bpy.data.materials.new(name)
    if getattr(mat, "node_tree", None) is None:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit:
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    return mat


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


TALL_BODIES = {"Van", "Trail", "Crawler", "UTV", "DuneBuggy", "BoxTruck", "RecoveryBuggy", "HeavyWrecker", "RollbackWrecker", "DumpTruck"}  # keep their height; everything else gets a lower cabin


MIN_ROOF = 3.45  # a seated player's head tops out about 3.0 above the chassis centre when the seat is at SEAT_Y; keep the roof above it
OPEN_CARS = {"Roadster", "DuneBuggy", "UTV", "RecoveryBuggy"}  # no roof to bump into


def fitted(name, car):
    """The spec as it is really built: road cars longer and lower, closed cabins tall enough for a seated player."""
    if (os.environ.get("NARROW") or os.environ.get("GAMEWIDE")) and car.get("nt"):
        car = stretch(car, car.get("len", 1.25) * 1.1)  # road cars: longer overhangs, closer to real proportions (wheelbase stays 8)
        if name not in TALL_BODIES:
            car = dict(car, top=[(z, 2.6 + (y - 2.6) * 0.9 if y > 2.6 else y, w) for z, y, w in car["top"]])  # lower, sleeker cabin
    if name not in OPEN_CARS:
        ymax = max(y for _, y, _ in car["top"])
        car = dict(car, top=[(z, max(y, MIN_ROOF) if y >= 0.92 * ymax else y, w) for z, y, w in car["top"]])  # only the flat roof, not hood or deck points
    return car


def seat_z(name, car):
    """Where the driver sits (game z, front is negative): the middle of the flat roof, so the head is under it."""
    if name in OPEN_CARS:
        return -0.5
    if name == "BoxTruck":
        return -1.6  # the cab, not the box behind it
    top = fitted(name, car)["top"]
    ymax = max(y for _, y, _ in top)
    flat = [z for z, y, _ in top if y >= 0.9 * ymax]  # the roof: every point near the top
    lo, hi = min(flat), max(flat)
    z = min((lo + hi) / 2, 0.2)  # head about 0.8 each way: stay inside the flat roof if it is long enough
    if hi - lo >= 1.6:
        z = max(lo + 0.8, min(hi - 0.8, z))
    else:
        z = (lo + hi) / 2
    return round(z, 2)


TWO_TONE = {"Hatchback", "Wagon", "Sedan", "RallyWagon", "Lowrider", "Trail", "Coupe", "Cruiser"}  # roof panel is its own part (Roof)


def ensure_uv_and_materials(obj, mat=None):
    """Guarantee a valid [0, 1] box-projected UV layer and populated material slot without view3d operators."""
    mesh = obj.data
    if not mesh.uv_layers:
        bm = bmesh.new()
        bm.from_mesh(mesh)
        uv_layer = bm.loops.layers.uv.new("UVMap")
        mins = [min((v.co[i] for v in bm.verts), default=0.0) for i in range(3)]
        maxs = [max((v.co[i] for v in bm.verts), default=1.0) for i in range(3)]
        spans = [max(maxs[i] - mins[i], 1e-4) for i in range(3)]
        for face in bm.faces:
            nx, ny, nz = abs(face.normal.x), abs(face.normal.y), abs(face.normal.z)
            for loop in face.loops:
                co = loop.vert.co
                u_norm = [(co[i] - mins[i]) / spans[i] for i in range(3)]
                if nz >= nx and nz >= ny:
                    loop[uv_layer].uv = (u_norm[0], u_norm[1])
                elif nx >= ny:
                    loop[uv_layer].uv = (u_norm[1], u_norm[2])
                else:
                    loop[uv_layer].uv = (u_norm[0], u_norm[2])
        _bm_to_mesh_keep_mats(bm, mesh)
        bm.free()
    if mat is not None and (len(mesh.materials) == 0 or any(m is None for m in mesh.materials)):
        mesh.materials.clear()
        mesh.materials.append(mat)
    elif mat is not None and mat.name not in [m.name for m in mesh.materials if m is not None]:
        mesh.materials.append(mat)
    return {
        "name": obj.name,
        "uv_layers": len(mesh.uv_layers),
        "mat_slots": len(mesh.materials),
        "empty_mats": sum(1 for m in mesh.materials if m is None),
        "tris": len(mesh.polygons),
    }


def split_roof(body_obj, name):
    """Moves the upward-facing faces near the top of the body into a new Roof object (a two-tone roof)."""
    top = max(v.co.z for v in body_obj.data.vertices)
    bm = bmesh.new()
    bm.from_mesh(body_obj.data)
    bm.faces.ensure_lookup_table()
    roof_faces = [f for f in bm.faces if f.normal.z > 0.6 and f.calc_center_median().z > top - 0.3]
    if not roof_faces:
        bm.free()
        return None
    keep = bmesh.new()
    keep.from_mesh(body_obj.data)
    keep.faces.ensure_lookup_table()
    idx = {f.index for f in roof_faces}
    bmesh.ops.delete(keep, geom=[f for f in keep.faces if f.index in idx], context="FACES")  # body without the roof
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in idx], context="FACES")  # roof alone
    clean_bmesh(keep, recalc_normals=False)
    clean_bmesh(bm, recalc_normals=False)
    _bm_to_mesh_keep_mats(keep, body_obj.data)
    keep.free()
    roof = new_obj(f"{name}_Roof", bm)
    roof_mat = material("roof", (0.9, 0.88, 0.8), 0.45, 0.1)
    roof.data.materials.append(roof_mat)
    ensure_uv_and_materials(roof, roof_mat)
    ensure_uv_and_materials(body_obj)
    return roof


def build_car(name, car, clear=True):
    if clear:
        reset()
    set_track(car.get("nt", 3.9) if os.environ.get("NARROW") else 3.9)
    car = fitted(name, car)
    if not os.environ.get("NOSMOOTH"):
        car = dict(car, top=chaikin(car["top"]))
    parts = {
        "Body": (body_shell(car), 0.3, material("paint", car["color"], 0.3, 0.25)),
        "Glass": (glass(car), 0, material("glass", (0.05, 0.1, 0.16), 0.04, 0.6)),
        "Trim": (trim(car), 0 if os.environ.get("LITE") else 0.05, material("trim", (0.07, 0.07, 0.08), 0.8)),
        **({} if os.environ.get("LITE") else {"Interior": (interior(car), 0, material("interior", (0.12, 0.11, 0.1), 0.9))}),
        **({"Boom": (boom(car), 0.03, material("boom", (0.95, 0.72, 0.08), 0.45, 0.2))} if car.get("tow") or car.get("flat") else {}),
        **({"Beacon": (beacon(car), 0, material("beacon", (1.0, 0.62, 0.05), 0.3, 0, 1.0, 3.0))} if car.get("tow") or car.get("beacon") else {}),
        **({"Stripe": (stripe(car), 0, material("stripe", car["stripe"], 0.35, 0.1))} if car.get("stripe") else {}),
        "LampF": (lamps(car, True), 0, material("lampf", (1.0, 0.92, 0.6), 0.3, 0, 1.0, 3.0)),
        "LampR": (lamps(car, False), 0, material("lampr", (0.9, 0.05, 0.05), 0.3, 0, 1.0, 2.0)),
    }
    objs = {}
    for key, (bm, bevel, mat) in parts.items():
        obj = new_obj(f"{name}_{key}", bm)
        obj.data.materials.append(mat)
        if key == "Body":
            cut_arches(obj)
        finish(obj, bevel, smooth=key in ("Body", "Trim"), recalc_normals=key not in ("Glass", "Stripe"))
        if key == "Body" and ("bed" in car or car.get("wrecker") or car.get("fins") or car.get("spoiler") == "wing"):
            extra = new_obj(f"{name}_bed", bed_walls(car) if ("bed" in car or car.get("wrecker")) else tail_fins(car))
            extra.data.materials.append(mat)
            finish(extra, 0.06)
            bpy.ops.object.select_all(action="DESELECT")
            extra.select_set(True)
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.join()
            clean_mesh(obj, smooth=True)
        ensure_uv_and_materials(obj, mat)
        objs[key] = obj
    if name in TWO_TONE and "Body" in objs and not os.environ.get("NOTWOTONE"):
        roof = split_roof(objs["Body"], name)
        if roof:
            objs["Roof"] = roof
    return objs


def tri_count(obj):
    return len(obj.data.polygons)


def verify_uv_bounds(obj, label):
    """Verify ensure_uv_and_materials populated a valid [0, 1] UV layer and non-empty material slots."""
    meta = ensure_uv_and_materials(obj)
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


EXPORT_UV = False  # Base kits emit untextured Part.Color MeshPart OBJs (0 vt bloat); lod_budget.py exports vt=True for LODs.


def export(objs, outdir, name):
    total = 0
    for key, obj in objs.items():
        verify_uv_bounds(obj, f"{name}_{key}")
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.ops.wm.obj_export(filepath=os.path.join(outdir, f"{name}_{key}.obj"), export_selected_objects=True,
                              forward_axis="NEGATIVE_Z", up_axis="Y", export_materials=False, export_uv=EXPORT_UV)
        total += tri_count(obj)
    return total


def preview(name, outdir, objs, angle="front"):
    scene = bpy.context.scene
    # wheels and ground for scale (preview only: the game builds its own wheels)
    wheel_mat = material("tyre", (0.03, 0.03, 0.035), 0.9)
    hub_mat = material("hub", (0.55, 0.55, 0.6), 0.3, 0.8)
    for sx in (-1, 1):
        for zc in (-4, 4):
            bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=1.5, depth=1.0, location=B(sx * TRACK, -1.0, zc), rotation=(0, math.radians(90), 0))
            bpy.context.object.data.materials.append(wheel_mat)
            bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.8, depth=1.04, location=B(sx * TRACK, -1.0, zc), rotation=(0, math.radians(90), 0))
            bpy.context.object.data.materials.append(hub_mat)
    bpy.ops.mesh.primitive_plane_add(size=80, location=B(0, -2.5, 0))
    bpy.context.object.data.materials.append(material("ground", (0.25, 0.22, 0.2), 0.95))
    world = bpy.data.worlds.new("w")
    scene.world = world
    if getattr(world, "node_tree", None) is None:
        world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.95, 0.72, 0.5, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 4.5
    sun_obj = bpy.data.objects.new("sun", sun)
    sun_obj.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
    scene.collection.objects.link(sun_obj)
    cam = bpy.data.cameras.new("c")
    cam.lens = 38
    cam_obj = bpy.data.objects.new("c", cam)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    pts = [obj.matrix_world @ Vector(corner) for obj in objs.values() for corner in obj.bound_box]
    bb_min = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    bb_max = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    center = (bb_min + bb_max) * 0.5
    radius = max((bb_max - bb_min).length * 0.5, 4.0)
    vfov = 2.0 * math.atan((cam.sensor_width * 0.5 * 9.0 / 16.0) / cam.lens)
    dist = radius / math.tan(vfov * 0.5) * 0.82
    dirs = {
        "front": Vector((0.72, 0.60, 0.36)).normalized(),
        "rear": Vector((-0.72, -0.60, 0.34)).normalized(),
        "side": Vector((1.0, 0.0, 0.14)).normalized(),
    }
    cam_obj.location = center + dirs[angle] * dist
    look = (center - cam_obj.location).to_track_quat("-Z", "Y")
    cam_obj.rotation_euler = look.to_euler()
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.device = "CPU"
    scene.render.resolution_x, scene.render.resolution_y = 960, 540
    scene.render.filepath = os.path.join(outdir, f"{name}_{angle}.png")
    bpy.ops.render.render(write_still=True)


ANGLES = ("front", "rear", "side")


def main():
    if bpy is None:
        raise RuntimeError("car_kit.py requires Blender (blender --background --python tools/art/car_kit.py -- OUTDIR [car ...]) or the bpy package")
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    outdir = argv[0] if len(argv) > 0 else "."
    names = argv[1:] or list(CARS)
    os.makedirs(outdir, exist_ok=True)
    for name in names:
        objs = build_car(name, CARS[name])
        tris = export(objs, outdir, name)
        print(name, "triangles", tris)
        if not os.environ.get("NOPREVIEW"):
            for angle in ANGLES:
                if angle != "front":
                    objs = build_car(name, CARS[name])
                preview(name, outdir, objs, angle)


if __name__ == "__main__":
    main()
