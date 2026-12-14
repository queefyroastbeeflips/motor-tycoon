#!/usr/bin/env python3
"""Motor Tycoon — Batch 13 (Player Yard Upgrades & Modular Fencing Pack, Blender 5.3).

Builds 6 release-ready low-poly player yard upgrade assets (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_YardFencePanel   (16-stud modular security fence w/ concrete curb, steel posts, wire rails & barbed-wire arms)
  2. MT_Gemini_YardSlidingGate  (22-stud wide truck-clearance sliding yard gate w/ caution beacon, keypad & open pass-through)
  3. MT_Gemini_TruckCarport     (24W x 15H x 24L covered steel carport canopy w/ 12.8-stud truck clearance & ceiling LEDs)
  4. MT_Gemini_FloodlightTower  (24-stud lattice steel yard floodlight mast w/ 4-head warm LED bank & generator base)
  5. MT_Gemini_YardOfficeShed   (18W x 12.5H x 14L enterable player yard office w/ open doorway, desk, dual monitors & AC)
  6. MT_Gemini_YardFuelTank     (Elevated diesel/fuel storage skid tank w/ ladder, pressure gauge, hose reel & spill bund)
"""

import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


PALETTE = {
    "DarkSteel":      (0.15, 0.16, 0.20, 0.54, 0.58),
    "GalvSteel":      (0.62, 0.65, 0.69, 0.36, 0.82),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "YardBlue":       (0.22, 0.38, 0.58, 0.48, 0.28),
    "ShedWall":       (0.42, 0.45, 0.49, 0.62, 0.35),
    "TankRed":        (0.74, 0.20, 0.18, 0.44, 0.24),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.12),
    "HazardYellow":   (0.92, 0.74, 0.16, 0.46, 0.12),
    "WindowGlass":    (0.48, 0.70, 0.82, 0.16, 0.12),
    "WarmLamp":       (0.98, 0.92, 0.68, 0.14, 0.00),
    "ScreenGlow":     (0.22, 0.86, 0.62, 0.18, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "TimberWood":     (0.52, 0.36, 0.22, 0.80, 0.00),
}


def get_mat(key):
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    r, g, b, rough, metal = PALETTE[key]
    mat = bpy.data.materials.new(name=key)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return mat


def to_blender(x, y, z):
    return Vector((float(x), float(-z), float(y)))


class YardBuilder:
    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.mats = []

    def _mi(self, key):
        if key not in self.mats:
            self.mats.append(key)
        return self.mats.index(key)

    def box(self, x0, x1, y0, y1, z0, z1, mat_key):
        vs = [self.bm.verts.new(to_blender(x, y, z)) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
        mi = self._mi(mat_key)
        for q in ((0,1,3,2), (4,6,7,5), (0,4,5,1), (2,3,7,6), (0,2,6,4), (1,5,7,3)):
            f = self.bm.faces.new([vs[i] for i in q])
            f.material_index = mi

    def sloped_z(self, x0, x1, y_z0, y_z1, thick, z0, z1, mat_key):
        pts = [
            (x0, y_z0, z0), (x1, y_z0, z0), (x1, y_z1, z1), (x0, y_z1, z1),
            (x0, y_z0 - thick, z0), (x1, y_z0 - thick, z0), (x1, y_z1 - thick, z1), (x0, y_z1 - thick, z1),
        ]
        vs = [self.bm.verts.new(to_blender(*p)) for p in pts]
        mi = self._mi(mat_key)
        for q in ((0,1,2,3), (4,7,6,5), (0,4,5,1), (1,5,6,2), (2,6,7,3), (3,7,4,0)):
            f = self.bm.faces.new([vs[i] for i in q])
            f.material_index = mi

    def cyl(self, center, axis, r0, r1, length, sides, mat_key):
        ax, ay, az = axis
        al = math.sqrt(ax*ax + ay*ay + az*az)
        ax, ay, az = ax/al, ay/al, az/al
        ux, uy, uz = (-az, 0.0, ax) if abs(ay) < 0.9 else (1.0, 0.0, 0.0)
        ul = math.sqrt(ux*ux + uy*uy + uz*uz)
        ux, uy, uz = ux/ul, uy/ul, uz/ul
        vx, vy, vz = ay*uz - az*uy, az*ux - ax*uz, ax*uy - ay*ux
        cx, cy, cz = center
        half = length * 0.5
        r_a, r_b = [], []
        for i in range(sides):
            ang = 2.0 * math.pi * i / sides
            ca, sa = math.cos(ang), math.sin(ang)
            dx, dy, dz = ca*ux + sa*vx, ca*uy + sa*vy, ca*uz + sa*vz
            r_a.append(self.bm.verts.new(to_blender(cx - half*ax + r0*dx, cy - half*ay + r0*dy, cz - half*az + r0*dz)))
            r_b.append(self.bm.verts.new(to_blender(cx + half*ax + r1*dx, cy + half*ay + r1*dy, cz + half*az + r1*dz)))
        mi = self._mi(mat_key)
        for i in range(sides):
            j = (i + 1) % sides
            f = self.bm.faces.new([r_a[i], r_b[i], r_b[j], r_a[j]])
            f.material_index = mi
        f0 = self.bm.faces.new(r_a); f0.material_index = mi
        f1 = self.bm.faces.new(r_b[::-1]); f1.material_index = mi

    def build(self, col):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name + "_Mesh")
        self.bm.to_mesh(mesh)
        mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        col.objects.link(obj)
        for mk in self.mats:
            obj.data.materials.append(get_mat(mk))
        self.bm.free()
        return obj


def build_yard_fence_panel(col):
    b = YardBuilder("MT_Gemini_YardFencePanel")
    # 16-stud modular security chain-link style industrial fence with concrete curb
    b.box(-8.0, 8.0, 0.0, 0.85, -0.45, 0.45, "ConcreteBase")
    # 3 galvanized steel fence posts + top angled barbed-wire outriggers
    for px in (-7.8, 0.0, 7.8):
        b.cyl((px, 4.45, 0.0), (0, 1, 0), 0.22, 0.22, 7.2, 8, "GalvSteel")
        b.cyl((px, 8.65, -0.42), (0, 0.75, -0.66), 0.12, 0.12, 1.45, 6, "DarkSteel")
    # Horizontal top, mid, bottom steel rails + security mesh vertical ribs
    for ry in (1.2, 4.4, 7.8):
        b.box(-8.0, 8.0, ry - 0.12, ry + 0.12, -0.14, 0.14, "GalvSteel")
    for vx in (-6.5, -5.2, -3.9, -2.6, -1.3, 1.3, 2.6, 3.9, 5.2, 6.5):
        b.box(vx - 0.06, vx + 0.06, 1.2, 7.8, -0.06, 0.06, "DarkSteel")
    # Twin top security wire strands
    b.box(-8.0, 8.0, 8.55, 8.65, -0.45, -0.35, "GalvSteel")
    b.box(-8.0, 8.0, 9.05, 9.15, -0.82, -0.72, "GalvSteel")
    # Caution reflector plate on center post
    b.box(-0.35, 0.35, 3.8, 4.9, -0.30, -0.18, "HazardYellow")
    obj = b.build(col)

    cb = YardBuilder("MT_Gemini_YardFencePanel_Col")
    cb.box(-8.0, 8.0, 0.0, 8.0, -0.45, 0.45, "DarkSteel")
    return obj, cb.build(col)


def build_yard_sliding_gate(col):
    """22-stud wide truck-clearance yard entry gate (open 16-stud drive-through lane)."""
    b = YardBuilder("MT_Gemini_YardSlidingGate")
    # Left & right heavy steel gate piers (leaving x=-8.0..8.0 = 16 studs wide open for tow trucks & flatbeds!)
    for sx in (-9.6, 9.6):
        b.box(sx - 1.4, sx + 1.4, 0.0, 1.4, -1.4, 1.4, "ConcreteBase")
        b.box(sx - 0.95, sx + 0.95, 1.4, 11.2, -0.95, 0.95, "DarkSteel")
        b.box(sx - 1.05, sx + 1.05, 1.4, 2.6, -1.05, 1.05, "HazardYellow")
    # Overhead clearance beam (y=11.0..12.6 -> 11.0 studs clear height!) + blank yard sign board
    b.box(-10.8, 10.8, 11.0, 12.2, -0.85, 0.85, "DarkSteel")
    b.box(-7.5, 7.5, 12.2, 14.8, -0.75, 0.15, "YardBlue")
    b.box(-7.7, 7.7, 11.95, 12.25, -0.85, 0.25, "HazardYellow")
    # Retracted sliding gate leaf parked neatly on the right side (+X: x=9.8..21.5)
    b.box(9.8, 21.5, 0.6, 8.4, 0.55, 0.95, "DarkSteel")
    b.box(10.0, 21.3, 1.0, 1.7, 0.48, 1.02, "HazardYellow")
    for gx in (11.5, 13.5, 15.5, 17.5, 19.5):
        b.box(gx - 0.12, gx + 0.12, 1.7, 8.0, 0.62, 0.88, "GalvSteel")
    # Left-side access keypad pedestal + top amber warning beacon
    b.box(-11.2, -10.2, 0.0, 4.4, -2.4, -1.4, "DarkSteel")
    b.box(-11.1, -10.3, 3.2, 4.2, -2.55, -2.35, "ScreenGlow")
    b.cyl((9.6, 12.6, 0.0), (0, 1, 0), 0.45, 0.38, 0.85, 10, "SafetyOrange")
    b.cyl((9.6, 13.15, 0.0), (0, 1, 0), 0.32, 0.28, 0.38, 10, "WarmLamp")
    obj = b.build(col)

    # Hollow drive-through collision proxy (center lane completely open!)
    cb = YardBuilder("MT_Gemini_YardSlidingGate_Col")
    cb.box(-11.2, -8.2, 0.0, 12.2, -2.4, 1.4, "DarkSteel")
    cb.box(  8.2, 11.0, 0.0, 12.2, -1.4, 1.4, "DarkSteel")
    cb.box(  9.8, 21.5, 0.0,  8.4,  0.4, 1.1, "DarkSteel")
    cb.box(-10.8, 10.8, 11.0, 14.8, -0.9, 0.9, "DarkSteel")
    return obj, cb.build(col)


def build_truck_carport(col):
    """24W x 15H x 24L steel truck carport canopy with 12.8-stud clear height & overhead LEDs."""
    b = YardBuilder("MT_Gemini_TruckCarport")
    # Concrete parking slab with painted yellow bay lane guides
    b.box(-12.0, 12.0, 0.0, 0.45, -12.0, 12.0, "ConcreteBase")
    for lx in (-9.6, 0.0, 9.6):
        b.box(lx - 0.22, lx + 0.22, 0.45, 0.52, -10.5, 10.5, "HazardYellow")
    # 6 heavy perimeter H-beam columns (x=+-11.2, z=-10.4, 0, +10.4 -> 21.2 studs clear width!)
    for cx in (-11.2, 11.2):
        for cz in (-10.4, 0.0, 10.4):
            b.box(cx - 0.5, cx + 0.5, 0.45, 13.0, cz - 0.5, cz + 0.5, "DarkSteel")
            b.box(cx - 0.65, cx + 0.65, 0.45, 2.2, cz - 0.65, cz + 0.65, "HazardYellow")
        b.box(cx - 0.45, cx + 0.45, 12.4, 13.4, -11.4, 11.4, "DarkSteel")
    # Overhead steel cross trusses
    for cz in (-10.4, 0.0, 10.4):
        b.box(-11.6, 11.6, 12.6, 13.5, cz - 0.35, cz + 0.35, "YardBlue")
    # Sloped corrugated metal roof canopy + blue fascia trim
    b.sloped_z(-12.4, 12.4, 14.6, 13.4, 0.55, -12.4, 12.4, "GalvSteel")
    b.box(-12.5, 12.5, 13.8, 14.7, -12.6, -12.2, "YardBlue")
    b.box(-12.5, 12.5, 12.7, 13.5,  12.2,  12.6, "YardBlue")
    # Under-canopy warm LED work light strips
    for lx in (-5.2, 5.2):
        b.box(lx - 0.55, lx + 0.55, 12.45, 12.75, -8.5, 8.5, "WarmLamp")
    obj = b.build(col)

    cb = YardBuilder("MT_Gemini_TruckCarport_Col")
    cb.box(-12.0, 12.0, 0.0, 0.45, -12.0, 12.0, "DarkSteel")
    for cx in (-11.2, 11.2):
        for cz in (-10.4, 0.0, 10.4):
            cb.box(cx - 0.65, cx + 0.65, 0.45, 13.0, cz - 0.65, cz + 0.65, "DarkSteel")
    cb.box(-12.5, 12.5, 12.6, 14.7, -12.6, 12.6, "DarkSteel")
    return obj, cb.build(col)


def build_floodlight_tower(col):
    """24-stud industrial yard floodlight mast with generator cabinet & 4-lamp LED head."""
    b = YardBuilder("MT_Gemini_FloodlightTower")
    # Concrete pad + diesel generator base cabinet
    b.box(-2.4, 2.4, 0.0, 0.6, -2.4, 2.4, "ConcreteBase")
    b.box(-1.8, 1.8, 0.6, 3.6, -1.6, 1.6, "HazardYellow")
    b.box(-1.9, 1.9, 0.6, 1.2, -1.7, 1.7, "DarkSteel")
    b.box(-1.2, 1.2, 1.6, 3.0, -1.72, -1.55, "DarkSteel")                   # louver panel
    b.box( 1.6, 2.1, 2.0, 3.2, -0.6, 0.6, "ScreenGlow")                     # control screen
    # Tapered 4-post lattice steel tower mast (y=3.6..22.8)
    for cx in (-0.55, 0.55):
        for cz in (-0.55, 0.55):
            b.box(cx - 0.14, cx + 0.14, 3.6, 22.8, cz - 0.14, cz + 0.14, "GalvSteel")
    for ty in (6.5, 10.5, 14.5, 18.5, 22.4):
        b.box(-0.72, 0.72, ty - 0.14, ty + 0.14, -0.72, 0.72, "DarkSteel")
    # Top T-crossbar + 4 bright floodlight housings aimed forward (-Z)
    b.box(-3.6, 3.6, 22.4, 23.0, -0.45, 0.45, "DarkSteel")
    for fx in (-2.7, -0.9, 0.9, 2.7):
        b.box(fx - 0.68, fx + 0.68, 22.2, 23.8, -1.15, -0.35, "DarkSteel")
        b.box(fx - 0.56, fx + 0.56, 22.35, 23.65, -1.25, -1.12, "WarmLamp")
    obj = b.build(col)

    cb = YardBuilder("MT_Gemini_FloodlightTower_Col")
    cb.box(-2.4, 2.4, 0.0, 3.6, -2.4, 2.4, "DarkSteel")
    cb.box(-0.85, 0.85, 3.6, 23.8, -0.85, 0.85, "DarkSteel")
    return obj, cb.build(col)


def build_yard_office_shed(col):
    """18W x 12.5H x 14L enterable player yard office cabin with open doorway, desk & dual monitors."""
    b = YardBuilder("MT_Gemini_YardOfficeShed")
    W, D, H, T, y_fl = 9.0, 7.0, 11.2, 0.85, 0.55
    b.box(-W - 0.4, W + 0.4, 0.0, y_fl, -D - 2.2, D + 0.4, "ConcreteBase")
    # Hollow walls
    b.box(-W, W, y_fl, H, D - T, D, "ShedWall")                             # Back wall
    b.box(-W, -W + T, y_fl, H, -D, D - T, "ShedWall")                       # Left wall
    b.box( W - T, W,  y_fl, H, -D, D - T, "ShedWall")                       # Right wall
    # Front wall (-D) with OPEN 5.6x8.4 doorway (x=-2.8..2.8) + twin office windows
    b.box(-W, W, 9.0, H, -D, -D + T, "ShedWall")
    b.box(-W, -2.8, y_fl, 3.4, -D, -D + T, "ShedWall")
    b.box( 2.8,  W, y_fl, 3.4, -D, -D + T, "ShedWall")
    b.box(-W, -7.6, 3.4, 9.0, -D, -D + T, "ShedWall")
    b.box( 7.6,  W, 3.4, 9.0, -D, -D + T, "ShedWall")
    b.box(-3.6, -2.8, 3.4, 9.0, -D, -D + T, "ShedWall")
    b.box( 2.8,  3.6, 3.4, 9.0, -D, -D + T, "ShedWall")
    for wx0, wx1 in ((-7.6, -3.6), (3.6, 7.6)):
        b.box(wx0, wx1, 3.4, 8.6, -D + 0.25, -D + 0.55, "WindowGlass")
        b.box(wx0 - 0.15, wx1 + 0.15, 3.1, 3.45, -D - 0.35, -D + 0.35, "DarkSteel")
    # Blue yard accent stripe & overhanging sloped roof
    b.box(-W - 0.1, -2.8, 0.8, 1.6, -D - 0.12, -D, "YardBlue")
    b.box( 2.8,  W + 0.1, 0.8, 1.6, -D - 0.12, -D, "YardBlue")
    b.sloped_z(-W - 0.8, W + 0.8, H + 1.4, H + 0.2, 0.55, -D - 2.6, D + 0.8, "DarkSteel")
    b.box(-W - 0.9, W + 0.9, H + 0.8, H + 1.2, -D - 2.7, -D - 2.4, "YardBlue")
    # Entry overhang lamp + side wall AC unit
    b.box(-1.4, 1.4, 9.4, 9.75, -D - 1.6, -D - 0.6, "WarmLamp")
    b.box(W, W + 1.6, 4.2, 6.2, -1.5, 1.5, "GalvSteel")
    # WALK-IN INTERIOR: Timber office desk, dual glowing dispatch monitors, filing cabinet & ceiling light
    b.box(-5.5, 5.5, y_fl, 3.4, 2.6, 5.2, "TimberWood")
    b.box(-5.7, 5.7, 3.4, 3.65, 2.4, 5.4, "DarkSteel")
    for mx in (-2.0, 2.0):
        b.box(mx - 1.1, mx + 1.1, 3.65, 5.2, 4.2, 4.6, "DarkSteel")
        b.box(mx - 0.9, mx + 0.9, 3.85, 5.0, 4.1, 4.3, "ScreenGlow")
    b.box(6.0, 7.8, y_fl, 5.8, 3.2, 5.8, "DarkSteel")                       # filing cabinet
    b.box(-3.8, 3.8, H - 0.6, H - 0.25, -1.0, 0.4, "WarmLamp")
    obj = b.build(col)

    cb = YardBuilder("MT_Gemini_YardOfficeShed_Col")
    cb.box(-W - 0.4, W + 0.4, 0.0, y_fl, -D - 2.2, D + 0.4, "DarkSteel")
    cb.box(-W, W, y_fl, H, D - T, D, "DarkSteel")
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkSteel")
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkSteel")
    cb.box(-W, -2.8, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box( 2.8,  W, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box(-2.8, 2.8, 9.0, H, -D, -D + T, "DarkSteel")
    cb.box(-W - 0.8, W + 0.8, H, H + 1.5, -D - 2.6, D + 0.8, "DarkSteel")
    cb.box(-5.5, 5.5, y_fl, 3.65, 2.6, 5.2, "DarkSteel")
    return obj, cb.build(col)


def build_yard_fuel_tank(col):
    """Elevated diesel/fuel storage skid tank with spill bund, ladder, hose reel & pressure gauge."""
    b = YardBuilder("MT_Gemini_YardFuelTank")
    # Concrete spill containment bund
    b.box(-4.8, 4.8, 0.0, 0.9, -7.2, 7.2, "ConcreteBase")
    b.box(-4.8, 4.8, 0.85, 1.15, -7.3, -7.0, "HazardYellow")
    b.box(-4.8, 4.8, 0.85, 1.15,  7.0,  7.3, "HazardYellow")
    # Heavy steel cradle legs supporting horizontal cylindrical tank
    for cz in (-4.0, 0.0, 4.0):
        b.box(-2.8, 2.8, 0.9, 3.4, cz - 0.45, cz + 0.45, "DarkSteel")
    # Main horizontal red cylindrical diesel tank (radius 2.7, length 11.2 along Z)
    b.cyl((0.0, 5.4, 0.0), (0, 0, 1), 2.7, 2.7, 11.2, 14, "TankRed")
    for rz in (-4.0, 0.0, 4.0):
        b.cyl((0.0, 5.4, rz), (0, 0, 1), 2.82, 2.82, 0.24, 14, "DarkSteel")
    # Top inspection hatch + vent stack pipe
    b.cyl((0.0, 8.25, -2.0), (0, 1, 0), 0.72, 0.72, 0.45, 10, "GalvSteel")
    b.cyl((0.0, 9.2, 3.2), (0, 1, 0), 0.16, 0.16, 2.4, 8, "GalvSteel")
    # Side steel access ladder (+X side)
    for lz in (-2.5, -1.5):
        b.box(2.75, 2.95, 0.9, 8.2, lz - 0.08, lz + 0.08, "HazardYellow")
    for ly in (1.8, 3.0, 4.2, 5.4, 6.6, 7.8):
        b.box(2.72, 2.98, ly - 0.07, ly + 0.07, -2.5, -1.5, "HazardYellow")
    # Front pump cabinet, digital readout & black rubber hose reel (-Z front)
    b.box(-1.6, 1.6, 0.9, 4.4, -6.6, -5.4, "DarkSteel")
    b.box(-1.1, 1.1, 2.8, 3.9, -6.72, -6.55, "ScreenGlow")
    b.cyl((-2.2, 2.6, -5.9), (1, 0, 0), 0.72, 0.72, 0.45, 10, "DarkRubber")
    obj = b.build(col)

    cb = YardBuilder("MT_Gemini_YardFuelTank_Col")
    cb.box(-4.8, 4.8, 0.0, 8.5, -7.2, 7.2, "DarkSteel")
    return obj, cb.build(col)


def export_obj(obj, filepath):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.wm.obj_export(
        filepath=filepath,
        export_selected_objects=True,
        forward_axis="NEGATIVE_Z",
        up_axis="Y",
        export_materials=True,
        export_uv=False,
        export_triangulated_mesh=True,
    )


def export_material_parts(obj, outdir):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(depsgraph)
    mesh = eval_obj.to_mesh()
    for slot_idx, slot in enumerate(obj.material_slots):
        if not slot.material:
            continue
        mat_name = slot.material.name
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bm.faces.ensure_lookup_table()
        to_del = [f for f in bm.faces if f.material_index != slot_idx]
        if len(to_del) == len(bm.faces):
            bm.free()
            continue
        bmesh.ops.delete(bm, geom=to_del, context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        part_mesh = bpy.data.meshes.new(f"{obj.name}_{mat_name}_Mesh")
        bm.to_mesh(part_mesh)
        bm.free()
        part_obj = bpy.data.objects.new(f"{obj.name}_{mat_name}", part_mesh)
        bpy.context.scene.collection.objects.link(part_obj)
        export_obj(part_obj, os.path.join(outdir, f"{obj.name}_{mat_name}.obj"))
        bpy.data.objects.remove(part_obj, do_unlink=True)
        bpy.data.meshes.remove(part_mesh, do_unlink=True)
    eval_obj.to_mesh_clear()


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    outdir = argv[0] if argv else "MT_Gemini_YardUpgrades"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_YardUpgrades_Batch13")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_yard_fence_panel(col),
        build_yard_sliding_gate(col),
        build_truck_carport(col),
        build_floodlight_tower(col),
        build_yard_office_shed(col),
        build_yard_fuel_tank(col),
    ]

    print("\n=== MT_Gemini_YardUpgrades_Batch13_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_YardUpgrades_Batch13.blend"))


if __name__ == "__main__":
    main()
