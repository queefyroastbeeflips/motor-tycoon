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


def part(name, bm, bevel, rgb, rough=0.5, metal=0.0, smooth=False, recalc_normals=True):
    obj = ck.new_obj(name, bm)
    mat = ck.material(name, rgb, rough, metal)
    obj.data.materials.append(mat)
    ck.finish(obj, bevel, smooth=smooth, recalc_normals=recalc_normals)
    ck.ensure_uv_and_materials(obj, mat)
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


def obj_of(name, bm, rgb, rough=0.6, metal=0.0, bevel=0.04, smooth=False, recalc_normals=True):
    return part(name, bm, bevel, rgb, rough, metal, smooth, recalc_normals=recalc_normals)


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


def pass_rig_tire():
    """Heavy-duty Season 1 Dustbowl Pass Rig desert/all-terrain tire (radius ~1.75, width ~1.25).
    Alternating deep sidewall/crown desert tread blocks, inset 6-lug beadlock ring, hub bolts, and valve boss.
    Axis X (outer hero face at -X, matching wheel()), centered on (0, 0, 0).
    """
    bm = bmesh.new()
    n = 24

    # Tire carcass: rounded sidewall bulge (width 1.25: x in [-0.625, +0.625]) and crowned off-road profile
    carcass_prof = [
        (-0.54, 0.94),
        (-0.625, 1.22),
        (-0.48, 1.56),
        (0.48, 1.56),
        (0.625, 1.22),
        (0.54, 0.94),
    ]
    loft(bm, [ring_x(bm, x, r, n) for x, r in carcass_prof], close_ends=False)

    # 24 chunky alternating deep sidewall/crown desert tread blocks (12 outer -X, 12 staggered inner +X)
    da_base = math.radians(7.2)
    da_top = math.radians(5.6)
    for side in (-1, 1):
        phase = 0.0 if side < 0 else math.radians(15.0)
        for k in range(12):
            a0 = k * (2.0 * math.pi / 12.0) + phase
            # 3 stations along the lug: sidewall bite -> shoulder corner -> interlocking crown tip
            stations = [
                (side * 0.59, 1.32, 1.48, a0),
                (side * 0.48, 1.49, 1.72, a0 + side * 0.07),
                (-side * 0.06, 1.52, 1.75, a0 - side * 0.05),
            ]
            sec_verts = []
            for x_st, r_in, r_out, ang in stations:
                pts = (
                    (r_in, ang - da_base),
                    (r_in, ang + da_base),
                    (r_out, ang + da_top),
                    (r_out, ang - da_top),
                )
                sec_verts.append([bm.verts.new(ck.B(x_st, r * math.cos(t), r * math.sin(t))) for r, t in pts])
            # Side & outer faces along the 2 lug segments (inner face buried inside carcass)
            for s0, s1 in zip(sec_verts, sec_verts[1:]):
                for idx in ((1, 2), (2, 3), (3, 0)):
                    i0, i1 = idx
                    bm.faces.new([s0[i0], s0[i1], s1[i1], s1[i0]])
            # End caps
            bm.faces.new(sec_verts[0][::-1])
            bm.faces.new(sec_verts[-1])

    # Inset 6-lug beadlock ring & deep-dish barrel (-X outer face to +X inner bead)
    rim_prof = [
        (-0.48, 0.96),
        (-0.58, 0.96),
        (-0.58, 0.78),
        (-0.34, 0.74),
        (0.54, 0.78),
        (0.54, 0.94),
    ]
    loft(bm, [ring_x(bm, x, r, n) for x, r in rim_prof], close_ends=False)

    # 6 heavy inset spokes connecting the hub (-0.34..-0.42) to the barrel wall
    for k in range(6):
        a = k * (2.0 * math.pi / 6.0)
        cx, cy = math.cos(a), math.sin(a)
        px, py = -math.sin(a), math.cos(a)
        pts = [(0.31, 0.13), (0.76, 0.16), (0.76, -0.16), (0.31, -0.13)]
        back = [bm.verts.new(ck.B(-0.30, r * cx + w * px, r * cy + w * py)) for r, w in pts]
        front = [bm.verts.new(ck.B(-0.41, r * cx + w * px * 0.86, r * cy + w * py * 0.86)) for r, w in pts]
        for idx in ((0, 1), (1, 2), (2, 3), (3, 0)):
            i0, i1 = idx
            bm.faces.new([back[i0], back[i1], front[i1], front[i0]])
        bm.faces.new(front)

    # Backing web plate closing the wheel center (-X and +X faces)
    bm.faces.new(ring_x(bm, -0.30, 0.75, 12))
    bm.faces.new(ring_x(bm, 0.24, 0.76, 12)[::-1])

    # Center hub boss & dust cap
    hub_lo = ring_x(bm, -0.30, 0.37, 12)
    hub_hi = ring_x(bm, -0.43, 0.33, 12)
    loft(bm, [hub_lo, hub_hi], close_ends=False)
    bm.faces.new(hub_hi)
    cap_lo = ring_x(bm, -0.43, 0.16, 8)
    cap_hi = ring_x(bm, -0.50, 0.13, 8)
    loft(bm, [cap_lo, cap_hi], close_ends=False)
    bm.faces.new(cap_hi)

    # 6 hex hub lug bolts around the center hub
    for k in range(6):
        a = k * (2.0 * math.pi / 6.0)
        cyl_x(bm, -0.41, 0.25 * math.cos(a), 0.25 * math.sin(a), 0.045, 0.075, n=6)

    # 6 beadlock lug bosses/bolts on the beadlock ring face (aligned between spokes)
    for k in range(6):
        a = k * (2.0 * math.pi / 6.0) + math.radians(30.0)
        cyl_x(bm, -0.575, 0.87 * math.cos(a), 0.87 * math.sin(a), 0.042, 0.04, n=4)

    # Valve boss & stem tucked inside the beadlock lip at 30 deg
    va = math.radians(30.0)
    vy, vz = 0.68 * math.cos(va), 0.68 * math.sin(va)
    cyl_x(bm, -0.33, vy, vz, 0.055, 0.08, n=6)
    cyl_x(bm, -0.41, vy, vz, 0.030, 0.12, n=6)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return part("PassRigTire", bm, 0.0, (0.06, 0.06, 0.07), 0.85, 0.05, smooth=True)


def cyl_x(bm, x, y, z, r, h, n=6):
    lo = [bm.verts.new(ck.B(x, y + r * math.cos(i * 6.2832 / n), z + r * math.sin(i * 6.2832 / n))) for i in range(n)]
    hi = [bm.verts.new(ck.B(x - h, y + r * math.cos(i * 6.2832 / n), z + r * math.sin(i * 6.2832 / n))) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
    bm.faces.new(hi)


def main(out, only=None):
    os.makedirs(out, exist_ok=True)
    only_set = {only} if isinstance(only, str) else (set(only) if only else None)
    total = 0
    for name, fn in (
        ("Door", door),
        ("Hood", hood),
        ("Engine", engine),
        ("Seat", seat),
        ("GlassPane", pane),
        ("PassRigTire", pass_rig_tire),
    ):
        if only_set is not None and name not in only_set:
            continue
        ck.reset()
        obj = fn()
        verify_uv_bounds(obj, f"part_{name}")
        total += ck.export({name: obj}, out, "part")
    wheel_parts = ("Tyre", "Rim", "Brake")
    if only_set is None or "Wheel" in only_set or any(p in only_set for p in wheel_parts):
        ck.reset()
        tyre, rim, disc = wheel()
        export_map = {
            k: v
            for k, v in (("Tyre", tyre), ("Rim", rim), ("Brake", disc))
            if only_set is None or "Wheel" in only_set or k in only_set
        }
        for sub_name, sub_obj in export_map.items():
            verify_uv_bounds(sub_obj, f"part_{sub_name}")
        total += ck.export(export_map, out, "part")
    print("part triangles", total)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    out = None
    only = []
    i = 0
    while i < len(args):
        a = args[i]
        if a == "--only" and i + 1 < len(args):
            only.extend(s.strip() for s in args[i + 1].split(",") if s.strip())
            i += 2
        elif a.startswith("--only="):
            only.extend(s.strip() for s in a.split("=", 1)[1].split(",") if s.strip())
            i += 1
        elif out is None and not a.startswith("-"):
            out = a
            i += 1
        else:
            only.extend(s.strip() for s in a.split(",") if s.strip())
            i += 1
    main(out or "parts_out", only or None)
