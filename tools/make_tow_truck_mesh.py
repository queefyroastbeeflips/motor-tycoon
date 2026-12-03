#!/usr/bin/env python3
"""Procedural low-poly Tow Truck body for Motor Tycoon (planner, own work, no third-party assets).

Usage: python3 tools/make_tow_truck_mesh.py OUTDIR
Writes TT_Body.obj, TT_Deck.obj, TT_Trim.obj, TT_Glass.obj and preview PNGs.

Coordinates are studs, origin = centre of the Chassis part (6 wide x 1 high x 12 long), front is -Z, up is +Y,
the same frame VehicleService builds in (base = ground + WHEEL_RADIUS + 1). Wheels, seat and hinges stay code-built.
Body parts are untextured so Part.Color from Paint.luau works on them.
"""
import math
import os
import sys

import numpy as np


def quad(vs, fs, a, b, c, d):
    """Flat quad with its own four vertices so shading stays crisp. Wound counter-clockwise seen from outside."""
    base = len(vs)
    vs.extend([a, b, c, d])
    fs.append((base, base + 1, base + 2))
    fs.append((base, base + 2, base + 3))


def hexa(vs, fs, p):
    """Hexahedron from 8 corners: p[0..3] bottom (front-left, front-right, back-right, back-left seen from above
    with front = -Z), p[4..7] the same corners on top. Handles tapered boxes."""
    quad(vs, fs, p[0], p[1], p[2], p[3])  # bottom (normal down)
    quad(vs, fs, p[7], p[6], p[5], p[4])  # top
    quad(vs, fs, p[0], p[4], p[5], p[1])  # front
    quad(vs, fs, p[2], p[6], p[7], p[3])  # back
    quad(vs, fs, p[3], p[7], p[4], p[0])  # left
    quad(vs, fs, p[1], p[5], p[6], p[2])  # right


def box(vs, fs, x0, x1, y0, y1, z0, z1):
    # corner order: bottom z0 side first (front, -Z) then z1 (back), left (x0) then right (x1) ... see hexa
    # bottom ring seen from above, counter-clockwise from below: FL, FR, BR, BL
    p = [
        (x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1),
        (x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1),
    ]
    hexa(vs, fs, p)


def taper(vs, fs, x0, x1, y0, y1, z0, z1, top_in=0.0, front_drop=0.0, back_drop=0.0, top_front_in=0.0, top_back_in=0.0):
    """Box whose top is narrower (top_in each side) and whose top front/back edges can drop or move in."""
    p = [
        (x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1),
        (x0 + top_in, y1 - front_drop, z0 + top_front_in), (x1 - top_in, y1 - front_drop, z0 + top_front_in),
        (x1 - top_in, y1 - back_drop, z1 - top_back_in), (x0 + top_in, y1 - back_drop, z1 - top_back_in),
    ]
    hexa(vs, fs, p)


def beam(vs, fs, a, b, w):
    """Square beam of half-width w from point a to point b (used for the boom and chain)."""
    a = np.array(a, float)
    b = np.array(b, float)
    d = b - a
    d /= np.linalg.norm(d)
    up = np.array([0, 1.0, 0]) if abs(d[1]) < 0.9 else np.array([1.0, 0, 0])
    r = np.cross(d, up)
    r /= np.linalg.norm(r)
    u = np.cross(r, d)
    ring = lambda c: [c - r * w - u * w, c + r * w - u * w, c + r * w + u * w, c - r * w + u * w]
    ra, rb = ring(a), ring(b)
    for i in range(4):
        j = (i + 1) % 4
        quad(vs, fs, tuple(ra[i]), tuple(ra[j]), tuple(rb[j]), tuple(rb[i]))
    quad(vs, fs, tuple(ra[3]), tuple(ra[2]), tuple(ra[1]), tuple(ra[0]))
    quad(vs, fs, tuple(rb[0]), tuple(rb[1]), tuple(rb[2]), tuple(rb[3]))


def mirror_x(build):
    """Run build(sign) for both sides."""
    for s in (-1, 1):
        build(s)


def make_body():
    vs, fs = [], []
    # Hood: slopes down at the front. Hood sits on the chassis top (y 0.5).
    taper(vs, fs, -2.9, 2.9, 0.5, 2.1, -6.0, -3.5, top_in=0.15, front_drop=0.35)
    # Cab: tapered roof, slight rake.
    taper(vs, fs, -2.9, 2.9, 0.5, 4.1, -3.5, -0.5, top_in=0.35, top_front_in=0.35, top_back_in=0.15)
    # Fender flares over each wheel (wheel centres at z -4 and +4, x +/-3.9, top at y 0.5).
    for s in (-1, 1):
        for zc in (-4.0, 4.0):
            x0, x1 = (2.9, 4.7) if s > 0 else (-4.7, -2.9)
            taper(vs, fs, x0, x1, 0.5, 1.3, zc - 1.9, zc + 1.9, top_in=0.15)
    return vs, fs


def make_glass():
    vs, fs = [], []
    # Windscreen (raked), side windows, rear window: thin slabs just proud of the cab skin.
    taper(vs, fs, -2.4, 2.4, 2.2, 3.7, -3.62, -3.38, top_in=0.0, top_front_in=0.0)
    for s in (-1, 1):
        x0, x1 = (2.86, 3.0) if s > 0 else (-3.0, -2.86)
        box(vs, fs, x0, x1, 2.3, 3.6, -3.1, -0.9)
    box(vs, fs, -2.2, 2.2, 2.4, 3.5, -0.52, -0.4)
    return vs, fs


def make_deck():
    vs, fs = [], []
    # Flat deck behind the cab with low side rails, a headboard behind the cab and a tail board.
    box(vs, fs, -2.9, 2.9, 0.5, 0.9, -0.4, 6.0)
    for s in (-1, 1):
        x0, x1 = (2.65, 2.95) if s > 0 else (-2.95, -2.65)
        box(vs, fs, x0, x1, 0.9, 1.7, 0.0, 6.0)
    box(vs, fs, -2.9, 2.9, 0.9, 2.7, -0.4, 0.1)  # headboard
    box(vs, fs, -2.9, 2.9, 0.9, 1.3, 5.7, 6.0)  # tail board
    return vs, fs


def make_trim():
    vs, fs = [], []
    # Bumpers and grille.
    box(vs, fs, -3.0, 3.0, -0.4, 0.5, -6.3, -5.7)
    box(vs, fs, -3.0, 3.0, -0.4, 0.5, 6.0, 6.35)
    box(vs, fs, -2.0, 2.0, 0.9, 1.7, -6.08, -5.9)  # grille
    for s in (-1, 1):
        box(vs, fs, s * 2.4 - 0.3, s * 2.4 + 0.3, 1.0, 1.5, -6.1, -5.95)  # headlight blocks (dark, painted by builder if wanted)
        box(vs, fs, s * 2.95 - 0.1 + (0.2 if s > 0 else -0.2), s * 2.95 + 0.1 + (0.2 if s > 0 else -0.2), 2.6, 3.0, -3.3, -3.0)  # mirror
    # A-frame mast and boom.
    for s in (-1, 1):
        beam(vs, fs, (s * 1.8, 0.9, 4.4), (s * 0.5, 3.3, 3.9), 0.18)
    beam(vs, fs, (0.0, 3.3, 3.9), (0.0, 2.3, 8.2), 0.22)  # boom arm out over the tail
    box(vs, fs, -0.45, 0.45, 3.1, 3.6, 3.7, 4.2)  # winch head
    beam(vs, fs, (0.0, 2.3, 8.2), (0.0, 0.7, 8.55), 0.07)  # chain
    box(vs, fs, -0.25, 0.25, 0.1, 0.7, 8.4, 8.7)  # hook block near the TowHook attachment (0, 0.2, 8.6)
    return vs, fs


def write_obj(path, vs, fs, name):
    v = np.array(vs, float)
    f = np.array(fs, int)
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    ln = np.linalg.norm(n, axis=1, keepdims=True)
    ln[ln == 0] = 1
    n = n / ln
    with open(path, "w") as out:
        out.write(f"# {name} (Motor Tycoon, procedural)\no {name}\n")
        for p in v:
            out.write("v %.4f %.4f %.4f\n" % tuple(p))
        for i in range(0, len(v), 4):
            # per-quad normal, same for all four vertices of the quad
            fi = i // 2
            out.write("vn %.4f %.4f %.4f\n" % tuple(n[fi]) * 4)
        for t, tri in enumerate(f):
            q = tri[0] // 4
            a, b, c = tri + 1
            nn = q * 4 + 1
            out.write(f"f {a}//{nn} {b}//{nn} {c}//{nn}\n")
    return len(f)


def render(parts, out_png, view):
    """Tiny painter's-algorithm renderer so the shapes can be eyeballed without a 3D app."""
    from PIL import Image, ImageDraw

    W, H = 900, 520
    img = Image.new("RGB", (W, H), (235, 238, 242))
    dr = ImageDraw.Draw(img)
    if view == "side":
        rot = np.array([[0, 0, 1.0], [0, 1.0, 0], [1.0, 0, 0]])  # screen x = +z, y = y, depth = x
        scale = 38
    elif view == "front":
        rot = np.array([[1.0, 0, 0], [0, 1.0, 0], [0, 0, 1.0]])
        scale = 45
    else:  # three-quarter
        a, b = math.radians(-35), math.radians(18)
        ry = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
        rx = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
        rot = rx @ ry
        scale = 34
    tris = []
    for (vs, fs), color in parts:
        v = np.array(vs, float) @ rot.T
        for tri in fs:
            p = v[list(tri)]
            nrm = np.cross(p[1] - p[0], p[2] - p[0])
            ln = np.linalg.norm(nrm)
            if ln == 0:
                continue
            nrm /= ln
            shade = 0.55 + 0.45 * max(0.0, float(np.dot(nrm, np.array([-0.4, 0.7, 0.6]))))
            tris.append((p[:, 2].mean(), p, tuple(int(c * shade) for c in color)))
    tris.sort(key=lambda t: t[0], reverse=True)
    cx, cy = W / 2, H * 0.58
    for _, p, col in tris:
        pts = [(cx + q[0] * scale, cy - q[1] * scale) for q in p]
        dr.polygon(pts, fill=col)
    # ground and wheels for scale
    dr.line([(0, cy + 2.5 * scale), (W, cy + 2.5 * scale)], fill=(120, 120, 120))
    img.save(out_png)


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(outdir, exist_ok=True)
    parts = {
        "TT_Body": (make_body(), (230, 150, 30)),
        "TT_Deck": (make_deck(), (190, 120, 20)),
        "TT_Trim": (make_trim(), (45, 45, 50)),
        "TT_Glass": (make_glass(), (120, 160, 190)),
    }
    total = 0
    for name, ((vs, fs), _) in parts.items():
        n = write_obj(os.path.join(outdir, name + ".obj"), vs, fs, name)
        total += n
        print(name, "tris", n)
    print("total tris", total)
    plist = [(p[0], p[1]) for p in parts.values()]
    for view in ("side", "front", "threeq"):
        render(plist, os.path.join(outdir, f"preview_{view}.png"), view)


if __name__ == "__main__":
    main()
