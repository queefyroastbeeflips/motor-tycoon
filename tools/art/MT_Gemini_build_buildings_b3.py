#!/usr/bin/env python3
"""Motor Tycoon — Batch 3 (Enterable & Polished): Westfield Trader Row Part 2 & Fuel Station.

Spacious, walk-in enterable, architecturally unique buildings (1 unit = 1 stud, +Y up, -Z street front):
  1. MT_Gemini_CountyTrailerSales   (~32 x 18 x 24 studs) — Tan/timber ranch sales office + covered drive-through
                                      trailer hitching/display bay, braced posts, interior desk & hitch rack.
  2. MT_Gemini_WestfieldMotors      (~40 x 21 x 28 studs) — Glass-front auto showroom with interior display turntable,
                                      reception desk, open double entry + drive-in service bay with 2-post lift frame.
  3. MT_Gemini_WestfieldFuelStation (~34 x 17 x 26 studs) — Tall drive-through fuel canopy (12.5-stud truck clearance),
                                      2 raised pump islands with 4 dispensers & bollards + walk-in fuel kiosk.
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
    "TrailerTan":     (0.69, 0.59, 0.38, 0.76, 0.00),  # County Trailer Sales (176, 150, 96)
    "MotorsBlue":     (0.32, 0.42, 0.62, 0.46, 0.25),  # Westfield Motors dealership blue
    "FuelRed":        (0.76, 0.20, 0.18, 0.42, 0.15),  # Westfield Fuel canopy stripe
    "FuelCream":      (0.88, 0.85, 0.78, 0.68, 0.00),  # Fuel kiosk & trim
    "DarkTrim":       (0.14, 0.15, 0.18, 0.60, 0.40),
    "LightStone":     (0.80, 0.78, 0.72, 0.72, 0.00),
    "ConcreteFloor":  (0.56, 0.57, 0.56, 0.82, 0.00),
    "ShowroomTile":   (0.84, 0.85, 0.86, 0.35, 0.05),
    "WarmWood":       (0.49, 0.33, 0.20, 0.78, 0.00),
    "WindowGlass":    (0.50, 0.73, 0.85, 0.14, 0.12),
    "BareMetal":      (0.64, 0.67, 0.71, 0.34, 0.82),
    "HazardYellow":   (0.90, 0.73, 0.16, 0.48, 0.10),
    "SignBoard":      (0.16, 0.18, 0.22, 0.56, 0.20),
    "RoofMetal":      (0.24, 0.27, 0.32, 0.50, 0.55),
    "WarmLamp":       (0.98, 0.88, 0.54, 0.15, 0.00),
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


def build_county_trailer_sales(col):
    b = BuildingBuilder("MT_Gemini_CountyTrailerSales")
    W, D, T, y_fl = 16.0, 12.0, 0.9, 0.5
    b.box(-W, W, 0.0, y_fl, -D, D, "ConcreteFloor")
    for sx in (-12.5, -2.5):
        b.box(sx - 0.25, sx + 0.25, y_fl, y_fl + 0.1, -9.5, 9.5, "HazardYellow")

    ox0, ox1, oz0, oz1, oH = 1.5, 15.5, -9.5, 10.5, 13.0
    b.box(ox0, ox1, y_fl, oH, oz1 - T, oz1, "TrailerTan")
    b.box(ox1 - T, ox1, y_fl, oH, oz0, oz1 - T, "TrailerTan")
    b.box(ox0, ox0 + T, y_fl, 3.6, oz0, oz1 - T, "TrailerTan")
    b.box(ox0, ox0 + T, 8.6, oH, oz0, oz1 - T, "TrailerTan")
    b.box(ox0, ox0 + T, 3.6, 8.6, oz0, -4.5, "TrailerTan")
    b.box(ox0, ox0 + T, 3.6, 8.6,  4.5, oz1 - T, "TrailerTan")
    b.box(ox0 + 0.3, ox0 + 0.6, 3.6, 8.6, -4.5, 4.5, "WindowGlass")

    b.box(ox0, 5.0, y_fl, oH, oz0, oz0 + T, "TrailerTan")
    b.box(12.0, ox1, y_fl, oH, oz0, oz0 + T, "TrailerTan")
    b.box(5.0, 12.0, 9.5, oH, oz0, oz0 + T, "TrailerTan")
    b.box(4.8, 5.1, y_fl, 9.6, oz0 - 0.15, oz0 + T + 0.15, "WarmWood")
    b.box(11.9, 12.2, y_fl, 9.6, oz0 - 0.15, oz0 + T + 0.15, "WarmWood")
    b.box(4.8, 12.2, 9.4, 9.8, oz0 - 0.15, oz0 + T + 0.15, "WarmWood")

    b.box(ox0, ox1 + 0.15, y_fl, 2.2, oz1, oz1 + 0.15, "WarmWood")
    b.box(ox1, ox1 + 0.15, y_fl, 2.2, oz0, oz1, "WarmWood")

    b.sloped_x(ox0 - 0.8, 8.5, oH - 0.2, oH + 4.5, 0.55, oz0 - 1.2, oz1 + 1.0, "RoofMetal")
    b.sloped_x(8.5, ox1 + 0.8, oH + 4.5, oH - 0.2, 0.55, oz0 - 1.2, oz1 + 1.0, "RoofMetal")
    b.box(ox0 + 1.2, ox1 - 1.2, oH, oH + 2.2, oz0, oz0 + T, "TrailerTan")
    b.box(ox0 + 3.4, ox1 - 3.4, oH + 2.2, oH + 3.8, oz0, oz0 + T, "TrailerTan")
    b.box(ox0 + 1.2, ox1 - 1.2, oH, oH + 2.2, oz1 - T, oz1, "TrailerTan")

    for pz in (-10.5, 0.0, 10.5):
        b.box(-15.2, -14.2, y_fl, 12.6, pz - 0.5, pz + 0.5, "WarmWood")
        b.box(-15.4, -14.0, y_fl, 1.8, pz - 0.65, pz + 0.65, "DarkTrim")
    b.box(-15.2, -14.2, 11.8, 12.8, -11.0, 11.0, "WarmWood")
    b.sloped_x(-W - 0.6, ox0 + 0.5, 12.4, 14.2, 0.45, -D - 0.4, D + 0.4, "RoofMetal")

    b.box(-13.5, 13.5, 13.8, 16.8, -D + 0.2, -D + 0.9, "SignBoard")
    b.box(-13.8, 13.8, 13.5, 13.85, -D + 0.1, -D + 1.0, "WarmWood")
    b.box(-13.8, 13.8, 16.8, 17.15, -D + 0.1, -D + 1.0, "WarmWood")

    b.box(4.0, 13.0, y_fl, 3.8, 3.5, 5.6, "WarmWood")
    b.box(3.7, 13.3, 3.8, 4.1, 3.2, 5.9, "LightStone")
    b.box(13.2, 14.4, y_fl, 8.2, -4.0, 2.5, "DarkTrim")
    for hy in (2.2, 4.4, 6.6):
        b.box(13.0, 14.3, hy, hy + 0.25, -3.8, 2.3, "BareMetal")
    b.box(4.5, 12.5, 5.0, 9.2, oz1 - T - 0.3, oz1 - T, "SignBoard")

    # POLISH PASS A DETAILS: Bay overhead lights, hitch-ball display stubs, office monitor & AC unit
    for lz in (-5.5, 5.5):
        b.box(-8.5, -6.5, 12.0, 12.4, lz - 0.5, lz + 0.5, "DarkTrim")
        b.box(-8.3, -6.7, 11.85, 12.05, lz - 0.35, lz + 0.35, "WarmLamp")
    b.box(7.4, 9.6, 4.1, 5.4, 4.0, 4.8, "DarkTrim")
    b.box(7.6, 9.4, 4.3, 5.2, 3.85, 4.05, "ScreenGlow")
    b.box(6.0, 11.0, oH - 0.5, oH - 0.2, 0.0, 1.0, "WarmLamp")
    b.box(ox1, ox1 + 1.4, 4.5, 6.8, 2.0, 5.0, "BareMetal")
    for hz in (-2.5, 0.0, 2.5):
        b.box(12.6, 13.4, 2.45, 3.1, hz - 0.25, hz + 0.25, "HazardYellow")

    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_CountyTrailerSales_Col")
    cb.box(-W, W, 0.0, y_fl, -D, D, "DarkTrim")
    cb.box(ox0, ox1, y_fl, oH, oz1 - T, oz1, "DarkTrim")
    cb.box(ox1 - T, ox1, y_fl, oH, oz0, oz1 - T, "DarkTrim")
    cb.box(ox0, ox0 + T, y_fl, oH, oz0, oz1 - T, "DarkTrim")
    cb.box(ox0, 5.0, y_fl, oH, oz0, oz0 + T, "DarkTrim")
    cb.box(12.0, ox1, y_fl, oH, oz0, oz0 + T, "DarkTrim")
    cb.box(5.0, 12.0, 9.5, oH, oz0, oz0 + T, "DarkTrim")
    for pz in (-10.5, 0.0, 10.5):
        cb.box(-15.4, -14.0, y_fl, 12.6, pz - 0.6, pz + 0.6, "DarkTrim")
    cb.box(-W - 0.6, W + 0.6, 12.4, 17.5, -D - 0.4, D + 0.4, "DarkTrim")
    cb.box(4.0, 13.0, y_fl, 4.1, 3.5, 5.6, "DarkTrim")
    return obj, cb.build(col)


def build_westfield_motors(col):
    b = BuildingBuilder("MT_Gemini_WestfieldMotors")
    W, D, H, T, y_fl = 20.0, 14.0, 16.0, 1.0, 0.5
    b.box(-W - 0.4, W + 0.4, 0.0, y_fl, -D - 2.0, D + 0.4, "ConcreteFloor")
    b.box(-W + T, 5.0, y_fl, y_fl + 0.12, -D + T, D - T, "ShowroomTile")

    b.box(-W, W, y_fl, H, D - T, D, "LightStone")
    b.box(-W, -W + T, y_fl, H, 2.0, D - T, "LightStone")
    b.box( W - T, W,  y_fl, H, -D, D - T, "LightStone")

    b.box(4.5, 5.5, y_fl, H, -D + T, 2.0, "LightStone")
    b.box(4.5, 5.5, y_fl, H,  8.5, D - T, "LightStone")
    b.box(4.5, 5.5, 9.5,  H,  2.0,  8.5, "LightStone")

    b.box(-W, -W + T, y_fl, 2.0, -D, 2.0, "MotorsBlue")
    b.box(-W + 0.3, -W + 0.6, 2.0, 12.2, -D + 0.8, 2.0, "WindowGlass")
    b.box(-W, -W + T, 12.2, H, -D, 2.0, "MotorsBlue")

    b.box(-W, -10.0, y_fl, 2.0, -D, -D + T, "MotorsBlue")
    b.box(-W + 0.8, -10.0, 2.0, 12.2, -D + 0.3, -D + 0.6, "WindowGlass")
    b.box(-1.0, 4.5, y_fl, 2.0, -D, -D + T, "MotorsBlue")
    b.box(-1.0, 4.5, 2.0, 12.2, -D + 0.3, -D + 0.6, "WindowGlass")
    b.box(-W, 4.5, 12.2, H, -D, -D + T, "MotorsBlue")
    for cx in (-W + 0.4, -15.0, -10.0, -1.0, 4.8):
        b.box(cx - 0.35, cx + 0.35, y_fl, 12.4, -D - 0.15, -D + 0.85, "BareMetal")

    b.box(5.5, 7.0, y_fl, H, -D, -D + T, "LightStone")
    b.box(18.0, W,  y_fl, H, -D, -D + T, "LightStone")
    b.box(7.0, 18.0, 12.0, H, -D, -D + T, "LightStone")
    b.box(6.7, 18.3, 11.4, 12.6, -D - 0.6, -D + 0.4, "DarkTrim")

    b.box(-W - 1.2, W + 1.0, H, H + 1.6, -D - 3.2, D + 0.8, "DarkTrim")
    b.box(-W - 1.4, W + 1.2, H + 0.3, H + 1.3, -D - 3.4, -D - 2.9, "MotorsBlue")
    b.box(-W - 1.4, -W - 0.9, H + 0.3, H + 1.3, -D - 3.4, D + 0.8, "MotorsBlue")
    b.box(-16.0, 2.0, H + 1.6, H + 5.2, -D - 2.6, -D - 1.2, "SignBoard")
    b.box(-16.4, 2.4, H + 5.0, H + 5.5, -D - 2.8, -D - 1.0, "BareMetal")

    b.box(-16.5, -7.5, y_fl, 1.3, -3.5, 5.5, "DarkTrim")
    b.box(-16.2, -7.8, 1.3, 1.45, -3.2, 5.2, "ShowroomTile")
    b.box(-4.5, 3.2, y_fl, 3.9, 5.5, 7.6, "MotorsBlue")
    b.box(-4.8, 3.5, 3.9, 4.2, 5.2, 7.9, "ShowroomTile")
    for lx in (8.2, 16.6):
        b.box(lx - 0.45, lx + 0.45, y_fl, 11.8, -0.5, 0.5, "MotorsBlue")
    b.box(8.0, 16.8, 11.4, 12.1, -0.4, 0.4, "DarkTrim")
    b.box(8.5, 16.5, y_fl, 4.2, D - T - 2.4, D - T - 0.2, "FuelRed")

    # POLISH PASS A DETAILS: Showroom fascia downlights, rooftop HVAC, reception dual monitors & service compressor
    for lx in (-14.0, -5.5, 12.5):
        b.box(lx - 1.4, lx + 1.4, H - 0.15, H + 0.05, -D - 2.2, -D - 1.4, "WarmLamp")
    b.box(9.0, 15.5, H + 1.6, H + 3.8, 3.0, 8.5, "BareMetal")
    b.box(9.3, 15.2, H + 3.8, H + 4.1, 3.3, 8.2, "DarkTrim")
    # Showroom interior ceiling light strips & reception monitors
    for lz in (-4.5, 4.5):
        b.box(-15.0, 1.5, H - 0.6, H - 0.25, lz - 0.45, lz + 0.45, "WarmLamp")
    for mx in (-3.0, 0.2):
        b.box(mx, mx + 1.8, 4.2, 5.4, 6.0, 6.6, "DarkTrim")
        b.box(mx + 0.15, mx + 1.65, 4.35, 5.25, 5.85, 6.05, "ScreenGlow")
    # Service bay air compressor tank & workbench vice
    b.box(17.2, 18.8, y_fl, 4.6, 5.0, 7.2, "MotorsBlue")
    b.box(17.5, 18.5, 4.6, 5.4, 5.4, 6.8, "DarkTrim")

    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_WestfieldMotors_Col")
    cb.box(-W - 0.4, W + 0.4, 0.0, y_fl, -D - 2.0, D + 0.4, "DarkTrim")
    cb.box(-W, W, y_fl, H, D - T, D, "DarkTrim")
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkTrim")
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkTrim")
    cb.box(4.5, 5.5, y_fl, H, -D + T, 2.0, "DarkTrim")
    cb.box(4.5, 5.5, y_fl, H,  8.5, D - T, "DarkTrim")
    cb.box(-W, -10.0, y_fl, H, -D, -D + T, "DarkTrim")
    cb.box(-1.0, 7.0, y_fl, H, -D, -D + T, "DarkTrim")
    cb.box(18.0, W,   y_fl, H, -D, -D + T, "DarkTrim")
    cb.box(-10.0, -1.0, 12.2, H, -D, -D + T, "DarkTrim")
    cb.box(7.0, 18.0, 12.0, H, -D, -D + T, "DarkTrim")
    cb.box(-W - 1.2, W + 1.0, H, H + 1.8, -D - 3.2, D + 0.8, "DarkTrim")
    cb.box(-4.5, 3.2, y_fl, 4.2, 5.5, 7.6, "DarkTrim")
    return obj, cb.build(col)


def build_westfield_fuel_station(col):
    b = BuildingBuilder("MT_Gemini_WestfieldFuelStation")
    W, D, y_fl, cH = 17.0, 13.0, 0.4, 13.0
    b.box(-W, W, 0.0, y_fl, -D, D, "ConcreteFloor")

    b.box(-W - 0.5, W + 0.5, cH, cH + 2.4, -D - 0.5, 2.5, "FuelCream")
    b.box(-W - 0.7, W + 0.7, cH + 0.3, cH + 1.3, -D - 0.7, -D - 0.3, "FuelRed")
    b.box(-W - 0.7, W + 0.7, cH + 0.3, cH + 1.3, 2.3, 2.7, "FuelRed")
    b.box(-W - 0.7, -W - 0.3, cH + 0.3, cH + 1.3, -D - 0.7, 2.7, "FuelRed")
    b.box( W + 0.3,  W + 0.7, cH + 0.3, cH + 1.3, -D - 0.7, 2.7, "FuelRed")
    b.box(-9.0, 9.0, cH + 2.4, cH + 4.4, -D - 0.4, -D + 0.4, "SignBoard")

    for ix in (-9.0, 9.0):
        b.box(ix - 2.0, ix + 2.0, y_fl, y_fl + 0.6, -10.2, -0.2, "LightStone")
        for cz in (-8.5, -1.9):
            b.box(ix - 0.55, ix + 0.55, y_fl + 0.6, cH, cz - 0.55, cz + 0.55, "BareMetal")
            b.box(ix - 0.65, ix + 0.65, y_fl + 0.6, 3.2, cz - 0.65, cz + 0.65, "FuelRed")
        for pz in (-6.5, -3.9):
            b.box(ix - 0.9, ix + 0.9, y_fl + 0.6, 6.2, pz - 0.7, pz + 0.7, "FuelCream")
            b.box(ix - 0.95, ix + 0.95, 5.4, 6.4, pz - 0.75, pz + 0.75, "FuelRed")
            b.box(ix - 1.0, ix + 1.0, 3.4, 4.8, pz - 0.5, pz + 0.5, "SignBoard")
        for bz in (-9.8, -0.6):
            b.box(ix - 0.25, ix + 0.25, y_fl + 0.6, 3.4, bz - 0.25, bz + 0.25, "HazardYellow")

    kx0, kx1, kz0, kz1, kH, T = -11.5, 11.5, 3.5, 12.5, 11.5, 0.9
    b.box(kx0, kx1, y_fl, kH, kz1 - T, kz1, "FuelCream")
    b.box(kx0, kx0 + T, y_fl, kH, kz0, kz1 - T, "FuelCream")
    b.box(kx1 - T, kx1, y_fl, kH, kz0, kz1 - T, "FuelCream")
    b.box(kx0, -3.0, y_fl, 2.8, kz0, kz0 + T, "FuelCream")
    b.box( 3.0, kx1, y_fl, 2.8, kz0, kz0 + T, "FuelCream")
    b.box(kx0, kx1, 9.0, kH, kz0, kz0 + T, "FuelCream")
    b.box(kx0 + 0.8, -3.2, 2.8, 8.8, kz0 + 0.3, kz0 + 0.6, "WindowGlass")
    b.box( 3.2, kx1 - 0.8, 2.8, 8.8, kz0 + 0.3, kz0 + 0.6, "WindowGlass")
    b.box(-3.2, -2.9, y_fl, 9.0, kz0 - 0.1, kz0 + T + 0.1, "DarkTrim")
    b.box( 2.9,  3.2, y_fl, 9.0, kz0 - 0.1, kz0 + T + 0.1, "DarkTrim")
    b.box(kx0 - 0.6, kx1 + 0.6, kH, kH + 1.0, kz0 - 0.6, kz1 + 0.6, "DarkTrim")
    b.box(kx0 - 0.7, kx1 + 0.7, kH - 0.4, kH + 0.4, kz0 - 0.7, kz0, "FuelRed")
    b.box(-9.2, -3.8, y_fl, 3.6, 6.2, 8.2, "FuelRed")
    b.box(-9.4, -3.6, 3.6, 3.9, 6.0, 8.4, "FuelCream")
    b.box(2.5, 9.8, y_fl, 7.8, kz1 - T - 2.0, kz1 - T - 0.2, "DarkTrim")
    b.box(2.8, 9.5, 1.2, 7.2, kz1 - T - 2.1, kz1 - T - 1.9, "WindowGlass")

    # POLISH PASS A DETAILS: Canopy recessed light panels, island trash/wash bins, kiosk AC & POS monitor
    for lx in (-9.0, 0.0, 9.0):
        for lz in (-8.0, -2.5):
            b.box(lx - 1.6, lx + 1.6, cH - 0.18, cH + 0.04, lz - 1.1, lz + 1.1, "WarmLamp")
    for ix in (-9.0, 9.0):
        b.box(ix - 0.7, ix + 0.7, y_fl + 0.6, 3.2, -1.6, -0.6, "DarkTrim")
        b.box(ix - 0.75, ix + 0.75, 3.0, 3.35, -1.65, -0.55, "FuelRed")
    b.box(-6.0, -2.0, kH + 1.0, kH + 2.8, 6.5, 10.5, "BareMetal")
    b.box(-7.5, -5.5, 3.9, 5.1, 6.8, 7.4, "DarkTrim")
    b.box(-7.3, -5.7, 4.05, 4.95, 6.65, 6.85, "ScreenGlow")
    b.box(-6.0, 6.0, kH - 0.5, kH - 0.2, 7.5, 8.3, "WarmLamp")

    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_WestfieldFuelStation_Col")
    cb.box(-W, W, 0.0, y_fl, -D, D, "DarkTrim")
    cb.box(-W - 0.5, W + 0.5, cH, cH + 2.4, -D - 0.5, 2.5, "DarkTrim")
    for ix in (-9.0, 9.0):
        cb.box(ix - 2.0, ix + 2.0, y_fl, 6.4, -10.2, -0.2, "DarkTrim")
        for cz in (-8.5, -1.9):
            cb.box(ix - 0.65, ix + 0.65, 6.4, cH, cz - 0.65, cz + 0.65, "DarkTrim")
    cb.box(kx0, kx1, y_fl, kH, kz1 - T, kz1, "DarkTrim")
    cb.box(kx0, kx0 + T, y_fl, kH, kz0, kz1 - T, "DarkTrim")
    cb.box(kx1 - T, kx1, y_fl, kH, kz0, kz1 - T, "DarkTrim")
    cb.box(kx0, -3.0, y_fl, kH, kz0, kz0 + T, "DarkTrim")
    cb.box( 3.0, kx1, y_fl, kH, kz0, kz0 + T, "DarkTrim")
    cb.box(-3.0, 3.0, 9.0, kH, kz0, kz0 + T, "DarkTrim")
    cb.box(kx0 - 0.6, kx1 + 0.6, kH, kH + 1.0, kz0 - 0.6, kz1 + 0.6, "DarkTrim")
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
    col = bpy.data.collections.new("MT_Gemini_Buildings_Batch3")
    bpy.context.scene.collection.children.link(col)

    t_obj, t_col = build_county_trailer_sales(col)
    m_obj, m_col = build_westfield_motors(col)
    f_obj, f_col = build_westfield_fuel_station(col)

    for c_obj in (t_col, m_col, f_col):
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))

    print("\n=== MT_Gemini_Buildings_Batch3_Report ===")
    for obj in (t_obj, m_obj, f_obj):
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Buildings_Batch3.blend"))


if __name__ == "__main__":
    main()
