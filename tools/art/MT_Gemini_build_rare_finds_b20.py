#!/usr/bin/env python3
"""Motor Tycoon — Batch 20 (Collectible Rare Wrecks & Barn-Find Decor Pack, Blender 5.3).

Builds 6 iconic high-value barn-find, showroom, and collector showcase models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_GoldenEngineTrophy  (Polished collector-gold V8 display engine mounted on a rolling chrome engine stand)
  2. MT_Gemini_ClassicTailfinWreck (Weathered 50s teal/rust chrome-fin classic car shell resting on cinderblocks)
  3. MT_Gemini_BarnFindTarpCar     (Dusty silhouette of a classic muscle coupe half-draped in a canvas barn tarp)
  4. MT_Gemini_VintageGasPump      (Retro rounded red/cream antique gas pump w/ glowing glass globe & chrome nozzle)
  5. MT_Gemini_NeonGarageSign      (Framed vintage steel garage wall sign w/ glowing amber/cyan neon border tubes)
  6. MT_Gemini_OilCanDisplayRack   (Retro 3-tier metal service-station rack stocked with vintage motor oil cans)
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
    "CollectorGold":  (0.95, 0.76, 0.20, 0.22, 0.90),
    "ChromeMetal":    (0.88, 0.90, 0.94, 0.14, 0.96),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.54, 0.58),
    "BareMetal":      (0.66, 0.69, 0.73, 0.30, 0.86),
    "RustMetal":      (0.54, 0.28, 0.16, 0.78, 0.38),
    "ClassicTeal":    (0.24, 0.58, 0.56, 0.56, 0.24),
    "VintageRed":     (0.78, 0.18, 0.16, 0.40, 0.20),
    "VintageCream":   (0.92, 0.88, 0.78, 0.60, 0.00),
    "VintageBlue":    (0.20, 0.42, 0.68, 0.44, 0.22),
    "CanvasTarp":     (0.64, 0.58, 0.42, 0.88, 0.00),
    "ConcreteGray":   (0.58, 0.58, 0.56, 0.86, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "WindowGlass":    (0.46, 0.66, 0.76, 0.16, 0.12),
    "AmberGlow":      (0.98, 0.76, 0.18, 0.14, 0.00),
    "CyanGlow":       (0.18, 0.88, 0.96, 0.14, 0.00),
    "WarmLamp":       (0.98, 0.92, 0.68, 0.14, 0.00),
    "SignBoard":      (0.14, 0.16, 0.20, 0.58, 0.20),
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


class RareBuilder:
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


def build_golden_engine_trophy(col):
    b = RareBuilder("MT_Gemini_GoldenEngineTrophy")
    # Rolling chrome/steel showroom engine stand
    for cx in (-1.65, 1.65):
        for cz in (-1.65, 1.65):
            b.cyl((cx, 0.25, cz), (1, 0, 0), 0.25, 0.25, 0.22, 8, "DarkRubber")
    b.box(-1.8, 1.8, 0.45, 0.72, -1.8, -1.45, "DarkSteel")
    b.box(-1.8, 1.8, 0.45, 0.72,  1.45,  1.8, "DarkSteel")
    b.box(-0.22, 0.22, 0.45, 0.72, -1.65, 1.65, "DarkSteel")
    b.box(-0.26, 0.26, 0.72, 3.05, 1.35, 1.85, "VintageRed")                # vertical stand post
    b.cyl((0.0, 2.75, 1.15), (0, 0, 1), 0.28, 0.28, 0.85, 8, "ChromeMetal")
    # Collector-Gold V8 Engine mounted at y=2.0..5.2
    b.box(-1.05, 1.05, 2.05, 3.15, -1.45, 0.85, "CollectorGold")
    b.sloped_x(-1.82, -0.52, 3.85, 3.15, 0.58, -1.35, 0.75, "CollectorGold")
    b.sloped_x( 0.52,  1.82, 3.15, 3.85, 0.58, -1.35, 0.75, "CollectorGold")
    b.sloped_x(-1.90, -0.78, 4.18, 3.72, 0.28, -1.28, 0.68, "ChromeMetal")
    b.sloped_x( 0.78,  1.90, 3.72, 4.18, 0.28, -1.28, 0.68, "ChromeMetal")
    # Supercharger blower scoop on top!
    b.box(-0.68, 0.68, 3.65, 4.45, -1.15, 0.55, "ChromeMetal")
    b.box(-0.75, 0.75, 4.45, 5.15, -1.45, 0.35, "CollectorGold")
    b.box(-0.62, 0.62, 4.58, 5.02, -1.55, -1.42, "VintageRed")              # butterfly intake flaps
    b.cyl((0.0, 2.45, -1.62), (0, 0, 1), 0.42, 0.42, 0.26, 10, "ChromeMetal")
    b.cyl((0.0, 3.95, -1.62), (0, 0, 1), 0.34, 0.34, 0.26, 10, "ChromeMetal")
    b.box(-0.34, 0.34, 2.38, 4.02, -1.68, -1.56, "DarkRubber")
    # Deep Polish: chrome exhaust header manifolds + brass showroom trophy plaque on front bar
    for sx in (-1.92, 1.92):
        b.cyl((sx, 2.75, -0.3), (0, 0, 1), 0.14, 0.14, 2.2, 8, "ChromeMetal")
        for pz in (-1.05, -0.35, 0.35):
            b.box(sx - 0.14, sx + 0.14, 2.75, 3.35, pz - 0.10, pz + 0.10, "ChromeMetal")
    b.box(-1.05, 1.05, 0.45, 0.92, -1.88, -1.78, "CollectorGold")           # brass display plaque
    obj = b.build(col)

    cb = RareBuilder("MT_Gemini_GoldenEngineTrophy_Col")
    cb.box(-1.95, 1.95, 0.0, 5.15, -1.80, 1.85, "DarkSteel")
    return obj, cb.build(col)


def build_classic_tailfin_wreck(col):
    b = RareBuilder("MT_Gemini_ClassicTailfinWreck")
    # 4 concrete cinderblocks supporting wheel-less classic car shell
    for cx in (-2.9, 2.9):
        for cz in (-3.6, 3.6):
            b.box(cx - 0.55, cx + 0.55, 0.0, 1.05, cz - 0.85, cz + 0.85, "ConcreteGray")
    # Classic 50s lower chassis & weathered teal body (7.2W x 13.0L)
    b.box(-3.5, 3.5, 1.05, 1.55, -6.2, 6.2, "DarkSteel")
    b.box(-3.6, 3.6, 1.55, 3.15, -6.1, 6.1, "ClassicTeal")
    b.box(-3.68, 3.68, 1.65, 2.35, -2.5, 3.0, "RustMetal")                  # weathered rust rocker patches
    # Dramatic twin rear tailfins (+Z) + chrome bumpers front & rear
    for fx in (-3.3, 3.3):
        b.sloped_z(fx - 0.32, fx + 0.32, 3.15, 4.45, 1.05, 1.8, 6.1, "ClassicTeal")
        b.box(fx - 0.16, fx + 0.16, 4.35, 4.55, 1.9, 6.0, "ChromeMetal")
    b.box(-3.85, 3.85, 1.15, 1.85, -6.65, -6.05, "ChromeMetal")
    b.box(-3.85, 3.85, 1.15, 1.85,  6.05,  6.65, "ChromeMetal")
    # Classic coupe cabin greenhouse with cracked tinted glass
    b.box(-3.1, 3.1, 3.15, 4.75, -1.8, 2.2, "WindowGlass")
    b.box(-3.2, 3.2, 4.65, 5.05, -1.6, 2.1, "ClassicTeal")
    b.box(-2.2, 2.2, 3.15, 3.55, -5.2, -2.2, "RustMetal")                   # rusted hood center
    # Deep Polish: chrome grille bars, twin recessed headlights, side chrome spear & tail lamps
    b.box(-2.4, 2.4, 1.85, 2.65, -6.22, -6.08, "DarkSteel")
    for gy in (2.02, 2.25, 2.48):
        b.box(-2.3, 2.3, gy - 0.05, gy + 0.05, -6.28, -6.15, "ChromeMetal")
    for hx in (-2.95, 2.95):
        b.cyl((hx, 2.42, -6.18), (0, 0, 1), 0.42, 0.42, 0.22, 10, "ChromeMetal")
        b.cyl((hx, 2.42, -6.30), (0, 0, 1), 0.32, 0.32, 0.08, 10, "WindowGlass")
        b.cyl((hx, 3.65,  6.18), (0, 0, 1), 0.28, 0.28, 0.24, 8, "VintageRed")
    for sx in (-3.65, 3.65):
        b.box(sx - 0.06, sx + 0.06, 2.55, 2.72, -5.6, 5.6, "ChromeMetal")
    obj = b.build(col)

    cb = RareBuilder("MT_Gemini_ClassicTailfinWreck_Col")
    cb.box(-3.85, 3.85, 0.0, 5.05, -6.65, 6.65, "DarkSteel")
    return obj, cb.build(col)


def build_barn_find_tarp_car(col):
    b = RareBuilder("MT_Gemini_BarnFindTarpCar")
    # 4 dusty flat tires peeking out underneath the barn tarp
    for wx in (-3.25, 3.25):
        for wz in (-3.6, 3.6):
            b.cyl((wx, 0.95, wz), (1, 0, 0), 0.95, 0.95, 0.72, 12, "DarkRubber")
            b.cyl((wx, 0.95, wz), (1, 0, 0), 0.45, 0.45, 0.78, 8, "ChromeMetal")
    # Classic red front nose & chrome bumper peeking out from under the canvas tarp (-Z front)
    b.box(-3.4, 3.4, 1.15, 2.85, -6.0, -2.6, "VintageRed")
    b.box(-3.65, 3.65, 1.05, 1.65, -6.45, -5.95, "ChromeMetal")
    for lx in (-2.5, 2.5):
        b.cyl((lx, 2.15, -6.08), (0, 0, 1), 0.36, 0.36, 0.16, 10, "WarmLamp")
    # Heavy draped dusty canvas barn tarp covering cabin & rear half (z=-3.0..6.2)
    b.box(-3.7, 3.7, 0.85, 3.15, -3.0, 6.2, "CanvasTarp")
    b.box(-3.25, 3.25, 3.15, 4.85, -1.6, 3.0, "CanvasTarp")
    b.sloped_z(-3.25, 3.25, 3.15, 4.85, 0.45, -3.0, -1.4, "CanvasTarp")
    b.sloped_z(-3.25, 3.25, 4.85, 3.15, 0.45,  2.8,  5.4, "CanvasTarp")
    obj = b.build(col)

    cb = RareBuilder("MT_Gemini_BarnFindTarpCar_Col")
    cb.box(-3.7, 3.7, 0.0, 4.95, -6.45, 6.2, "DarkSteel")
    return obj, cb.build(col)


def build_vintage_gas_pump(col):
    b = RareBuilder("MT_Gemini_VintageGasPump")
    # Stepped concrete plinth & retro rounded red/cream enamel body
    b.box(-1.55, 1.55, 0.0, 0.45, -1.35, 1.35, "ConcreteGray")
    b.box(-1.35, 1.35, 0.45, 1.05, -1.15, 1.15, "DarkSteel")
    b.box(-1.25, 1.25, 1.05, 6.25, -1.05, 1.05, "VintageRed")
    # Cream enamel face panels & recessed price dial glass (-Z and +Z)
    b.box(-1.05, 1.05, 1.45, 5.85, -1.12, 1.12, "VintageCream")
    b.box(-0.88, 0.88, 4.05, 5.45, -1.18, 1.18, "SignBoard")
    b.box(-0.72, 0.72, 4.55, 5.15, -1.22, 1.22, "WarmLamp")                 # backlit mechanical price reels
    # Chrome trim bezel & iconic glowing retro glass top globe!
    b.box(-1.32, 1.32, 6.15, 6.55, -1.12, 1.12, "ChromeMetal")
    b.cyl((0.0, 7.65, 0.0), (0, 0, 1), 1.05, 1.05, 0.55, 14, "VintageRed")
    b.cyl((0.0, 7.65, 0.0), (0, 0, 1), 0.88, 0.88, 0.62, 14, "WarmLamp")
    # Side rubber fuel hose & chrome nozzle holster (+X)
    b.box(1.25, 1.62, 3.45, 4.65, -0.32, 0.32, "ChromeMetal")
    b.cyl((1.55, 2.55, 0.0), (0, 1, 0), 0.12, 0.12, 3.4, 8, "DarkRubber")
    obj = b.build(col)

    cb = RareBuilder("MT_Gemini_VintageGasPump_Col")
    cb.box(-1.55, 1.68, 0.0, 8.70, -1.35, 1.35, "DarkSteel")
    return obj, cb.build(col)


def build_neon_garage_sign(col):
    b = RareBuilder("MT_Gemini_NeonGarageSign")
    # Heavy steel wall-mount backing cabinet (12W x 4.6H x 0.9D, bottom at y=0)
    b.box(-6.0, 6.0, 0.0, 4.6, -0.35, 0.45, "SignBoard")
    b.box(-6.2, 6.2, -0.1, 0.15, -0.45, 0.50, "DarkSteel")
    b.box(-6.2, 6.2, 4.45, 4.70, -0.45, 0.50, "DarkSteel")
    # Glowing outer amber neon tube frame (-Z face)
    b.box(-5.6, 5.6, 0.35, 0.55, -0.52, -0.34, "AmberGlow")
    b.box(-5.6, 5.6, 4.05, 4.25, -0.52, -0.34, "AmberGlow")
    b.box(-5.6, -5.4, 0.35, 4.25, -0.52, -0.34, "AmberGlow")
    b.box( 5.4,  5.6, 0.35, 4.25, -0.52, -0.34, "AmberGlow")
    # Inner cyan neon accent bars + stylized glowing wrench emblem on left
    b.box(-4.8, 4.8, 0.85, 1.02, -0.52, -0.34, "CyanGlow")
    b.box(-4.8, 4.8, 3.58, 3.75, -0.52, -0.34, "CyanGlow")
    b.cyl((-3.6, 2.3, -0.46), (0, 0, 1), 0.78, 0.78, 0.16, 10, "AmberGlow")
    b.cyl((-3.6, 2.3, -0.49), (0, 0, 1), 0.42, 0.42, 0.18, 8, "SignBoard")
    # Twin rear mounting brackets (+Z)
    for bx in (-4.4, 4.4):
        b.box(bx - 0.25, bx + 0.25, 1.0, 3.6, 0.45, 0.85, "BareMetal")
    obj = b.build(col)

    cb = RareBuilder("MT_Gemini_NeonGarageSign_Col")
    cb.box(-6.2, 6.2, 0.0, 4.7, -0.52, 0.85, "DarkSteel")
    return obj, cb.build(col)


def build_oil_can_display_rack(col):
    b = RareBuilder("MT_Gemini_OilCanDisplayRack")
    # Retro 3-tier metal service station oil can rack (4.2W x 5.8H x 2.0D)
    for sx in (-2.0, 2.0):
        b.box(sx - 0.12, sx + 0.12, 0.0, 5.2, -0.92, 0.92, "DarkSteel")
    # Header sign topper plate
    b.box(-2.1, 2.1, 4.85, 5.85, -0.18, 0.18, "VintageRed")
    b.box(-1.85, 1.85, 5.05, 5.65, -0.24, 0.24, "VintageCream")
    # 3 tiered shelves stocked with 15 vintage oil cans (red, blue, gold)
    shelf_mats = ["VintageRed", "VintageBlue", "CollectorGold"]
    for idx, sy in enumerate((0.65, 2.05, 3.45)):
        b.box(-2.05, 2.05, sy - 0.10, sy + 0.12, -0.95, 0.95, "BareMetal")
        mk = shelf_mats[idx]
        for cx in (-1.45, -0.72, 0.0, 0.72, 1.45):
            b.cyl((cx, sy + 0.52, -0.25), (0, 1, 0), 0.26, 0.26, 0.82, 10, mk)
            b.cyl((cx, sy + 0.95, -0.25), (0, 1, 0), 0.27, 0.27, 0.06, 10, "ChromeMetal")
            b.cyl((cx, sy + 0.52,  0.38), (0, 1, 0), 0.26, 0.26, 0.82, 10, mk)
    obj = b.build(col)

    cb = RareBuilder("MT_Gemini_OilCanDisplayRack_Col")
    cb.box(-2.1, 2.1, 0.0, 5.85, -0.95, 0.95, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_RareFinds"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_RareFinds_Batch20")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_golden_engine_trophy(col),
        build_classic_tailfin_wreck(col),
        build_barn_find_tarp_car(col),
        build_vintage_gas_pump(col),
        build_neon_garage_sign(col),
        build_oil_can_display_rack(col),
    ]

    print("\n=== MT_Gemini_RareFinds_Batch20_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_RareFinds_Batch20.blend"))


if __name__ == "__main__":
    main()
