#!/usr/bin/env python3
"""Motor Tycoon — Batch 4 (Enterable & Polished): Ironworks District Buildings.

Spacious, walk-in enterable, architecturally unique industrial structures (1 unit = 1 stud, +Y up, -Z front):
  1. MT_Gemini_IndustrialBuyerOffice (~40 x 19 x 30 studs) — Heavy industrial materials buyer HQ,
       brushed concrete & dark steel cladding, cantilevered entrance canopy, open 8x9.5 double entry,
       walk-in lobby with armored steel weigh/payout counter, sample ingot display & back vault door.
  2. MT_Gemini_IronworksGateHouse    (~38 x 22 x 16 studs) — Walk-in security gate booth (interior desk &
       360° observation windows) linked to a heavy steel district gantry arch (20-stud wide x 15-stud tall
       truck clearance), blank overhead district signboard, and raised yellow/black barrier arm.
  3. MT_Gemini_IronworksWarehouse    (~48 x 22 x 32 studs) — Walk-in modular freight warehouse with raised
       loading dock, rubber truck bumpers, side access stairs, 3 wide open roller-door bays (retracted slats),
       interior heavy steel pallet racking, dispatcher booth, and skylight industrial roof.
"""

import os
import sys
import bpy
import bmesh
from mathutils import Vector


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


PALETTE = {
    "IndustrialGray": (0.36, 0.39, 0.43, 0.60, 0.42),
    "CorrugatedBlue": (0.24, 0.34, 0.42, 0.56, 0.45),
    "DarkSteel":      (0.14, 0.16, 0.19, 0.54, 0.55),
    "ConcreteWall":   (0.64, 0.64, 0.61, 0.80, 0.00),
    "ConcreteFloor":  (0.52, 0.53, 0.52, 0.84, 0.00),
    "BareMetal":      (0.64, 0.67, 0.71, 0.34, 0.84),
    "RustAccent":     (0.54, 0.28, 0.17, 0.76, 0.35),
    "SafetyOrange":   (0.88, 0.42, 0.12, 0.46, 0.10),
    "HazardYellow":   (0.92, 0.74, 0.16, 0.48, 0.10),
    "WindowGlass":    (0.48, 0.70, 0.80, 0.16, 0.12),
    "SignBoard":      (0.15, 0.17, 0.21, 0.56, 0.20),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.15, 0.00),
    "ScreenGlow":     (0.22, 0.86, 0.62, 0.18, 0.00),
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


class BuildingBuilder:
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

    def sloped_x(self, x0, x1, y_x0, y_x1, thick, z0, z1, mat_key):
        pts = [
            (x0, y_x0, z0), (x1, y_x1, z0), (x1, y_x1, z1), (x0, y_x0, z1),
            (x0, y_x0 - thick, z0), (x1, y_x1 - thick, z0), (x1, y_x1 - thick, z1), (x0, y_x0 - thick, z1),
        ]
        vs = [self.bm.verts.new(to_blender(*p)) for p in pts]
        mi = self._mi(mat_key)
        for q in ((0,1,2,3), (4,7,6,5), (0,4,5,1), (1,5,6,2), (2,6,7,3), (3,7,4,0)):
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


def build_industrial_buyer_office(col):
    b = BuildingBuilder("MT_Gemini_IndustrialBuyerOffice")
    W, D, H, T, y_fl = 19.0, 14.0, 16.0, 1.0, 0.6
    b.box(-W - 0.6, W + 0.6, 0.0, y_fl, -D - 3.0, D + 0.6, "ConcreteFloor")
    b.box(-5.5, 5.5, 0.0, 0.32, -D - 4.2, -D - 3.0, "ConcreteWall")

    b.box(-W, W, y_fl, H, D - T, D, "ConcreteWall")
    b.box(-W, -W + T, y_fl, H, -D, D - T, "ConcreteWall")
    b.box( W - T, W,  y_fl, H, -D, D - T, "ConcreteWall")
    b.box(-W - 0.2, W + 0.2, 11.8, H, -D - 0.2, D + 0.2, "IndustrialGray")
    for fx in (-18.6, -12.0, 12.0, 18.6):
        b.box(fx - 0.45, fx + 0.45, y_fl, H + 0.5, -D - 0.6, -D + 0.2, "DarkSteel")

    b.box(-W + T, -4.0, y_fl, 4.2, -D, -D + T, "ConcreteWall")
    b.box( 4.0,  W - T, y_fl, 4.2, -D, -D + T, "ConcreteWall")
    b.box(-W + T, W - T, 10.1, 11.8, -D, -D + T, "ConcreteWall")
    b.box(-W + T, -15.5, 4.2, 10.1, -D, -D + T, "ConcreteWall")
    b.box( 15.5,  W - T, 4.2, 10.1, -D, -D + T, "ConcreteWall")
    b.box(-6.0, -4.0, 4.2, 10.1, -D, -D + T, "ConcreteWall")
    b.box( 4.0,  6.0, 4.2, 10.1, -D, -D + T, "ConcreteWall")
    for wx0, wx1 in ((-15.5, -6.0), (6.0, 15.5)):
        b.box(wx0, wx1, 4.2, 9.8, -D + 0.3, -D + 0.6, "WindowGlass")
        b.box(wx0 - 0.2, wx1 + 0.2, 3.8, 4.2, -D - 0.5, -D + 0.4, "DarkSteel")

    b.box(-7.5, 7.5, 10.2, 11.1, -D - 4.5, -D, "DarkSteel")
    b.box(-7.7, 7.7, 10.4, 10.9, -D - 4.7, -D - 4.4, "SafetyOrange")
    b.box(-13.5, 13.5, 12.6, 15.4, -D - 0.7, -D - 0.2, "SignBoard")
    b.box(-13.7, 13.7, 12.3, 12.6, -D - 0.8, -D - 0.2, "SafetyOrange")

    b.box(-W - 0.5, W + 0.5, H, H + 1.0, -D - 0.5, D + 0.5, "DarkSteel")
    b.box(-13.0, -7.0, H + 1.0, H + 3.4, 3.0, 8.5, "BareMetal")
    b.box(  7.0, 13.0, H + 1.0, H + 3.4, 3.0, 8.5, "BareMetal")

    b.box(-9.5, 9.5, y_fl, 4.2, 3.5, 5.8, "DarkSteel")
    b.box(-9.8, 9.8, 4.2, 4.5, 3.2, 6.1, "BareMetal")
    b.box(-8.5, 8.5, 4.5, 5.2, 3.4, 3.7, "SafetyOrange")
    b.box(-3.6, 3.6, y_fl, 9.2, D - T - 0.6, D - T, "DarkSteel")
    b.box(-2.8, 2.8, y_fl + 0.4, 8.4, D - T - 0.85, D - T - 0.5, "BareMetal")
    for tx in (-14.5, 14.5):
        b.box(tx - 2.2, tx + 2.2, y_fl, 3.2, -3.5, 2.5, "IndustrialGray")
        b.box(tx - 1.4, tx + 1.4, 3.2, 4.0, -2.5, 1.5, "RustAccent")
        b.box(tx - 1.0, tx + 1.0, 4.0, 4.5, -1.8, 0.8, "BareMetal")  # stacked ingot bar

    # Polish Pass B: Canopy floodlights, entry bollards, roof ducts, POS monitors, vault wheel & ceiling lights
    for lx in (-5.0, 0.0, 5.0):
        b.box(lx - 0.9, lx + 0.9, 10.0, 10.22, -D - 3.6, -D - 2.6, "WarmLamp")
    for bx in (-6.2, 6.2):
        b.box(bx - 0.3, bx + 0.3, y_fl, 3.4, -D - 2.6, -D - 2.0, "SafetyOrange")
    for sx in (-10.0, 0.0, 10.0):
        b.box(sx - 0.25, sx + 0.25, 12.6, 15.4, -D - 0.25, -D, "DarkSteel")
    b.box(-7.0, 7.0, H + 1.4, H + 2.4, 5.2, 6.4, "DarkSteel")  # roof HVAC manifold duct
    for mx in (-4.5, 4.5):
        b.box(mx - 1.1, mx + 1.1, 4.5, 6.2, 4.4, 4.8, "DarkSteel")
        b.box(mx - 0.9, mx + 0.9, 4.7, 6.0, 4.3, 4.5, "ScreenGlow")
    b.box(-0.5, 0.5, 4.1, 5.1, D - T - 1.15, D - T - 0.85, "HazardYellow")  # vault wheel
    b.box(3.8, 4.6, 4.8, 5.8, D - T - 0.3, D - T, "ScreenGlow")             # vault keypad
    for lz in (-5.0, 3.0):
        b.box(-10.0, 10.0, H - 0.45, H - 0.1, lz - 0.5, lz + 0.5, "WarmLamp")
    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_IndustrialBuyerOffice_Col")
    cb.box(-W - 0.6, W + 0.6, 0.0, y_fl, -D - 3.0, D + 0.6, "DarkSteel")
    cb.box(-W, W, y_fl, H, D - T, D, "DarkSteel")
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkSteel")
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkSteel")
    cb.box(-W + T, -4.0, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box( 4.0,  W - T, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box(-4.0,   4.0, 10.1, H, -D, -D + T, "DarkSteel")
    cb.box(-W - 0.5, W + 0.5, H, H + 1.2, -D - 0.5, D + 0.5, "DarkSteel")
    cb.box(-9.5, 9.5, y_fl, 4.5, 3.5, 5.8, "DarkSteel")
    return obj, cb.build(col)


def build_ironworks_gatehouse(col):
    b = BuildingBuilder("MT_Gemini_IronworksGateHouse")
    y_fl = 0.5
    b.box(-19.2, -15.8, 0.0, 2.5, -3.2, 3.2, "ConcreteWall")
    b.box(-18.6, -16.4, 2.5, 18.0, -2.2, 2.2, "DarkSteel")
    b.box(-18.8, -16.2, 2.5, 3.6, -2.4, 2.4, "HazardYellow")

    b.box(3.8, 7.2, 0.0, 2.5, -3.2, 3.2, "ConcreteWall")
    b.box(4.4, 6.6, 2.5, 18.0, -2.2, 2.2, "DarkSteel")
    b.box(4.2, 6.8, 2.5, 3.6, -2.4, 2.4, "HazardYellow")

    b.box(-19.2, 7.2, 15.8, 17.8, -2.0, 2.0, "DarkSteel")
    b.box(-15.5, 3.5, 17.2, 21.4, -2.4, -1.6, "SignBoard")
    b.box(-15.8, 3.8, 16.9, 17.25, -2.6, -1.5, "SafetyOrange")
    b.box(-15.8, 3.8, 21.4, 21.75, -2.6, -1.5, "SafetyOrange")

    b.box(2.0, 3.6, 0.0, 4.2, -0.8, 0.8, "SafetyOrange")
    b.sloped_x(-5.5, 2.6, 11.2, 3.6, 0.45, -0.25, 0.25, "HazardYellow")

    bx0, bx1, bz0, bz1, bH, T = 7.0, 19.0, -7.0, 7.0, 11.5, 0.8
    b.box(bx0 - 0.5, bx1 + 0.5, 0.0, y_fl, bz0 - 0.5, bz1 + 0.5, "ConcreteFloor")
    b.box(bx0, bx1, y_fl, 4.0, bz1 - T, bz1, "IndustrialGray")
    b.box(bx1 - T, bx1, y_fl, 4.0, bz0, bz1 - T, "IndustrialGray")
    b.box(bx0, bx0 + T, y_fl, 4.0, bz0, bz1 - T, "IndustrialGray")
    b.box(bx0, 10.5, y_fl, bH, bz0, bz0 + T, "IndustrialGray")
    b.box(15.5, bx1, y_fl, bH, bz0, bz0 + T, "IndustrialGray")
    b.box(10.5, 15.5, 9.0, bH, bz0, bz0 + T, "IndustrialGray")

    b.box(bx0 + 0.25, bx0 + 0.55, 4.0, 9.2, bz0 + T, bz1 - T, "WindowGlass")
    b.box(bx1 - 0.55, bx1 - 0.25, 4.0, 9.2, bz0 + T, bz1 - T, "WindowGlass")
    b.box(bx0 + T, bx1 - T, 4.0, 9.2, bz1 - 0.55, bz1 - 0.25, "WindowGlass")
    for cx in (bx0, bx1 - T):
        for cz in (bz0, bz1 - T):
            b.box(cx, cx + T, 4.0, bH, cz, cz + T, "DarkSteel")
    b.box(bx0, bx1, 9.2, bH, bz0, bz1, "DarkSteel")
    b.sloped_z(bx0 - 1.2, bx1 + 1.2, bH + 1.2, bH + 0.2, 0.55, bz0 - 1.5, bz1 + 1.2, "DarkSteel")
    b.box(bx0 - 1.3, bx1 + 1.3, bH + 0.6, bH + 1.0, bz0 - 1.6, bz0 - 1.3, "HazardYellow")
    b.box(bx0 + T + 0.2, bx0 + T + 2.6, y_fl, 3.6, -4.5, 4.5, "DarkSteel")
    b.box(bx0 + T + 0.3, bx0 + T + 2.4, 3.6, 4.4, -2.5, 2.5, "BareMetal")

    # Polish Pass B: Gantry downlights, warning beacon, roof AC/antenna, booth bollards & security monitor
    for lx in (-11.0, -1.0):
        b.box(lx - 1.4, lx + 1.4, 15.5, 15.85, -0.8, 0.8, "WarmLamp")
    b.box(4.8, 6.2, 18.0, 19.2, -0.7, 0.7, "SafetyOrange")
    b.box(5.0, 6.0, 19.2, 19.8, -0.5, 0.5, "WarmLamp")
    b.box(14.0, 17.5, bH + 0.6, bH + 2.4, 1.5, 4.8, "BareMetal")            # booth rooftop AC
    b.box(17.6, 17.9, bH + 0.6, bH + 5.2, 5.2, 5.5, "BareMetal")            # comms mast
    for bz in (-7.6, 7.6):
        b.box(6.4, 7.0, y_fl, 3.2, bz - 0.3, bz + 0.3, "HazardYellow")
    b.box(bx0 + T + 0.5, bx0 + T + 1.6, 4.4, 5.8, -1.4, 1.4, "DarkSteel")
    b.box(bx0 + T + 1.5, bx0 + T + 1.7, 4.6, 5.6, -1.1, 1.1, "ScreenGlow")
    b.box(11.0, 15.0, bH - 0.5, bH - 0.15, -1.5, 1.5, "WarmLamp")
    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_IronworksGateHouse_Col")
    cb.box(-19.2, -15.8, 0.0, 18.0, -3.2, 3.2, "DarkSteel")
    cb.box(3.8, 7.2, 0.0, 18.0, -3.2, 3.2, "DarkSteel")
    cb.box(-19.2, 7.2, 15.8, 21.8, -2.4, 2.0, "DarkSteel")
    cb.box(bx0 - 0.5, bx1 + 0.5, 0.0, y_fl, bz0 - 0.5, bz1 + 0.5, "DarkSteel")
    cb.box(bx0, bx1, y_fl, bH, bz1 - T, bz1, "DarkSteel")
    cb.box(bx1 - T, bx1, y_fl, bH, bz0, bz1 - T, "DarkSteel")
    cb.box(bx0, bx0 + T, y_fl, bH, bz0, bz1 - T, "DarkSteel")
    cb.box(bx0, 10.5, y_fl, bH, bz0, bz0 + T, "DarkSteel")
    cb.box(15.5, bx1, y_fl, bH, bz0, bz0 + T, "DarkSteel")
    cb.box(10.5, 15.5, 9.0, bH, bz0, bz0 + T, "DarkSteel")
    cb.box(bx0 - 1.2, bx1 + 1.2, bH, bH + 1.2, bz0 - 1.5, bz1 + 1.2, "DarkSteel")
    return obj, cb.build(col)


def build_ironworks_warehouse(col):
    b = BuildingBuilder("MT_Gemini_IronworksWarehouse")
    W, D, H, T, y_dock = 24.0, 15.0, 17.5, 1.0, 2.6
    b.box(-W - 0.5, W + 0.5, 0.0, y_dock, -D - 4.5, D + 0.5, "ConcreteFloor")
    b.box(-W - 0.5, W + 0.5, y_dock - 0.45, y_dock + 0.05, -D - 4.65, -D - 4.45, "HazardYellow")
    for bx in (-19.0, -13.0, -3.0, 3.0, 13.0, 19.0):
        b.box(bx - 0.8, bx + 0.8, 0.8, y_dock - 0.2, -D - 5.2, -D - 4.5, "DarkRubber")
    for step in range(4):
        sh = (step + 1) * (y_dock / 4.0)
        sz0 = -D - 4.5 - (4 - step) * 0.9
        b.box(-23.5, -18.5, 0.0, sh, sz0, sz0 + 0.95, "ConcreteWall")

    b.box(-W, W, y_dock, H, D - T, D, "CorrugatedBlue")
    b.box(-W, -W + T, y_dock, H, -D, D - T, "CorrugatedBlue")
    b.box( W - T, W,  y_dock, H, -D, D - T, "CorrugatedBlue")
    for cx in (-W, -8.0, 8.0, W - 0.8):
        b.box(cx - 0.2, cx + 1.0, y_dock, H + 0.4, -D - 0.4, -D + 0.4, "DarkSteel")
        b.box(cx - 0.2, cx + 1.0, y_dock, H + 0.4,  D - 0.4,  D + 0.4, "DarkSteel")

    b.box(-W, W, y_dock + 10.5, H, -D, -D + T, "CorrugatedBlue")
    for px0, px1 in ((-W, -21.0), (-11.0, -5.0), (5.0, 11.0), (21.0, W)):
        b.box(px0, px1, y_dock, y_dock + 10.5, -D, -D + T, "CorrugatedBlue")
    for bay_x in (-16.0, 0.0, 16.0):
        b.box(bay_x - 5.3, bay_x + 5.3, y_dock + 10.0, y_dock + 11.4, -D - 0.6, -D + 0.5, "DarkSteel")
        b.box(bay_x - 5.0, bay_x + 5.0, y_dock + 9.2, y_dock + 10.0, -D + 0.1, -D + 0.4, "BareMetal")

    b.sloped_z(-W - 0.4, W + 0.4, H - 3.0, H - 1.8, 0.4, -D - 5.0, -D, "DarkSteel")
    b.box(-14.0, 14.0, H - 1.6, H + 1.4, -D - 0.6, -D - 0.1, "SignBoard")
    b.box(-14.2, 14.2, H - 1.9, H - 1.6, -D - 0.7, -D - 0.1, "HazardYellow")
    b.sloped_x(-W - 0.8, 0.0, H - 0.2, H + 4.2, 0.6, -D - 0.6, D + 0.6, "DarkSteel")
    b.sloped_x( 0.0, W + 0.8, H + 4.2, H - 0.2, 0.6, -D - 0.6, D + 0.6, "DarkSteel")
    b.box(-2.5, 2.5, H + 3.8, H + 4.6, -D + 2.0, D - 2.0, "WindowGlass")

    for rx in (-17.5, 17.5):
        for rz in (-5.0, 2.0, 9.0):
            b.box(rx - 3.2, rx + 3.2, y_dock, y_dock + 9.2, rz - 0.3, rz + 0.3, "DarkSteel")
        for ry in (y_dock + 3.0, y_dock + 6.2, y_dock + 9.0):
            b.box(rx - 3.2, rx + 3.2, ry, ry + 0.35, -5.2, 9.2, "SafetyOrange")
    b.box(-5.5, 5.5, y_dock, y_dock + 3.6, D - T - 4.2, D - T - 2.0, "DarkSteel")
    b.box(-5.7, 5.7, y_dock + 3.6, y_dock + 3.9, D - T - 4.4, D - T - 1.8, "BareMetal")

    # Polish Pass B: Dock handrails, bay floodlights, stocked rack pallets, dispatch monitor & ceiling lights
    b.box(-23.6, -23.3, 0.8, y_dock + 2.8, -D - 8.2, -D - 4.5, "HazardYellow")
    b.box(-18.7, -18.4, 0.8, y_dock + 2.8, -D - 8.2, -D - 4.5, "HazardYellow")
    for bay_x in (-16.0, 0.0, 16.0):
        b.box(bay_x - 1.8, bay_x + 1.8, y_dock + 11.4, y_dock + 11.8, -D - 1.2, -D - 0.4, "WarmLamp")
    for rx in (-17.5, 17.5):
        for ry in (y_dock + 3.35, y_dock + 6.55):
            for rz in (-3.0, 4.0):
                b.box(rx - 2.4, rx + 2.4, ry, ry + 2.0, rz - 2.0, rz + 2.0, "RustAccent")
                b.box(rx - 2.5, rx + 2.5, ry, ry + 0.3, rz - 2.1, rz + 2.1, "BareMetal")
    b.box(-1.6, 1.6, y_dock + 3.9, y_dock + 5.6, D - T - 3.3, D - T - 2.9, "DarkSteel")
    b.box(-1.4, 1.4, y_dock + 4.1, y_dock + 5.4, D - T - 3.4, D - T - 3.2, "ScreenGlow")
    for lz in (-6.0, 4.0):
        b.box(-14.0, 14.0, H - 0.5, H - 0.1, lz - 0.6, lz + 0.6, "WarmLamp")
    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_IronworksWarehouse_Col")
    cb.box(-W - 0.5, W + 0.5, 0.0, y_dock, -D - 4.5, D + 0.5, "DarkSteel")
    for step in range(4):
        sh = (step + 1) * (y_dock / 4.0)
        sz0 = -D - 4.5 - (4 - step) * 0.9
        cb.box(-23.5, -18.5, 0.0, sh, sz0, sz0 + 0.95, "DarkSteel")
    cb.box(-W, W, y_dock, H, D - T, D, "DarkSteel")
    cb.box(-W, -W + T, y_dock, H, -D, D - T, "DarkSteel")
    cb.box( W - T, W,  y_dock, H, -D, D - T, "DarkSteel")
    cb.box(-W, W, y_dock + 10.5, H, -D, -D + T, "DarkSteel")
    for px0, px1 in ((-W, -21.0), (-11.0, -5.0), (5.0, 11.0), (21.0, W)):
        cb.box(px0, px1, y_dock, y_dock + 10.5, -D, -D + T, "DarkSteel")
    cb.box(-W - 0.8, W + 0.8, H, H + 4.4, -D - 0.6, D + 0.6, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_Buildings"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_Buildings_Batch4")
    bpy.context.scene.collection.children.link(col)

    b_obj, b_col = build_industrial_buyer_office(col)
    g_obj, g_col = build_ironworks_gatehouse(col)
    w_obj, w_col = build_ironworks_warehouse(col)

    for c_obj in (b_col, g_col, w_col):
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))

    print("\n=== MT_Gemini_Buildings_Batch4_Report ===")
    for obj in (b_obj, g_obj, w_obj):
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Buildings_Batch4.blend"))


if __name__ == "__main__":
    main()
