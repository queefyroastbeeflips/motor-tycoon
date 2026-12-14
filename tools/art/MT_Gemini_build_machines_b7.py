#!/usr/bin/env python3
"""Motor Tycoon — Batch 7 (Vehicle-Fit & Interactive Industrial Scale): Player Yard Machines.

All 6 yard machines match Shops.luau and true Motor Tycoon vehicle dimensions from CarMeshes.luau
(cars are up to 9.4 wide x 5.4 tall x 13.4 long studs):
  1. MT_Gemini_Crusher          (15.6 x 14.5 x 19.2 studs) — Internal chamber 11.4W x 15.6L x 9.0H fits full cars!
  2. MT_Gemini_DismantleBay     (17.6 x 13.8 x 20.0 studs) — Drive-in bay 13.6W x 18.0L with ramps, lift rails & jib crane!
  3. MT_Gemini_Shredder         (11.6 x 11.4 x 13.8 studs) — Flared 8.4x8.4 top hopper, dual toothed shredder rotors & chute.
  4. MT_Gemini_MetalPress       (10.0 x 12.2 x 10.0 studs) — Open 6.2x6.2 baling chamber, heavy overhead hydraulic ram & control box.
  5. MT_Gemini_SortingConveyor  ( 6.4 x  6.8 x 18.0 studs) — 16-stud belt deck, side guide rails, overhead magnetic sorter arch & chutes.
  6. MT_Gemini_RestorationBench (12.4 x  9.2 x  7.4 studs) — Heavy steel workbench, engine hoist arm, tool pegboard, diagnostic screen & overhead light.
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
    "MachineYellow":  (0.90, 0.70, 0.14, 0.46, 0.18),
    "MachineOrange":  (0.86, 0.39, 0.11, 0.46, 0.18),
    "MachineBlue":    (0.20, 0.42, 0.64, 0.48, 0.25),
    "MachineTeal":    (0.18, 0.48, 0.44, 0.50, 0.25),
    "MachineRed":     (0.72, 0.18, 0.16, 0.48, 0.22),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.54, 0.58),
    "ConcreteBase":   (0.54, 0.55, 0.54, 0.82, 0.00),
    "BareMetal":      (0.66, 0.69, 0.73, 0.30, 0.86),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.86, 0.00),
    "ScreenGlow":     (0.22, 0.86, 0.62, 0.18, 0.00),
    "LampGlow":       (0.96, 0.92, 0.76, 0.15, 0.00),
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


class MachineBuilder:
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


def build_crusher(col):
    """Full-size Car Crusher (15.6W x 14.5H x 19.2L).
    Internal crushing deck is 11.4W x 15.6L x 9.0H clear — easily fits all Motor Tycoon cars
    (up to 9.4W x 5.4H x 13.4L) with open drive-in/forklift ends!
    """
    b = MachineBuilder("MT_Gemini_Crusher")
    # Heavy steel anvil bed (y=0..1.6) + front/back low entry lips
    b.box(-7.2, 7.2, 0.0, 1.6, -9.2, 9.2, "DarkSteel")
    b.box(-5.6, 5.6, 1.6, 1.85, -8.2, 8.2, "BareMetal")  # Wear plate deck
    b.box(-7.4, 7.4, 0.0, 0.5, -9.6, -9.2, "MachineYellow")
    b.box(-7.4, 7.4, 0.0, 0.5,  9.2,  9.6, "MachineYellow")
    # 4 massive corner guide columns (leaving x=-5.7..5.7 = 11.4 studs clear inside, z=-7.8..7.8 = 15.6 studs clear!)
    for cx in (-6.6, 6.6):
        for cz in (-8.4, 8.4):
            b.box(cx - 0.9, cx + 0.9, 1.6, 13.4, cz - 0.9, cz + 0.9, "MachineOrange")
            b.box(cx - 0.5, cx + 0.5, 1.6, 13.4, cz - 0.5, cz + 0.5, "DarkSteel")
    # Low side containment walls (y=1.6..4.4) so crushed car stays on bed
    b.box(-7.0, -5.8, 1.6, 4.4, -7.5, 7.5, "DarkSteel")
    b.box( 5.8,  7.0, 1.6, 4.4, -7.5, 7.5, "DarkSteel")
    b.box(-7.1, -6.9, 3.6, 4.3, -7.5, 7.5, "MachineYellow")
    b.box( 6.9,  7.1, 3.6, 4.3, -7.5, 7.5, "MachineYellow")
    # Overhead Hydraulic Bridge Frame (y=12.0..14.4)
    b.box(-7.6, 7.6, 12.2, 13.8, -9.4, -7.4, "DarkSteel")
    b.box(-7.6, 7.6, 12.2, 13.8,  7.4,  9.4, "DarkSteel")
    b.box(-7.6, -5.8, 12.2, 13.8, -7.4, 7.4, "MachineOrange")
    b.box( 5.8,  7.6, 12.2, 13.8, -7.4, 7.4, "MachineOrange")
    b.box(-6.0, 6.0, 12.4, 14.0, -2.0, 2.0, "DarkSteel")
    # Twin chrome hydraulic pistons + massive raised crushing platen (y=10.6..11.8 -> 9.0 studs clear height!)
    for pz in (-4.2, 4.2):
        b.cyl((0.0, 12.8, pz), (0, 1, 0), 0.75, 0.75, 3.4, 10, "MachineOrange")
        b.cyl((0.0, 11.4, pz), (0, 1, 0), 0.45, 0.45, 2.2, 10, "BareMetal")
    b.box(-5.5, 5.5, 10.6, 11.6, -7.6, 7.6, "DarkSteel")
    b.box(-5.6, 5.6, 10.4, 10.7, -7.7, 7.7, "MachineYellow")
    # Side hydraulic power pack & operator control console (+X side)
    b.box(7.2, 8.6, 0.0, 5.2, -3.5, 3.5, "DarkSteel")
    b.box(7.4, 8.8, 3.4, 4.8, -1.6, 1.6, "ScreenGlow")
    # Polish Pass C: dual vertical hydraulic supply pipes, top amber beacon, base gussets & E-stop button
    for hz in (-1.2, 1.2):
        b.cyl((7.8, 9.0, hz), (0, 1, 0), 0.18, 0.18, 7.8, 8, "DarkRubber")
        b.box(6.0, 8.0, 12.6, 13.0, hz - 0.2, hz + 0.2, "BareMetal")
    b.cyl((6.8, 14.3, -8.4), (0, 1, 0), 0.42, 0.36, 1.0, 10, "MachineOrange")
    b.cyl((6.8, 14.9, -8.4), (0, 1, 0), 0.32, 0.28, 0.45, 10, "LampGlow")
    b.box(8.6, 8.95, 2.2, 2.8, 2.0, 2.6, "MachineRed")  # E-stop button
    for cx in (-7.4, 7.4):
        for cz in (-8.4, 8.4):
            b.box(cx - 0.35, cx + 0.35, 1.6, 2.5, cz - 0.8, cz + 0.8, "DarkSteel")
    obj = b.build(col)

    # Hollow playable collision proxy (open center chamber so cars sit directly on the bed!)
    cb = MachineBuilder("MT_Gemini_Crusher_Col")
    cb.box(-7.2, 7.2, 0.0, 1.85, -9.2, 9.2, "DarkSteel")
    cb.box(-7.5, -5.8, 1.85, 13.8, -9.3, 9.3, "DarkSteel")
    cb.box( 5.8,  7.5, 1.85, 13.8, -9.3, 9.3, "DarkSteel")
    cb.box(-7.6,  7.6, 10.6, 14.2, -9.4, 9.4, "DarkSteel")
    return obj, cb.build(col)


def build_dismantle_bay(col):
    """Full Drive-In Vehicle Dismantle Bay (17.6W x 13.8H x 20.0L).
    Clear drive-in width = 13.6 studs, clear length = 18.0 studs, clear height = 11.4 studs —
    fits pickups, tow trucks, and car shells with drive-on ramps, service rails & overhead jib crane!
    """
    b = MachineBuilder("MT_Gemini_DismantleBay")
    # Concrete bay pad + twin drive-on steel lift runways (wheel track centered at x=+-3.2)
    b.box(-8.6, 8.6, 0.0, 0.5, -9.6, 9.6, "ConcreteBase")
    for rx in (-3.2, 3.2):
        b.box(rx - 1.3, rx + 1.3, 0.5, 1.1, -8.2, 8.2, "DarkSteel")
        b.sloped_z(rx - 1.3, rx + 1.3, 0.55, 1.1, 0.25, -10.0, -8.2, "MachineYellow")
        b.box(rx - 1.35, rx + 1.35, 1.1, 1.35, 7.8, 8.3, "MachineRed")  # front wheel stops
    # 4 heavy blue structural lift posts + overhead gantry frame (x=-7.8..-6.8 and +6.8..+7.8 -> 13.6W clear!)
    for cx in (-7.4, 7.4):
        for cz in (-6.5, 6.5):
            b.box(cx - 0.65, cx + 0.65, 0.5, 12.6, cz - 0.65, cz + 0.65, "MachineBlue")
            b.box(cx - 0.85, cx + 0.85, 0.5, 1.2, cz - 0.85, cz + 0.85, "DarkSteel")
        b.box(cx - 0.55, cx + 0.55, 12.0, 13.0, -7.8, 7.8, "DarkSteel")
    # Cross bridge beams + overhead sliding engine hoist trolley
    for cz in (-6.5, 6.5):
        b.box(-8.0, 8.0, 12.2, 13.2, cz - 0.5, cz + 0.5, "MachineBlue")
    b.box(-7.4, 7.4, 12.6, 13.6, -0.7, 0.7, "MachineYellow")
    b.box(-1.2, 1.2, 11.4, 12.6, -0.8, 0.8, "DarkSteel")
    # Left-side mechanic tool chest & parts rack (outside wheel lane at x=-8.2..-6.4)
    b.box(-8.4, -6.5, 0.5, 4.2, -3.5, 3.5, "MachineRed")
    b.box(-8.5, -6.4, 4.2, 4.5, -3.6, 3.6, "BareMetal")
    # Right-side oil drain tank & control panel
    b.box(6.6, 8.4, 0.5, 4.8, -2.0, 2.0, "DarkSteel")
    b.box(6.5, 7.0, 3.0, 4.4, -1.2, 1.2, "ScreenGlow")
    # Polish Pass C: overhead LED bay lights, hanging hoist hook + chain, drawer pulls & post beacon
    for lx in (-6.6, 6.6):
        b.box(lx - 0.25, lx + 0.25, 11.75, 12.05, -5.5, 5.5, "LampGlow")
    b.cyl((0.0, 10.6, 0.0), (0, 1, 0), 0.14, 0.14, 1.6, 8, "BareMetal")
    b.box(-0.35, 0.35, 9.5, 10.0, -0.25, 0.25, "MachineYellow")
    for dy in (1.3, 2.2, 3.1, 3.8):
        b.box(-6.55, -6.38, dy, dy + 0.16, -2.8, 2.8, "BareMetal")
    b.cyl((7.4, 13.4, -6.5), (0, 1, 0), 0.36, 0.32, 0.85, 10, "MachineOrange")
    b.cyl((7.4, 13.9, -6.5), (0, 1, 0), 0.26, 0.24, 0.35, 10, "LampGlow")
    obj = b.build(col)

    cb = MachineBuilder("MT_Gemini_DismantleBay_Col")
    cb.box(-8.6, 8.6, 0.0, 0.5, -9.6, 9.6, "DarkSteel")
    cb.box(-8.5, -6.5, 0.5, 13.2, -7.5, 7.5, "DarkSteel")
    cb.box( 6.5,  8.5, 0.5, 13.2, -7.5, 7.5, "DarkSteel")
    cb.box(-8.0,  8.0, 11.6, 13.6, -7.5, 7.5, "DarkSteel")
    return obj, cb.build(col)


def build_shredder(col):
    """Industrial Scrap Shredder (11.6W x 11.4H x 13.8L).
    Wide flared 8.4x8.4 top hopper with dual toothed steel rotor drums visible inside & front discharge chute.
    """
    b = MachineBuilder("MT_Gemini_Shredder")
    # Heavy steel frame & lower shredder housing
    b.box(-5.2, 5.2, 0.0, 1.0, -5.6, 5.6, "ConcreteBase")
    b.box(-4.6, 4.6, 1.0, 6.2, -4.6, 4.6, "MachineTeal")
    b.box(-4.8, 4.8, 1.0, 1.8, -4.8, 4.8, "DarkSteel")
    # Dual visible counter-rotating toothed steel drums inside chamber (y=5.6)
    for rx in (-1.6, 1.6):
        b.cyl((rx, 5.8, 0.0), (0, 0, 1), 1.25, 1.25, 7.4, 10, "BareMetal")
        for tz in (-2.6, -1.3, 0.0, 1.3, 2.6):
            b.cyl((rx, 5.8, tz), (0, 0, 1), 1.55, 1.55, 0.35, 8, "DarkSteel")
    # Flared 4-wall top feed hopper (y=6.2..11.2, open 8.4x8.4 mouth!)
    b.box(-5.6, 5.6, 6.2, 11.2, -5.6, -4.6, "MachineYellow")
    b.box(-5.6, 5.6, 6.2, 11.2,  4.6,  5.6, "MachineYellow")
    b.box(-5.6, -4.6, 6.2, 11.2, -4.6, 4.6, "MachineYellow")
    b.box( 4.6,  5.6, 6.2, 11.2, -4.6, 4.6, "MachineYellow")
    b.box(-5.8, 5.8, 10.8, 11.4, -5.8, -4.5, "DarkSteel")
    b.box(-5.8, 5.8, 10.8, 11.4,  4.5,  5.8, "DarkSteel")
    b.box(-5.8, -4.5, 10.8, 11.4, -4.5, 4.5, "DarkSteel")
    b.box( 4.5,  5.8, 10.8, 11.4, -4.5, 4.5, "DarkSteel")
    # Front sloped discharge chute (-Z) + side electric drive motor (+X)
    b.sloped_z(-2.6, 2.6, 1.2, 3.6, 0.4, -8.2, -4.4, "BareMetal")
    b.box(-2.8, -2.4, 1.4, 4.0, -8.2, -4.4, "DarkSteel")
    b.box( 2.4,  2.8, 1.4, 4.0, -8.2, -4.4, "DarkSteel")
    b.cyl((5.4, 3.4, 0.0), (1, 0, 0), 1.5, 1.5, 2.2, 10, "DarkSteel")
    # Polish Pass C: E-stop control box, rotor bearing pillow blocks, hopper gussets & top warning beacon
    b.box(-5.6, -4.6, 2.4, 5.4, -2.2, 2.2, "DarkSteel")
    b.box(-5.8, -5.5, 3.4, 4.8, -1.2, 1.2, "ScreenGlow")
    b.box(-5.8, -5.5, 2.6, 3.1, 1.2, 1.8, "MachineRed")
    for rx in (-1.6, 1.6):
        b.box(rx - 0.7, rx + 0.7, 4.9, 6.3, 4.6, 5.2, "BareMetal")
    b.cyl((5.2, 11.8, -5.2), (0, 1, 0), 0.38, 0.34, 0.8, 10, "MachineOrange")
    b.cyl((5.2, 12.3, -5.2), (0, 1, 0), 0.28, 0.24, 0.35, 10, "LampGlow")
    obj = b.build(col)

    cb = MachineBuilder("MT_Gemini_Shredder_Col")
    cb.box(-5.8, 5.8, 0.0, 6.2, -5.8, 5.8, "DarkSteel")
    cb.box(-5.8, 5.8, 6.2, 11.4, -5.8, -4.6, "DarkSteel")
    cb.box(-5.8, 5.8, 6.2, 11.4,  4.6,  5.8, "DarkSteel")
    cb.box(-5.8, -4.6, 6.2, 11.4, -4.6, 4.6, "DarkSteel")
    cb.box( 4.6,  5.8, 6.2, 11.4, -4.6, 4.6, "DarkSteel")
    return obj, cb.build(col)


def build_metal_press(col):
    """Hydraulic Metal Baler / Press (10.0W x 12.2H x 10.0L).
    Open 6.2x6.2 compression chamber, heavy vertical hydraulic ram, side control panel & eject tray.
    """
    b = MachineBuilder("MT_Gemini_MetalPress")
    b.box(-4.8, 4.8, 0.0, 1.4, -4.8, 4.8, "DarkSteel")
    b.box(-3.2, 3.2, 1.4, 1.7, -3.2, 3.2, "BareMetal")  # Baling anvil plate
    # Heavy C-frame side columns + top hydraulic head
    b.box(-4.8, -3.1, 1.4, 10.4, -3.2, 3.2, "MachineRed")
    b.box( 3.1,  4.8, 1.4, 10.4, -3.2, 3.2, "MachineRed")
    b.box(-5.0,  5.0, 9.6, 11.4, -3.6, 3.6, "DarkSteel")
    b.box(-5.0,  5.0, 9.4, 9.8,  -3.7, 3.7, "MachineYellow")
    # Central hydraulic cylinder & raised press platen (y=6.8..7.8 -> 5.1 clear height)
    b.cyl((0.0, 11.4, 0.0), (0, 1, 0), 1.15, 1.15, 2.0, 10, "MachineRed")
    b.cyl((0.0, 8.6, 0.0),  (0, 1, 0), 0.65, 0.65, 2.4, 10, "BareMetal")
    b.box(-2.9, 2.9, 6.8, 7.8, -2.9, 2.9, "DarkSteel")
    b.box(-3.0, 3.0, 6.6, 6.9, -3.0, 3.0, "MachineYellow")
    # Front bale eject tray (-Z) & operator console (+X)
    b.box(-2.8, 2.8, 0.6, 1.4, -5.0, -3.2, "BareMetal")
    b.box(4.8, 5.8, 1.4, 5.4, -1.6, 1.6, "DarkSteel")
    b.box(4.9, 5.9, 3.4, 4.8, -1.0, 1.0, "ScreenGlow")
    # Polish Pass C: side hydraulic feed hose, pressure gauge dial, anchor bolts & top beacon
    b.cyl((5.3, 7.6, 0.0), (0, 1, 0), 0.16, 0.16, 4.8, 8, "DarkRubber")
    b.box(3.4, 5.4, 9.8, 10.2, -0.25, 0.25, "BareMetal")
    b.cyl((5.85, 2.4, 0.0), (1, 0, 0), 0.42, 0.42, 0.18, 10, "BareMetal")
    b.cyl((4.2, 11.8, -2.8), (0, 1, 0), 0.34, 0.30, 0.75, 10, "MachineOrange")
    b.cyl((4.2, 12.25, -2.8), (0, 1, 0), 0.24, 0.22, 0.30, 10, "LampGlow")
    obj = b.build(col)

    cb = MachineBuilder("MT_Gemini_MetalPress_Col")
    cb.box(-5.0, 5.0, 0.0, 1.7, -5.0, 4.8, "DarkSteel")
    cb.box(-4.8, -3.1, 1.7, 11.4, -3.6, 3.6, "DarkSteel")
    cb.box( 3.1,  4.8, 1.7, 11.4, -3.6, 3.6, "DarkSteel")
    cb.box(-5.0,  5.0, 6.8, 12.2, -3.6, 3.6, "DarkSteel")
    return obj, cb.build(col)


def build_sorting_conveyor(col):
    """Industrial Sorting Conveyor (6.4W x 6.8H x 18.0L).
    16-stud moving rubber belt deck, steel legs, yellow side guide rails & overhead magnetic sorter arch.
    """
    b = MachineBuilder("MT_Gemini_SortingConveyor")
    # Steel support legs along length
    for lz in (-7.2, -2.4, 2.4, 7.2):
        b.box(-2.4, -1.9, 0.0, 2.6, lz - 0.3, lz + 0.3, "DarkSteel")
        b.box( 1.9,  2.4, 0.0, 2.6, lz - 0.3, lz + 0.3, "DarkSteel")
        b.box(-2.4,  2.4, 0.8, 1.2, lz - 0.2, lz + 0.2, "DarkSteel")
    # Main steel belt bed + continuous dark rubber belt + end rollers
    b.box(-2.5, 2.5, 2.4, 3.0, -8.4, 8.4, "MachineTeal")
    b.box(-2.0, 2.0, 3.0, 3.25, -8.6, 8.6, "DarkRubber")
    b.cyl((0.0, 2.85, -8.6), (1, 0, 0), 0.42, 0.42, 4.4, 10, "BareMetal")
    b.cyl((0.0, 2.85,  8.6), (1, 0, 0), 0.42, 0.42, 4.4, 10, "BareMetal")
    # Side guide rails (y=3.0..4.0)
    b.box(-2.6, -2.1, 3.0, 4.0, -8.4, 8.4, "MachineYellow")
    b.box( 2.1,  2.6, 3.0, 4.0, -8.4, 8.4, "MachineYellow")
    # Overhead Magnetic Sorter Scanner Arch at center (z=-1.5..1.5, clear height 2.8 above belt)
    b.box(-3.2, -2.4, 2.4, 6.6, -1.4, 1.4, "DarkSteel")
    b.box( 2.4,  3.2, 2.4, 6.6, -1.4, 1.4, "DarkSteel")
    b.box(-3.2,  3.2, 5.8, 6.8, -1.6, 1.6, "MachineOrange")
    b.box(-2.0,  2.0, 5.5, 5.9, -1.2, 1.2, "ScreenGlow")
    # Polish Pass C: under-belt drive motor, side E-stop box & scanner arch beacon
    b.cyl((0.0, 1.6, 5.2), (1, 0, 0), 0.65, 0.65, 2.4, 10, "DarkSteel")
    b.box(2.6, 3.4, 2.6, 4.2, -3.4, -2.0, "DarkSteel")
    b.box(3.3, 3.55, 3.1, 3.7, -2.9, -2.4, "MachineRed")
    b.cyl((0.0, 7.15, 0.0), (0, 1, 0), 0.36, 0.32, 0.65, 10, "LampGlow")
    obj = b.build(col)

    cb = MachineBuilder("MT_Gemini_SortingConveyor_Col")
    cb.box(-2.6, 2.6, 0.0, 3.25, -8.8, 8.8, "DarkSteel")
    cb.box(-3.2, 3.2, 5.8, 6.8, -1.6, 1.6, "DarkSteel")
    return obj, cb.build(col)


def build_restoration_bench(col):
    """Classic Car Parts Restoration Bench (12.4W x 9.2H x 7.4L).
    Heavy steel workbench big enough for engines/doors/hoods, overhead work light, tool pegboard & diagnostic screen.
    """
    b = MachineBuilder("MT_Gemini_RestorationBench")
    # Floor mat + 4 heavy legs + lower storage shelf
    b.box(-6.0, 6.0, 0.0, 0.18, -3.5, 3.5, "DarkRubber")
    for lx in (-5.4, 5.4):
        for lz in (-2.6, 2.6):
            b.box(lx - 0.3, lx + 0.3, 0.18, 3.4, lz - 0.3, lz + 0.3, "DarkSteel")
    b.box(-5.4, 5.4, 1.0, 1.25, -2.4, 2.4, "DarkSteel")
    # Heavy steel worktop (11.6 wide x 5.8 deep) + red tool drawer cabinet underneath
    b.box(-5.8, 5.8, 3.4, 3.85, -2.9, 2.9, "BareMetal")
    b.box(-5.4, -1.8, 1.25, 3.4, -2.4, 2.4, "MachineRed")
    # Steel bench vise on front-right corner
    b.box(3.8, 5.2, 3.85, 4.9, -2.8, -1.6, "MachineBlue")
    # Back tool pegboard wall + diagnostic CRT/LCD screen + overhead work light canopy
    b.box(-5.8, 5.8, 3.85, 8.6, 2.4, 2.9, "DarkSteel")
    b.box(-5.2, 1.4, 4.4, 7.8, 2.2, 2.45, "MachineBlue")  # Pegboard panel
    b.box(2.2, 5.2, 4.6, 7.2, 2.0, 2.45, "DarkSteel")     # Diagnostic monitor bezel
    b.box(2.4, 5.0, 4.8, 7.0, 1.9, 2.1,  "ScreenGlow")    # Diagnostic screen
    b.box(-5.8, 5.8, 8.6, 9.2, -1.8, 2.9, "DarkSteel")    # Overhead light hood
    b.box(-4.8, 4.8, 8.4, 8.65, -1.2, 1.0, "LampGlow")    # Bright work light strip
    # Polish Pass C: hanging wrenches on pegboard, cabinet drawer pulls, bench parts tray & oil can
    for wx, wh in ((-4.4, 1.8), (-3.4, 2.2), (-2.4, 1.6), (-1.4, 2.0), (-0.4, 1.5)):
        b.box(wx - 0.14, wx + 0.14, 7.4 - wh, 7.4, 2.05, 2.22, "BareMetal")
    for dy in (1.65, 2.25, 2.85):
        b.box(-5.0, -2.2, dy, dy + 0.14, -2.55, -2.38, "BareMetal")
    b.box(-4.6, -2.2, 3.85, 4.25, -1.8, 0.4, "MachineYellow")  # parts organizer tray
    b.cyl((-1.2, 4.45, -1.2), (0, 1, 0), 0.34, 0.28, 1.2, 8, "MachineRed")  # oil can
    obj = b.build(col)

    cb = MachineBuilder("MT_Gemini_RestorationBench_Col")
    cb.box(-6.0, 6.0, 0.0, 3.85, -3.2, 3.2, "DarkSteel")
    cb.box(-5.8, 5.8, 3.85, 9.2, 2.0, 2.9, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_Equipment"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_Machines_Batch7")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_crusher(col),
        build_dismantle_bay(col),
        build_shredder(col),
        build_metal_press(col),
        build_sorting_conveyor(col),
        build_restoration_bench(col),
    ]

    print("\n=== MT_Gemini_Machines_Batch7_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Machines_Batch7.blend"))


if __name__ == "__main__":
    main()
