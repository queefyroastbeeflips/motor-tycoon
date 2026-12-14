#!/usr/bin/env python3
"""Motor Tycoon — Batch 16 (Quarry, Foundry & Industrial Mega-Props Pack, Blender 5.3).

Builds 6 release-ready low-poly iconic industrial mega-props (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_RockCrusherHopper     (16W x 16H x 16L | Towering quarry rock-crusher jaw hopper w/ stairs & chute)
  2. MT_Gemini_FoundrySmelterStack   (12W x 32H x 12L | Brick & steel blast furnace smokestack w/ glowing slag grate)
  3. MT_Gemini_OverheadYardCrane     (30W x 24H x 14L | 24W x 17H drive-through yellow straddle gantry crane!)
  4. MT_Gemini_RustedShippingContainer (9W x 9H x 20L | Stackable weathered corrugated steel 20-stud cargo container)
  5. MT_Gemini_ScrapMagnetCraneArm   (10W x 17H x 16L | Pedestal hydraulic scrapyard boom arm w/ electromagnet disc)
  6. MT_Gemini_WaterTower            (16W x 34H x 16L | Classic rural/industrial elevated steel water tower landmark)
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
    "GalvSteel":      (0.62, 0.65, 0.69, 0.34, 0.84),
    "ConcreteBase":   (0.56, 0.56, 0.54, 0.84, 0.00),
    "CraneYellow":    (0.92, 0.72, 0.14, 0.44, 0.20),
    "SafetyOrange":   (0.86, 0.39, 0.12, 0.46, 0.14),
    "BrickRed":       (0.56, 0.28, 0.20, 0.80, 0.00),
    "RustMetal":      (0.52, 0.27, 0.16, 0.76, 0.38),
    "ContainerBlue":  (0.22, 0.36, 0.52, 0.58, 0.35),
    "TowerTeal":      (0.24, 0.44, 0.46, 0.52, 0.32),
    "MoltenGlow":     (0.98, 0.42, 0.10, 0.14, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.14, 0.00),
    "ScreenGlow":     (0.22, 0.86, 0.60, 0.18, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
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


class MegaBuilder:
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


def build_rock_crusher_hopper(col):
    b = MegaBuilder("MT_Gemini_RockCrusherHopper")
    # Heavy concrete base & 4 structural steel tower columns
    b.box(-7.5, 7.5, 0.0, 1.4, -7.5, 7.5, "ConcreteBase")
    for cx in (-6.2, 6.2):
        for cz in (-6.2, 6.2):
            b.box(cx - 0.75, cx + 0.75, 1.4, 11.2, cz - 0.75, cz + 0.75, "DarkSteel")
    # Jaw crusher core housing & side electric flywheel
    b.box(-5.4, 5.4, 3.2, 9.6, -5.4, 5.4, "SafetyOrange")
    b.cyl((6.2, 6.4, 0.0), (1, 0, 0), 2.4, 2.4, 1.2, 12, "DarkSteel")
    b.cyl((6.2, 6.4, 0.0), (1, 0, 0), 1.4, 1.4, 1.35, 10, "CraneYellow")
    # Massive flared top rock hopper (y=9.6..15.6)
    b.box(-7.6, 7.6, 9.6, 15.4, -7.6, -6.2, "CraneYellow")
    b.box(-7.6, 7.6, 9.6, 15.4,  6.2,  7.6, "CraneYellow")
    b.box(-7.6, -6.2, 9.6, 15.4, -6.2, 6.2, "CraneYellow")
    b.box( 6.2,  7.6, 9.6, 15.4, -6.2, 6.2, "CraneYellow")
    b.box(-7.9, 7.9, 15.1, 15.7, -7.9, 7.9, "DarkSteel")
    # Front discharge chute (-Z) & maintenance catwalk with safety rail
    b.sloped_z(-3.2, 3.2, 1.6, 5.4, 0.45, -10.5, -5.2, "GalvSteel")
    b.box(-8.8, -5.4, 9.2, 9.6, -7.2, 7.2, "GalvSteel")
    b.box(-8.8, -8.5, 9.6, 12.2, -7.2, 7.2, "CraneYellow")
    b.cyl((-7.4, 16.2, -7.4), (0, 1, 0), 0.42, 0.36, 0.9, 10, "WarmLamp")
    obj = b.build(col)

    cb = MegaBuilder("MT_Gemini_RockCrusherHopper_Col")
    cb.box(-7.9, 7.9, 0.0, 15.7, -7.9, 7.9, "DarkSteel")
    return obj, cb.build(col)


def build_foundry_smelter_stack(col):
    b = MegaBuilder("MT_Gemini_FoundrySmelterStack")
    # Heavy blast-furnace base block with glowing molten slag grate (-Z front)
    b.box(-6.0, 6.0, 0.0, 1.4, -6.0, 6.0, "ConcreteBase")
    b.box(-5.2, 5.2, 1.4, 10.5, -5.2, 5.2, "BrickRed")
    b.box(-5.5, 5.5, 10.2, 11.2, -5.5, 5.5, "DarkSteel")
    # Glowing furnace hearth opening on front (-Z)
    b.box(-3.2, 3.2, 2.0, 6.8, -5.5, -4.8, "DarkSteel")
    b.box(-2.6, 2.6, 2.4, 6.2, -5.65, -5.3, "MoltenGlow")
    for gx in (-1.8, -0.6, 0.6, 1.8):
        b.box(gx - 0.14, gx + 0.14, 2.4, 6.2, -5.75, -5.55, "DarkSteel")
    # Tall tapered industrial smokestack rising to y=32.0 with riveted bands & warning ring
    b.cyl((0.0, 21.2, 0.0), (0, 1, 0), 3.4, 2.2, 20.8, 12, "BrickRed")
    for sy, sr in ((15.0, 3.2), (21.0, 2.85), (27.0, 2.5)):
        b.cyl((0.0, sy, 0.0), (0, 1, 0), sr, sr, 0.55, 12, "DarkSteel")
    b.cyl((0.0, 29.2, 0.0), (0, 1, 0), 2.38, 2.32, 1.8, 12, "SafetyOrange")
    b.cyl((0.0, 31.8, 0.0), (0, 1, 0), 2.45, 2.45, 0.75, 12, "DarkSteel")
    # Exterior vertical cooling pipes
    for px in (-5.6, 5.6):
        b.cyl((px, 6.0, 0.0), (0, 1, 0), 0.55, 0.55, 9.4, 8, "GalvSteel")
    obj = b.build(col)

    cb = MegaBuilder("MT_Gemini_FoundrySmelterStack_Col")
    cb.box(-6.0, 6.0, 0.0, 11.2, -6.0, 6.0, "DarkSteel")
    cb.box(-3.4, 3.4, 11.2, 32.2, -3.4, 3.4, "DarkSteel")
    return obj, cb.build(col)


def build_overhead_yard_crane(col):
    """30W x 24H x 14L straddle gantry crane with 24W x 17H open drive-through clearance!"""
    b = MegaBuilder("MT_Gemini_OverheadYardCrane")
    # Left & right wheeled bogie rails (x=-14.5..-12.5 and x=+12.5..+14.5 -> 24 studs clear width!)
    for sx in (-13.5, 13.5):
        b.box(sx - 1.4, sx + 1.4, 0.0, 2.2, -7.0, 7.0, "DarkSteel")
        b.box(sx - 1.5, sx + 1.5, 0.4, 1.4, -7.2, 7.2, "CraneYellow")
        for wz in (-5.4, 5.4):
            b.cyl((sx, 0.9, wz), (1, 0, 0), 0.9, 0.9, 3.1, 10, "DarkRubber")
        # Twin angled A-frame crane legs rising to y=20.0
        for lz in (-5.0, 5.0):
            b.box(sx - 0.85, sx + 0.85, 2.2, 20.0, lz - 0.85, lz + 0.85, "CraneYellow")
        b.box(sx - 0.75, sx + 0.75, 11.0, 12.2, -5.8, 5.8, "DarkSteel")
    # Massive twin overhead yellow box-girder bridge beams (y=19.2..22.4 -> 17.5+ clear height!)
    for gz in (-4.8, 4.8):
        b.box(-15.2, 15.2, 19.2, 22.2, gz - 0.9, gz + 0.9, "CraneYellow")
        b.box(-15.4, 15.4, 21.8, 22.4, gz - 1.0, gz + 1.0, "DarkSteel")
    # Traveling hoist trolley & hanging spreader beam at center
    b.box(-3.2, 3.2, 21.0, 23.4, -5.4, 5.4, "DarkSteel")
    b.box(-2.6, 2.6, 17.4, 18.6, -4.6, 4.6, "SafetyOrange")
    for cz in (-3.6, 3.6):
        b.cyl((0.0, 19.8, cz), (0, 1, 0), 0.16, 0.16, 2.8, 8, "GalvSteel")
    # Elevated operator cab on right leg
    b.box(9.4, 12.6, 13.0, 17.2, -2.4, 2.4, "DarkSteel")
    b.box(9.2, 10.0, 14.2, 16.4, -1.8, 1.8, "ScreenGlow")
    obj = b.build(col)

    # Hollow drive-through collision proxy (24W x 17.4H completely open underneath!)
    cb = MegaBuilder("MT_Gemini_OverheadYardCrane_Col")
    cb.box(-15.0, -12.0, 0.0, 20.0, -7.2, 7.2, "DarkSteel")
    cb.box( 12.0,  15.0, 0.0, 20.0, -7.2, 7.2, "DarkSteel")
    cb.box(-15.4,  15.4, 17.4, 23.4, -5.8, 5.8, "DarkSteel")
    return obj, cb.build(col)


def build_rusted_shipping_container(col):
    b = MegaBuilder("MT_Gemini_RustedShippingContainer")
    W, H, D = 4.4, 8.8, 10.0  # 8.8W x 8.8H x 20L standard stackable cargo container
    b.box(-W, W, 0.0, H, -D, D, "ContainerBlue")
    # Corner ISO casting blocks (stackable look)
    for cx in (-W - 0.12, W - 0.58):
        for cy in (0.0, H - 0.7):
            for cz in (-D - 0.12, D - 0.58):
                b.box(cx, cx + 0.70, cy, cy + 0.70, cz, cz + 0.70, "DarkSteel")
    # Corrugated vertical side ribs & rust patches
    for rz in (-8.0, -6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0):
        b.box(-W - 0.14, -W, 0.7, H - 0.7, rz - 0.28, rz + 0.28, "ContainerBlue")
        b.box( W, W + 0.14,  0.7, H - 0.7, rz - 0.28, rz + 0.28, "ContainerBlue")
    b.box(-W - 0.16, -W, 0.8, 3.2, -5.0, 1.5, "RustMetal")
    b.box( W, W + 0.16,  1.2, 3.8,  1.0, 6.5, "RustMetal")
    # Front double door lock bars (-Z)
    for lx in (-1.6, -0.6, 0.6, 1.6):
        b.cyl((lx, H * 0.5, -D - 0.18), (0, 1, 0), 0.10, 0.10, H - 1.2, 6, "GalvSteel")
    obj = b.build(col)

    cb = MegaBuilder("MT_Gemini_RustedShippingContainer_Col")
    cb.box(-W - 0.14, W + 0.14, 0.0, H, -D - 0.18, D + 0.12, "DarkSteel")
    return obj, cb.build(col)


def build_scrap_magnet_crane_arm(col):
    b = MegaBuilder("MT_Gemini_ScrapMagnetCraneArm")
    # Concrete pedestal + heavy turntable slewing base
    b.box(-4.2, 4.2, 0.0, 1.6, -4.2, 4.2, "ConcreteBase")
    b.cyl((0.0, 2.5, 0.0), (0, 1, 0), 2.8, 2.8, 1.8, 12, "DarkSteel")
    # Crane house, counterweight (+Z) & operator cab
    b.box(-3.2, 3.2, 3.4, 7.6, -2.2, 4.6, "SafetyOrange")
    b.box(-3.4, 3.4, 3.6, 6.8, 3.4, 5.2, "DarkSteel")                       # counterweight
    b.box(-3.3, -0.8, 4.2, 7.2, -3.4, -1.6, "DarkSteel")                    # cab
    b.box(-3.1, -1.0, 4.6, 6.8, -3.55, -3.3, "ScreenGlow")
    # Main angled hydraulic boom rising forward (-Z)
    b.cyl((0.8, 10.4, -4.4), (0, 0.68, -0.73), 0.68, 0.52, 11.2, 8, "CraneYellow")
    b.cyl((0.8, 8.6, -3.2), (0, 0.58, -0.81), 0.34, 0.30, 6.2, 8, "GalvSteel")  # hydraulic piston
    # Forearm stick & dangling circular steel electromagnet disc!
    b.cyl((0.8, 12.6, -10.0), (0, -0.45, -0.89), 0.48, 0.38, 6.6, 8, "CraneYellow")
    b.cyl((0.8, 8.6, -12.6), (0, 1, 0), 0.16, 0.16, 4.8, 8, "DarkSteel")        # magnet chain
    b.cyl((0.8, 5.8, -12.6), (0, 1, 0), 2.4, 2.4, 0.95, 14, "DarkSteel")        # electromagnet disc
    b.cyl((0.8, 6.32, -12.6), (0, 1, 0), 2.2, 2.2, 0.25, 14, "CraneYellow")
    b.cyl((2.2, 8.1, 3.2), (0, 1, 0), 0.38, 0.32, 0.85, 10, "WarmLamp")
    obj = b.build(col)

    cb = MegaBuilder("MT_Gemini_ScrapMagnetCraneArm_Col")
    cb.box(-4.2, 4.2, 0.0, 7.6, -4.2, 5.2, "DarkSteel")
    cb.box(-1.8, 3.4, 5.3, 15.2, -15.0, -2.0, "DarkSteel")
    return obj, cb.build(col)


def build_water_tower(col):
    b = MegaBuilder("MT_Gemini_WaterTower")
    # 4 heavy concrete footings & braced steel tower legs rising to y=20.0 (footings aligned dead-center with leg bases)
    for lx in (-5.6, 5.6):
        for lz in (-5.6, 5.6):
            b.box(lx - 1.3, lx + 1.3, 0.0, 1.4, lz - 1.3, lz + 1.3, "ConcreteBase")
            b.cyl((lx * 0.88, 10.6, lz * 0.88), (-lx * 0.013, 1.0, -lz * 0.013), 0.58, 0.44, 19.4, 8, "DarkSteel")
    # Horizontal cross-bracing rings & central riser water pipe
    for ry, rad in ((7.0, 5.2), (13.5, 4.8), (19.6, 4.5)):
        b.box(-rad, rad, ry - 0.25, ry + 0.25, -rad, -rad + 0.4, "DarkSteel")
        b.box(-rad, rad, ry - 0.25, ry + 0.25,  rad - 0.4, rad, "DarkSteel")
        b.box(-rad, -rad + 0.4, ry - 0.25, ry + 0.25, -rad, rad, "DarkSteel")
        b.box( rad - 0.4, rad,  ry - 0.25, ry + 0.25, -rad, rad, "DarkSteel")
    b.cyl((0.0, 10.2, 0.0), (0, 1, 0), 0.95, 0.95, 20.0, 10, "GalvSteel")
    # Circular maintenance catwalk balcony & railing around tank base (y=20.0)
    b.cyl((0.0, 20.0, 0.0), (0, 1, 0), 7.6, 7.6, 0.45, 16, "DarkSteel")
    b.cyl((0.0, 22.2, 0.0), (0, 1, 0), 7.5, 7.5, 0.22, 16, "CraneYellow")
    # Main cylindrical steel water tank (y=20.2..30.0) + conical cap roof (y=30.0..34.2)
    b.cyl((0.0, 25.1, 0.0), (0, 1, 0), 6.2, 6.2, 9.8, 16, "TowerTeal")
    for ty in (22.5, 27.5):
        b.cyl((0.0, ty, 0.0), (0, 1, 0), 6.32, 6.32, 0.28, 16, "DarkSteel")
    b.cyl((0.0, 32.0, 0.0), (0, 1, 0), 6.6, 0.45, 4.2, 16, "GalvSteel")
    b.cyl((0.0, 34.4, 0.0), (0, 1, 0), 0.42, 0.34, 0.85, 10, "MoltenGlow")  # aircraft beacon
    obj = b.build(col)

    cb = MegaBuilder("MT_Gemini_WaterTower_Col")
    for lx in (-5.6, 5.6):
        for lz in (-5.6, 5.6):
            cb.box(lx - 1.3, lx + 1.3, 0.0, 20.0, lz - 1.3, lz + 1.3, "DarkSteel")
    cb.box(-7.6, 7.6, 19.8, 34.2, -7.6, 7.6, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_IndustrialMega"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_IndustrialMega_Batch16")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_rock_crusher_hopper(col),
        build_foundry_smelter_stack(col),
        build_overhead_yard_crane(col),
        build_rusted_shipping_container(col),
        build_scrap_magnet_crane_arm(col),
        build_water_tower(col),
    ]

    print("\n=== MT_Gemini_IndustrialMega_Batch16_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_IndustrialMega_Batch16.blend"))


if __name__ == "__main__":
    main()
