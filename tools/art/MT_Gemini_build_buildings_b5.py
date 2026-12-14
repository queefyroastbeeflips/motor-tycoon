#!/usr/bin/env python3
"""Motor Tycoon — Batch 5 (Enterable & Polished): Pine Ridge Landmarks.

Spacious, walk-in enterable, architecturally unique forest/rural landmarks (1 unit = 1 stud, +Y up, -Z front):
  1. MT_Gemini_PineRidgeSawmill    (~38 x 22 x 28 studs) — Walk-in timber sawmill hall with covered log-infeed deck,
       stacked pine logs, open 10x10 mill bay + side door, interior saw carriage & circular saw housing, sawdust chute.
  2. MT_Gemini_AbandonedGarageRow  (~44 x 17 x 22 studs) — Enterable weathered 3-bay rural garage with sagging
       corrugated roof, crooked fascia signboard, missing/hanging bay doors, interior workbenches & oil drums.
  3. MT_Gemini_HiddenMerchantStand (~24 x 15 x 20 studs) — Secluded forest clearing trading shack with canvas tarp
       overhang, stump counter, warm-amber lantern post, stacked secret crates, walk-in back shelving & rare chest.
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
    "SawmillTimber":  (0.46, 0.31, 0.19, 0.80, 0.00),
    "FreshPine":      (0.68, 0.52, 0.33, 0.76, 0.00),
    "BarkBrown":      (0.30, 0.21, 0.14, 0.86, 0.00),
    "WeatheredWood":  (0.38, 0.34, 0.28, 0.84, 0.00),
    "AgedConcrete":   (0.54, 0.53, 0.50, 0.84, 0.00),
    "RustTin":        (0.52, 0.27, 0.16, 0.74, 0.40),
    "DarkSteel":      (0.15, 0.16, 0.19, 0.58, 0.50),
    "BareMetal":      (0.62, 0.65, 0.69, 0.34, 0.84),
    "MossGreen":      (0.27, 0.40, 0.24, 0.82, 0.00),
    "CanvasTarp":     (0.64, 0.58, 0.42, 0.86, 0.00),
    "LanternGlow":    (0.96, 0.76, 0.24, 0.20, 0.00),
    "WarmLamp":       (0.98, 0.86, 0.52, 0.15, 0.00),
    "SignBoard":      (0.17, 0.18, 0.20, 0.64, 0.15),
    "StoneGray":      (0.44, 0.45, 0.46, 0.86, 0.00),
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


def build_pine_ridge_sawmill(col):
    b = BuildingBuilder("MT_Gemini_PineRidgeSawmill")
    y_fl, H, T = 0.8, 15.0, 1.0
    b.box(-19.0, 16.5, 0.0, y_fl, -13.5, 13.5, "AgedConcrete")
    b.box(-7.0, 15.5, y_fl, y_fl + 0.15, -12.0, 12.0, "FreshPine")

    b.box(-8.0, 16.0, y_fl, H, 12.0, 13.0, "SawmillTimber")
    b.box(15.0, 16.0, y_fl, H, -13.0, 12.0, "SawmillTimber")
    b.box(-8.0, -7.0, y_fl, H, -13.0, -5.0, "SawmillTimber")
    b.box(-8.0, -7.0, y_fl, H,   5.0, 12.0, "SawmillTimber")
    b.box(-8.0, -7.0, 9.0,  H,  -5.0,  5.0, "SawmillTimber")

    b.box(-8.0, 16.0, 11.3, H, -13.0, -12.0, "SawmillTimber")
    b.box(-8.0, -4.0, y_fl, 11.3, -13.0, -12.0, "SawmillTimber")
    b.box( 6.0,  9.5, y_fl, 11.3, -13.0, -12.0, "SawmillTimber")
    b.box(13.5, 16.0, y_fl, 11.3, -13.0, -12.0, "SawmillTimber")
    b.box( 9.5, 13.5, 9.2,  11.3, -13.0, -12.0, "SawmillTimber")

    for px in (-8.2, -4.2, 6.0, 15.6):
        b.box(px, px + 0.6, y_fl, H, -13.2, -12.6, "BarkBrown")
    b.box(-5.5, 13.5, 12.0, 14.8, -13.5, -13.0, "SignBoard")
    b.box(-5.7, 13.7, 11.8, 12.05, -13.6, -13.0, "FreshPine")

    b.sloped_x(-9.0, 4.0, H - 0.3, H + 5.8, 0.55, -14.2, 14.2, "RustTin")
    b.sloped_x( 4.0, 17.0, H + 5.8, H - 0.3, 0.55, -14.2, 14.2, "RustTin")
    b.box(-4.0, 12.0, H, H + 3.2, -13.0, -12.0, "SawmillTimber")
    b.box(-4.0, 12.0, H, H + 3.2,  12.0,  13.0, "SawmillTimber")
    b.box(2.2, 5.8, H + 5.6, H + 7.2, -11.0, 11.0, "DarkSteel")

    b.box(16.0, 18.8, 3.0, H + 5.5, 4.0, 6.8, "BareMetal")
    b.box(15.6, 19.2, H + 5.5, H + 6.2, 3.6, 7.2, "DarkSteel")

    for pz in (-11.5, 0.0, 11.5):
        b.box(-18.6, -17.6, y_fl, 11.8, pz - 0.5, pz + 0.5, "BarkBrown")
    b.sloped_x(-19.5, -7.8, 11.4, 14.2, 0.45, -13.5, 13.5, "RustTin")
    for ly, lxs in ((1.6, (-16.2, -14.2, -12.2)), (3.3, (-15.2, -13.2))):
        for lx in lxs:
            b.box(lx - 0.85, lx + 0.85, ly - 0.8, ly + 0.8, -6.5, 6.5, "BarkBrown")
            b.box(lx - 0.7, lx + 0.7, ly - 0.65, ly + 0.65, -6.7, -6.5, "FreshPine")

    b.box(-6.5, 8.0, y_fl, 2.4, -2.2, 2.2, "DarkSteel")
    b.box(-6.2, 7.6, 2.4, 2.8, -1.8, 1.8, "BareMetal")
    b.box(-1.5, 2.5, 2.8, 6.2, -1.6, 1.6, "RustTin")
    b.box(9.0, 14.2, y_fl, 3.6, 3.5, 10.5, "FreshPine")

    # Polish Pass B: Log rollers, saw blade disc, stacked lumber planks, exhaust duct & mill lamps
    for rz in (-5.0, 0.0, 5.0):
        b.box(-17.4, -8.2, y_fl, y_fl + 0.45, rz - 0.35, rz + 0.35, "BareMetal")
    b.box(0.35, 0.65, 2.2, 5.2, -2.2, 2.2, "BareMetal")                     # circular saw blade
    for py in (3.65, 4.15, 4.65):
        b.box(9.4, 13.8, py, py + 0.38, 4.0, 9.8, "SawmillTimber")          # stacked cut planks
    b.box(2.5, 16.2, 5.8, 7.2, 4.8, 6.0, "BareMetal")                       # sawdust exhaust pipe
    for lx in (-1.0, 11.5):
        b.box(lx - 1.0, lx + 1.0, 11.4, 11.8, -13.6, -13.0, "DarkSteel")
        b.box(lx - 0.8, lx + 0.8, 11.2, 11.45, -13.5, -13.1, "WarmLamp")
    for lz in (-4.0, 5.0):
        b.box(-2.0, 8.0, H - 0.6, H - 0.2, lz - 0.4, lz + 0.4, "WarmLamp")
    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_PineRidgeSawmill_Col")
    cb.box(-19.0, 16.5, 0.0, y_fl, -13.5, 13.5, "DarkSteel")
    cb.box(-8.0, 16.0, y_fl, H, 12.0, 13.0, "DarkSteel")
    cb.box(15.0, 16.0, y_fl, H, -13.0, 12.0, "DarkSteel")
    cb.box(-8.0, -7.0, y_fl, H, -13.0, -5.0, "DarkSteel")
    cb.box(-8.0, -7.0, y_fl, H,   5.0, 12.0, "DarkSteel")
    cb.box(-8.0, -4.0, y_fl, H, -13.0, -12.0, "DarkSteel")
    cb.box( 6.0,  9.5, y_fl, H, -13.0, -12.0, "DarkSteel")
    cb.box(13.5, 16.0, y_fl, H, -13.0, -12.0, "DarkSteel")
    cb.box(-4.0,  6.0, 11.3, H, -13.0, -12.0, "DarkSteel")
    cb.box( 9.5, 13.5,  9.2, H, -13.0, -12.0, "DarkSteel")
    for pz in (-11.5, 0.0, 11.5):
        cb.box(-18.6, -17.6, y_fl, 11.8, pz - 0.5, pz + 0.5, "DarkSteel")
    cb.box(-19.5, 17.0, H - 0.3, H + 6.0, -14.2, 14.2, "DarkSteel")
    cb.box(-6.5, 8.0, y_fl, 2.8, -2.2, 2.2, "DarkSteel")
    return obj, cb.build(col)


def build_abandoned_garage_row(col):
    b = BuildingBuilder("MT_Gemini_AbandonedGarageRow")
    W, D, H, T, y_fl = 21.5, 10.5, 12.0, 0.9, 0.4
    b.box(-W - 0.5, W + 0.5, 0.0, y_fl, -D - 2.0, D + 0.5, "AgedConcrete")
    b.box(-W, W, y_fl, H, D - T, D, "WeatheredWood")
    b.box(-W, -W + T, y_fl, H, -D, D - T, "WeatheredWood")
    b.box( W - T, W,  y_fl, H, -D, D - T, "WeatheredWood")
    b.box(-7.5, -6.6, y_fl, H, -D + 2.0, D - T, "WeatheredWood")
    b.box( 6.6,  7.5, y_fl, H, -D + 2.0, D - T, "WeatheredWood")
    b.box(-W - 0.15, W + 0.15, y_fl, 2.0, D - 0.1, D + 0.15, "AgedConcrete")

    b.box(-W, W, 9.6, H, -D, -D + T, "WeatheredWood")
    for px0, px1 in ((-W, -19.2), (-8.8, -5.2), (5.2, 8.8), (19.2, W)):
        b.box(px0, px1, y_fl, 9.6, -D, -D + T, "WeatheredWood")
    b.sloped_x(-5.0, 4.8, 8.8, 7.2, 0.35, -D - 0.4, -D + 0.2, "RustTin")
    b.sloped_x(-14.0, 14.0, 12.6, 11.8, 2.2, -D - 0.6, -D - 0.1, "SignBoard")

    b.sloped_z(-W - 0.8, -7.0, H + 1.4, H - 0.4, 0.5, -D - 1.2, D + 0.8, "RustTin")
    b.sloped_z(-7.2,      7.2, H + 0.5, H - 1.1, 0.5, -D - 1.2, D + 0.8, "RustTin")
    b.sloped_z( 7.0,  W + 0.8, H + 1.3, H - 0.5, 0.5, -D - 1.2, D + 0.8, "RustTin")
    b.box(-18.0, -9.0, H + 1.3, H + 1.7, -D - 0.5, -D + 2.5, "MossGreen")
    b.box(  9.0, 18.0, H + 1.2, H + 1.6, -D - 0.5, -D + 2.0, "MossGreen")

    b.box(-18.5, -9.5, y_fl, 3.4, D - T - 2.6, D - T - 0.2, "SawmillTimber")
    b.box(  9.5, 18.5, y_fl, 3.4, D - T - 2.6, D - T - 0.2, "SawmillTimber")
    for dx in (-17.5, -15.2, 16.5):
        b.box(dx - 0.9, dx + 0.9, y_fl, 3.3, 1.5, 3.3, "RustTin")
    b.box(-3.5, 3.5, y_fl, 2.2, D - T - 2.4, D - T - 0.2, "DarkSteel")

    # Polish Pass B: Roof vent pipe, bay work-lamp hoods, workbench toolboxes & outdoor spare crate
    b.box(12.0, 13.4, H + 0.4, H + 3.2, 3.5, 4.9, "BareMetal")
    for bx in (-14.0, 0.0, 14.0):
        b.box(bx - 1.2, bx + 1.2, 9.8, 10.2, -D - 1.0, -D - 0.2, "DarkSteel")
        b.box(bx - 0.9, bx + 0.9, 9.65, 9.85, -D - 0.9, -D - 0.3, "WarmLamp")
    b.box(-17.5, -14.5, 3.4, 4.8, D - T - 2.2, D - T - 0.8, "RustTin")
    b.box(14.0, 17.2, 3.4, 4.8, D - T - 2.2, D - T - 0.8, "DarkSteel")
    b.box(-W - 2.6, -W - 0.2, y_fl, 2.8, 2.0, 4.6, "SawmillTimber")
    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_AbandonedGarageRow_Col")
    cb.box(-W - 0.5, W + 0.5, 0.0, y_fl, -D - 2.0, D + 0.5, "DarkSteel")
    cb.box(-W, W, y_fl, H, D - T, D, "DarkSteel")
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkSteel")
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkSteel")
    cb.box(-7.5, -6.6, y_fl, H, -D + 2.0, D - T, "DarkSteel")
    cb.box( 6.6,  7.5, y_fl, H, -D + 2.0, D - T, "DarkSteel")
    for px0, px1 in ((-W, -19.2), (-8.8, -5.2), (5.2, 8.8), (19.2, W)):
        cb.box(px0, px1, y_fl, 9.6, -D, -D + T, "DarkSteel")
    cb.box(-W - 0.8, W + 0.8, 9.6, H + 1.5, -D - 1.2, D + 0.8, "DarkSteel")
    return obj, cb.build(col)


def build_hidden_merchant_stand(col):
    b = BuildingBuilder("MT_Gemini_HiddenMerchantStand")
    y_fl = 0.4
    b.box(-11.5, 11.5, 0.0, y_fl, -9.5, 9.5, "StoneGray")
    b.box(-9.0, 9.0, y_fl, y_fl + 0.15, -6.5, 7.5, "WeatheredWood")

    b.box(-8.5, 8.5, y_fl, 11.0, 6.7, 7.5, "SawmillTimber")
    b.box(-8.5, -7.7, y_fl, 11.0, -3.0, 6.7, "SawmillTimber")
    b.box( 7.7,  8.5, y_fl, 11.0, -3.0, 6.7, "SawmillTimber")
    b.box(-8.5, -3.2, y_fl, 3.6, -3.0, -2.2, "SawmillTimber")
    b.box(-8.5, -3.2, 8.2, 11.0, -3.0, -2.2, "SawmillTimber")
    b.box( 3.2,  8.5, y_fl, 11.0, -3.0, -2.2, "SawmillTimber")
    b.box(-3.2,  3.2, 8.8, 11.0, -3.0, -2.2, "SawmillTimber")

    b.sloped_z(-9.5, 9.5, 12.2, 10.0, 0.55, -3.8, 8.5, "BarkBrown")
    b.box(-8.0, 7.5, 11.5, 12.0, -2.5, 4.5, "MossGreen")
    b.sloped_z(-9.2, 9.2, 9.2, 10.6, 0.25, -8.5, -3.0, "CanvasTarp")
    for px in (-8.5, 8.5):
        b.box(px - 0.35, px + 0.35, y_fl, 9.4, -8.2, -7.5, "BarkBrown")
    b.box(9.6, 10.2, 0.0, 10.5, -8.2, -7.6, "DarkSteel")
    b.box(8.2, 10.2, 9.8, 10.2, -8.1, -7.7, "DarkSteel")
    b.box(8.1, 9.1, 8.2, 9.6, -8.4, -7.4, "LanternGlow")

    b.box(-7.8, -3.6, y_fl, 3.5, -6.2, -3.2, "BarkBrown")
    b.box(-8.0, -3.4, 3.5, 3.8, -6.4, -3.0, "FreshPine")
    b.box(-10.8, -7.8, y_fl, 3.0, 1.5, 4.5, "WeatheredWood")
    b.box(-10.4, -8.2, 3.0, 5.2, 2.0, 4.2, "FreshPine")

    b.box(-6.8, 6.8, y_fl, 8.2, 5.2, 6.6, "BarkBrown")
    for sy in (2.6, 5.0, 7.4):
        b.box(-6.6, 6.6, sy, sy + 0.25, 5.1, 6.5, "FreshPine")
    b.box(3.2, 6.8, y_fl, 2.6, 0.2, 3.0, "SawmillTimber")
    b.box(3.1, 6.9, 2.4, 2.8, 0.1, 3.1, "LanternGlow")

    # Polish Pass B: Iron lantern cage, counter tabletop lantern, stocked curio boxes & interior lamp
    b.box(7.9, 9.3, 9.6, 9.85, -8.6, -7.2, "DarkSteel")                     # lantern cap
    b.box(7.9, 9.3, 8.0, 8.2,  -8.6, -7.2, "DarkSteel")                     # lantern base
    b.box(-4.8, -4.0, 3.8, 4.8, -5.0, -4.2, "LanternGlow")                  # counter lantern
    b.box(-4.9, -3.9, 4.8, 5.0, -5.1, -4.1, "DarkSteel")
    for sx, sy, mk in ((-5.0, 2.85, "BareMetal"), (-1.0, 2.85, "RustTin"), (3.0, 5.25, "BareMetal"), (-3.0, 5.25, "WeatheredWood")):
        b.box(sx - 1.1, sx + 1.1, sy, sy + 1.5, 5.2, 6.4, mk)
    b.box(-2.5, 2.5, 9.8, 10.2, 1.5, 2.5, "WarmLamp")
    obj = b.build(col)

    cb = BuildingBuilder("MT_Gemini_HiddenMerchantStand_Col")
    cb.box(-11.5, 11.5, 0.0, y_fl, -9.5, 9.5, "DarkSteel")
    cb.box(-8.5, 8.5, y_fl, 11.0, 6.7, 7.5, "DarkSteel")
    cb.box(-8.5, -7.7, y_fl, 11.0, -3.0, 6.7, "DarkSteel")
    cb.box( 7.7,  8.5, y_fl, 11.0, -3.0, 6.7, "DarkSteel")
    cb.box(-8.5, -3.2, y_fl, 11.0, -3.0, -2.2, "DarkSteel")
    cb.box( 3.2,  8.5, y_fl, 11.0, -3.0, -2.2, "DarkSteel")
    cb.box(-3.2,  3.2, 8.8, 11.0, -3.0, -2.2, "DarkSteel")
    cb.box(-9.5,  9.5, 9.2, 12.2, -8.5, 8.5, "DarkSteel")
    cb.box(-7.8, -3.6, y_fl, 3.8, -6.2, -3.2, "DarkSteel")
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
    col = bpy.data.collections.new("MT_Gemini_Buildings_Batch5")
    bpy.context.scene.collection.children.link(col)

    s_obj, s_col = build_pine_ridge_sawmill(col)
    g_obj, g_col = build_abandoned_garage_row(col)
    m_obj, m_col = build_hidden_merchant_stand(col)

    for c_obj in (s_col, g_col, m_col):
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))

    print("\n=== MT_Gemini_Buildings_Batch5_Report ===")
    for obj in (s_obj, g_obj, m_obj):
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Buildings_Batch5.blend"))


if __name__ == "__main__":
    main()
