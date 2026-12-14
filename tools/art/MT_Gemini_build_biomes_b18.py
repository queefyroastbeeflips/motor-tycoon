#!/usr/bin/env python3
"""Motor Tycoon — Batch 18 (Biome & Town Landmarks Pack, Blender 5.3).

Builds 6 release-ready low-poly regional biome & town landmarks (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_TownClockGazebo   (Westfield Town Square — open walk-in octagonal pavilion w/ pitched roof & 4-sided clock cupola)
  2. MT_Gemini_LakeRustPier      (Lake Rust — weathered timber salvage pier on pilings w/ mooring cleats & warm lantern post)
  3. MT_Gemini_DustbowlWindmill  (Dustbowl — 28-stud classic lattice steel ranch windmill w/ multi-blade fan & tail vane)
  4. MT_Gemini_RustedGrainSilo   (Dustbowl/Rural — 24-stud corrugated galvanized/rusted silo w/ domed roof & ladder cage)
  5. MT_Gemini_BogwaterBoardwalk (Bogwater — 16-stud modular elevated swamp boardwalk bridge w/ rope posts & lantern)
  6. MT_Gemini_WhiteoutShelter   (Whiteout Valley — enterable steep A-frame snow outpost shelter w/ wood stove stack & warm lamp)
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
    "StoneGray":      (0.56, 0.56, 0.54, 0.84, 0.00),
    "CreamTrim":      (0.88, 0.85, 0.78, 0.70, 0.00),
    "CopperRoof":     (0.24, 0.48, 0.42, 0.48, 0.45),
    "TimberWood":     (0.50, 0.34, 0.20, 0.82, 0.00),
    "WeatheredWood":  (0.38, 0.33, 0.26, 0.86, 0.00),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.56, 0.58),
    "GalvSteel":      (0.64, 0.67, 0.71, 0.36, 0.82),
    "RustMetal":      (0.54, 0.28, 0.16, 0.78, 0.38),
    "ClockFace":      (0.94, 0.92, 0.86, 0.35, 0.00),
    "GoldTrim":       (0.92, 0.74, 0.20, 0.30, 0.82),
    "RopeTan":        (0.68, 0.56, 0.36, 0.88, 0.00),
    "SnowWhite":      (0.92, 0.95, 0.98, 0.62, 0.00),
    "ShelterRed":     (0.72, 0.20, 0.18, 0.54, 0.15),
    "WarmLamp":       (0.98, 0.88, 0.54, 0.14, 0.00),
    "MossGreen":      (0.26, 0.40, 0.22, 0.84, 0.00),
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


class BiomeBuilder:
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


def build_town_clock_gazebo(col):
    """Westfield Town Square — open walk-in octagonal stone/timber gazebo with 4-sided clock cupola."""
    b = BiomeBuilder("MT_Gemini_TownClockGazebo")
    # Raised octagonal stone base deck + 4 cardinal entry steps
    b.cyl((0.0, 0.65, 0.0), (0, 1, 0), 9.2, 8.8, 1.3, 8, "StoneGray")
    b.cyl((0.0, 1.38, 0.0), (0, 1, 0), 8.2, 8.2, 0.18, 8, "TimberWood")
    for sx, sz in ((0.0, -9.2), (0.0, 9.2)):
        b.box(-2.8, 2.8, 0.0, 0.65, sz - 0.9, sz + 0.9, "StoneGray")
    # 8 perimeter columns leaving open walk-in arches all around!
    for i in range(8):
        ang = math.radians(i * 45 + 22.5)
        px, pz = math.cos(ang) * 7.4, math.sin(ang) * 7.4
        b.box(px - 0.45, px + 0.45, 1.3, 10.6, pz - 0.45, pz + 0.45, "CreamTrim")
        b.box(px - 0.62, px + 0.62, 1.3, 2.4,  pz - 0.62, pz + 0.62, "StoneGray")
    # Octagonal frieze ring & pitched patina-copper roof
    b.cyl((0.0, 10.8, 0.0), (0, 1, 0), 8.8, 8.8, 1.1, 8, "CreamTrim")
    b.cyl((0.0, 14.0, 0.0), (0, 1, 0), 9.6, 2.4, 5.4, 8, "CopperRoof")
    # 4-sided Clock Cupola tower + glowing clock faces, hands & gold spire finial
    b.box(-2.4, 2.4, 16.5, 20.6, -2.4, 2.4, "CreamTrim")
    b.box(-1.6, 1.6, 17.2, 20.0, -2.55, 2.55, "ClockFace")
    b.box(-2.55, 2.55, 17.2, 20.0, -1.6, 1.6, "ClockFace")
    # Crisp dark clock hands on all 4 faces + perimeter gazebo benches
    for sz in (-2.62, 2.62):
        b.box(-0.08, 0.08, 18.55, 19.65, sz - 0.04, sz + 0.04, "DarkSteel")
        b.box( 0.00, 0.95, 18.52, 18.68, sz - 0.04, sz + 0.04, "DarkSteel")
    for sx in (-2.62, 2.62):
        b.box(sx - 0.04, sx + 0.04, 18.55, 19.65, -0.08, 0.08, "DarkSteel")
        b.box(sx - 0.04, sx + 0.04, 18.52, 18.68,  0.00, 0.95, "DarkSteel")
    for bx in (-5.2, 5.2):
        b.box(bx - 0.75, bx + 0.75, 2.55, 2.85, -2.4, 2.4, "TimberWood")
        b.box(bx - 0.65, bx + 0.65, 1.45, 2.55, -2.1, -1.8, "DarkSteel")
        b.box(bx - 0.65, bx + 0.65, 1.45, 2.55,  1.8,  2.1, "DarkSteel")
    b.cyl((0.0, 22.2, 0.0), (0, 1, 0), 3.1, 0.25, 3.2, 8, "CopperRoof")
    b.cyl((0.0, 24.4, 0.0), (0, 1, 0), 0.16, 0.06, 1.8, 8, "GoldTrim")
    b.cyl((0.0, 10.0, 0.0), (0, 1, 0), 1.4, 1.4, 0.4, 10, "WarmLamp")       # interior chandelier
    obj = b.build(col)

    cb = BiomeBuilder("MT_Gemini_TownClockGazebo_Col")
    cb.box(-8.8, 8.8, 0.0, 1.45, -8.8, 8.8, "DarkSteel")
    cb.box(-9.2, 9.2, 10.4, 24.4, -9.2, 9.2, "DarkSteel")
    return obj, cb.build(col)


def build_lake_rust_pier(col):
    """Lake Rust wooden salvage pier on submerged pilings with mooring cleats & lantern post."""
    b = BiomeBuilder("MT_Gemini_LakeRustPier")
    # 8 heavy timber pilings extending down to y=-3.5 (water bed) and up to y=3.6 (bollards)
    for px in (-4.4, 4.4):
        for pz in (-9.0, -3.0, 3.0, 9.0):
            b.cyl((px, 0.2, pz), (0, 1, 0), 0.55, 0.52, 7.6, 8, "WeatheredWood")
            b.cyl((px, 3.95, pz), (0, 1, 0), 0.58, 0.58, 0.22, 8, "RustMetal")
    # Longitudinal timber stringers & plank deck (10W x 20L at y=2.1)
    for sx in (-4.0, 0.0, 4.0):
        b.box(sx - 0.35, sx + 0.35, 1.35, 1.95, -10.2, 10.2, "TimberWood")
    for idx in range(14):
        z0 = -10.0 + idx * 1.48
        b.box(-5.0, 5.0, 1.95, 2.28, z0, z0 + 1.28, "WeatheredWood" if idx % 3 == 0 else "TimberWood")
    # Steel mooring cleats + tall dock lantern post at end (-Z)
    for cx in (-4.4, 4.4):
        b.box(cx - 0.25, cx + 0.25, 2.28, 2.75, -8.2, -7.2, "DarkSteel")
    b.box(-4.6, -4.1, 2.28, 10.4, -9.3, -8.8, "DarkSteel")
    b.box(-4.5, -2.8, 9.8, 10.2, -9.2, -8.9, "DarkSteel")
    b.box(-3.6, -2.6, 8.4, 9.8, -9.5, -8.5, "WarmLamp")
    obj = b.build(col)

    cb = BiomeBuilder("MT_Gemini_LakeRustPier_Col")
    cb.box(-5.0, 5.0, 0.0, 2.28, -10.2, 10.2, "DarkSteel")
    return obj, cb.build(col)


def build_dustbowl_windmill(col):
    """Dustbowl 28-stud classic lattice steel ranch windmill with multi-blade rotor & tail vane."""
    b = BiomeBuilder("MT_Gemini_DustbowlWindmill")
    # 4 concrete footings & tapered steel tower legs landing dead-center on footings (4.0 -> 1.0 over y=0.8..22.8)
    for lx in (-4.0, 4.0):
        for lz in (-4.0, 4.0):
            b.box(lx - 0.85, lx + 0.85, 0.0, 1.0, lz - 0.85, lz + 0.85, "StoneGray")
            sx = 1.0 if lx > 0 else -1.0
            sz = 1.0 if lz > 0 else -1.0
            b.cyl((2.5 * sx, 11.8, 2.5 * sz), (-3.0 * sx, 22.0, -3.0 * sz), 0.28, 0.18, 22.4, 6, "GalvSteel")
    # Horizontal bracing rings & central pump rod
    for ry, rad in ((6.0, 3.3), (12.0, 2.4), (18.0, 1.6), (22.6, 1.0)):
        b.box(-rad, rad, ry - 0.18, ry + 0.18, -rad, -rad + 0.24, "DarkSteel")
        b.box(-rad, rad, ry - 0.18, ry + 0.18,  rad - 0.24, rad, "DarkSteel")
        b.box(-rad, -rad + 0.24, ry - 0.18, ry + 0.18, -rad, rad, "DarkSteel")
        b.box( rad - 0.24, rad,  ry - 0.18, ry + 0.18, -rad, rad, "DarkSteel")
    b.cyl((0.0, 11.8, 0.0), (0, 1, 0), 0.22, 0.22, 23.0, 8, "RustMetal")
    # Gearbox head & 12-blade multi-vane steel wind rotor (-Z front)
    b.box(-0.9, 0.9, 22.8, 24.4, -1.6, 1.4, "RustMetal")
    b.cyl((0.0, 23.6, -2.0), (0, 0, 1), 0.65, 0.65, 0.8, 10, "DarkSteel")
    for i in range(12):
        ang = math.radians(i * 30)
        bx, by = math.cos(ang) * 3.1, 23.6 + math.sin(ang) * 3.1
        b.cyl((bx, by, -2.1), (math.cos(ang), math.sin(ang), 0.0), 0.55, 0.95, 3.8, 4, "GalvSteel" if i % 2 == 0 else "RustMetal")
    # Rear directional tail vane fin (+Z)
    b.box(-0.14, 0.14, 23.4, 23.8, 1.4, 7.6, "DarkSteel")
    b.box(-0.18, 0.18, 22.0, 25.4, 5.2, 8.2, "ShelterRed")
    obj = b.build(col)

    cb = BiomeBuilder("MT_Gemini_DustbowlWindmill_Col")
    cb.box(-4.2, 4.2, 0.0, 23.5, -4.2, 4.2, "DarkSteel")
    return obj, cb.build(col)


def build_rusted_grain_silo(col):
    """Dustbowl/Rural 24-stud corrugated galvanized & rusted steel grain silo with domed roof & ladder."""
    b = BiomeBuilder("MT_Gemini_RustedGrainSilo")
    b.cyl((0.0, 0.8, 0.0), (0, 1, 0), 7.2, 7.0, 1.6, 16, "StoneGray")
    # Main corrugated cylindrical silo tank (radius 6.4, height 18.0)
    b.cyl((0.0, 10.6, 0.0), (0, 1, 0), 6.4, 6.4, 18.0, 16, "GalvSteel")
    for ry in (4.5, 8.5, 12.5, 16.5, 19.4):
        b.cyl((0.0, ry, 0.0), (0, 1, 0), 6.55, 6.55, 0.35, 16, "RustMetal")
    # Conical steel roof + top grain cap
    b.cyl((0.0, 21.8, 0.0), (0, 1, 0), 6.8, 1.2, 4.4, 16, "RustMetal")
    b.cyl((0.0, 24.4, 0.0), (0, 1, 0), 1.4, 1.4, 0.9, 12, "DarkSteel")
    # Side grain discharge chute & exterior steel ladder (-Z front)
    b.box(-2.4, 2.4, 1.6, 17.5, -7.8, -6.2, "DarkSteel")
    for lx in (-0.65, 0.65):
        b.box(lx - 0.08, lx + 0.08, 1.6, 19.6, -8.1, -7.9, "GalvSteel")
    for ly in range(3, 19, 2):
        b.box(-0.65, 0.65, ly - 0.07, ly + 0.07, -8.15, -7.85, "GalvSteel")
    obj = b.build(col)

    cb = BiomeBuilder("MT_Gemini_RustedGrainSilo_Col")
    cb.box(-7.2, 7.2, 0.0, 24.5, -8.1, 7.2, "DarkSteel")
    return obj, cb.build(col)


def build_bogwater_boardwalk(col):
    """Bogwater 16-stud modular elevated swamp boardwalk bridge with rope posts & moss trim."""
    b = BiomeBuilder("MT_Gemini_BogwaterBoardwalk")
    # 6 submerged swamp pilings + weathered deck planks (16L along X, 7W along Z)
    for px in (-7.2, 0.0, 7.2):
        for pz in (-3.2, 3.2):
            b.cyl((px, 0.6, pz), (0, 1, 0), 0.45, 0.42, 6.2, 8, "WeatheredWood")
    for sz in (-2.6, 0.0, 2.6):
        b.box(-8.0, 8.0, 1.25, 1.75, sz - 0.25, sz + 0.25, "TimberWood")
    for i in range(11):
        x0 = -7.8 + i * 1.44
        b.box(x0, x0 + 1.24, 1.75, 2.05, -3.5, 3.5, "WeatheredWood" if i % 2 == 0 else "TimberWood")
    # Rope handrails along both sides & hanging marsh lantern on center post
    for pz in (-3.2, 3.2):
        b.box(-7.4, 7.4, 3.2, 3.42, pz - 0.12, pz + 0.12, "RopeTan")
    b.box(-0.35, 0.35, 3.7, 6.4, -3.45, -2.95, "WeatheredWood")
    b.box(-0.4, 0.4, 5.2, 6.1, -2.8, -2.0, "WarmLamp")
    b.box(-6.8, -3.2, 2.05, 2.22, 2.5, 3.4, "MossGreen")
    obj = b.build(col)

    cb = BiomeBuilder("MT_Gemini_BogwaterBoardwalk_Col")
    cb.box(-8.0, 8.0, 0.0, 2.05, -3.5, 3.5, "DarkSteel")
    return obj, cb.build(col)


def build_whiteout_shelter(col):
    """Whiteout Valley — enterable steep A-frame insulated snow outpost shelter w/ open doorway & stove stack."""
    b = BiomeBuilder("MT_Gemini_WhiteoutShelter")
    W, D, H, y_fl = 10.5, 12.0, 15.0, 0.8
    # Elevated timber foundation + front snow deck
    b.box(-W, W, 0.0, y_fl, -D - 2.0, D, "WeatheredWood")
    # Back gable wall (solid)
    b.box(-W + 1.0, W - 1.0, y_fl, 8.0, D - 1.0, D, "TimberWood")
    b.box(-5.5, 5.5, 8.0, 13.5, D - 1.0, D, "TimberWood")
    # Front gable wall (-D) with OPEN 6.4x9.0 doorway (x=-3.2..3.2)!
    b.box(-W + 1.0, -3.2, y_fl, 8.0, -D, -D + 1.0, "TimberWood")
    b.box( 3.2,  W - 1.0, y_fl, 8.0, -D, -D + 1.0, "TimberWood")
    b.box(-6.0, 6.0, 9.8, 13.5, -D, -D + 1.0, "TimberWood")
    b.box(-3.4, -3.1, y_fl, 9.9, -D - 0.15, -D + 1.15, "DarkSteel")
    b.box( 3.1,  3.4, y_fl, 9.9, -D - 0.15, -D + 1.15, "DarkSteel")
    b.box(-3.4,  3.4, 9.6, 10.0, -D - 0.15, -D + 1.15, "DarkSteel")
    # Steep A-frame insulated red metal roof slabs + thick snow drift caps
    b.sloped_x(-W - 0.6, 0.0, y_fl + 0.6, H, 0.75, -D - 2.2, D + 0.8, "ShelterRed")
    b.sloped_x( 0.0, W + 0.6, H, y_fl + 0.6, 0.75, -D - 2.2, D + 0.8, "ShelterRed")
    b.sloped_x(-W - 0.5, 0.0, y_fl + 1.1, H + 0.55, 0.45, -D - 2.0, D + 0.6, "SnowWhite")
    b.sloped_x( 0.0, W + 0.5, H + 0.55, y_fl + 1.1, 0.45, -D - 2.0, D + 0.6, "SnowWhite")
    # Interior wood-burning stove, chimney stack & warm rescue beacon above doorway
    b.box(-2.2, 2.2, y_fl, 3.6, 5.5, 8.5, "DarkSteel")
    b.cyl((0.0, 10.8, 7.0), (0, 1, 0), 0.55, 0.55, 14.5, 8, "DarkSteel")
    b.box(-1.6, 1.6, 10.6, 11.4, -D - 0.8, -D, "WarmLamp")
    b.box(-3.0, 3.0, 12.2, 12.6, -2.0, 2.0, "WarmLamp")
    obj = b.build(col)

    # Hollow walkable A-frame collision proxy
    cb = BiomeBuilder("MT_Gemini_WhiteoutShelter_Col")
    cb.box(-W, W, 0.0, y_fl, -D - 2.0, D, "DarkSteel")
    cb.box(-W + 1.0, W - 1.0, y_fl, 13.5, D - 1.0, D, "DarkSteel")
    cb.box(-W + 1.0, -3.2, y_fl, 9.8, -D, -D + 1.0, "DarkSteel")
    cb.box( 3.2,  W - 1.0, y_fl, 9.8, -D, -D + 1.0, "DarkSteel")
    cb.box(-W, -W + 1.8, y_fl, 6.0, -D, D, "DarkSteel")
    cb.box( W - 1.8,  W, y_fl, 6.0, -D, D, "DarkSteel")
    cb.box(-7.5, 7.5, 9.8, H + 0.6, -D - 2.2, D + 0.8, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_BiomeLandmarks"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_BiomeLandmarks_Batch18")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_town_clock_gazebo(col),
        build_lake_rust_pier(col),
        build_dustbowl_windmill(col),
        build_rusted_grain_silo(col),
        build_bogwater_boardwalk(col),
        build_whiteout_shelter(col),
    ]

    print("\n=== MT_Gemini_BiomeLandmarks_Batch18_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_BiomeLandmarks_Batch18.blend"))


if __name__ == "__main__":
    main()
