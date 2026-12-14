#!/usr/bin/env python3
"""Motor Tycoon — Batch 2 (v2 Enterable & Polished): Westfield Trader Row Part 1.

Spacious, walk-in enterable, architecturally unique buildings (1 unit = 1 stud, +Y up, -Z street front):
  1. MT_Gemini_MillersHardware    (~34 x 20 x 26 studs) — Stepped brick/timber hardware store, deep braced porch,
                                    open double-door entry, display windows, interior counter, shelves & roof trusses.
  2. MT_Gemini_IronworksEquipment (~36 x 24 x 28 studs) — Industrial monitor-roof steel hall, exposed I-beam ribs,
                                    wide open roll-up bay + side door, interior gantry crane, sales desk & display pads.
  3. MT_Gemini_LocalScrapDealer   (~28 x 17 x 24 studs) — Salvage HQ cabin + covered open-air weigh/sorting pavilion,
                                    corrugated asymmetric roof, walk-in office with counter & price board, steel H-columns.

Every building exports:
  - Combined multi-material OBJ + MTL
  - Per-material split OBJs in parts_by_material/ (for Roblox MeshPart.Color tinting)
  - Hollow walkable multi-box collision proxy (*_Col.obj) with open doorways & interiors
  - Master .blend file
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
    "BrickRed":       (0.58, 0.31, 0.23, 0.78, 0.00),
    "IronSteel":      (0.39, 0.43, 0.48, 0.52, 0.50),
    "ScrapGreen":     (0.31, 0.47, 0.34, 0.72, 0.15),
    "DarkTrim":       (0.14, 0.15, 0.18, 0.62, 0.38),
    "LightStone":     (0.82, 0.79, 0.72, 0.74, 0.00),
    "ConcreteFloor":  (0.56, 0.56, 0.54, 0.82, 0.00),
    "WarmWood":       (0.52, 0.35, 0.21, 0.78, 0.00),
    "LightWood":      (0.68, 0.52, 0.34, 0.76, 0.00),
    "WindowGlass":    (0.52, 0.72, 0.82, 0.16, 0.10),
    "BareMetal":      (0.62, 0.65, 0.69, 0.36, 0.82),
    "SafetyOrange":   (0.86, 0.42, 0.12, 0.46, 0.10),
    "HazardYellow":   (0.90, 0.73, 0.16, 0.48, 0.10),
    "SignBoard":      (0.16, 0.18, 0.22, 0.58, 0.20),
    "RustMetal":      (0.54, 0.29, 0.18, 0.78, 0.35),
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


def build_millers_hardware(col):
    """Spacious 32x24 walk-in brick & timber hardware store with false-front parapet,
    pitched gable roof, braced timber front porch, open 8x9.5 double doorway, display windows,
    interior plank floor, checkout counter, back/side shelving racks, and exposed roof rafters.
    """
    b = BuildingBuilder("MT_Gemini_MillersHardware")
    W, D, H, T = 16.0, 12.0, 15.0, 1.0  # 32 wide x 24 deep x 15 eave (20.5 ridge)
    y_fl = 0.6

    # Foundation + interior timber plank floor + porch deck extending to z = -17.5
    b.box(-W - 0.3, W + 0.3, 0.0, y_fl, -D - 5.5, D + 0.3, "LightStone")
    b.box(-W + T, W - T, y_fl, y_fl + 0.15, -D + T, D - T, "LightWood")
    b.box(-W, W, y_fl, y_fl + 0.12, -D - 5.2, -D, "WarmWood")
    # Porch entry steps at center front
    b.box(-5.0, 5.0, 0.0, 0.32, -D - 6.6, -D - 5.5, "LightStone")

    # Back wall (solid) & Side walls (hollow room)
    b.box(-W, W, y_fl, H, D - T, D, "BrickRed")
    b.box(-W, -W + T, y_fl, H, -D, D - T, "BrickRed")
    b.box( W - T, W,  y_fl, H, -D, D - T, "BrickRed")
    # Exterior corner stone quoins
    for sx in (-W - 0.12, W - 0.68):
        for sz in (-D - 0.12, D - 0.68):
            b.box(sx, sx + 0.80, y_fl, H, sz, sz + 0.80, "LightStone")

    # Front wall (-D .. -D+T) with OPEN 8-stud wide x 9.5-stud tall double doorway + 2 recessed display windows
    # Header above door & windows
    b.box(-W + T, W - T, 10.1, H, -D, -D + T, "BrickRed")
    # Piers flanking doorway (x = -4.0 .. 4.0 is completely OPEN!)
    b.box(-6.0, -4.0, y_fl, 10.1, -D, -D + T, "BrickRed")
    b.box( 4.0,  6.0, y_fl, 10.1, -D, -D + T, "BrickRed")
    # Outer front wall corners beyond display windows (windows at x = +-6.0 .. +-13.2)
    b.box(-W + T, -13.2, y_fl, 10.1, -D, -D + T, "BrickRed")
    b.box( 13.2,  W - T, y_fl, 10.1, -D, -D + T, "BrickRed")
    # Lower knee walls under display windows + stone sills + window frames & glass
    for sx0, sx1 in ((-13.2, -6.0), (6.0, 13.2)):
        b.box(sx0, sx1, y_fl, 3.4, -D, -D + T, "BrickRed")
        b.box(sx0 - 0.2, sx1 + 0.2, 3.1, 3.6, -D - 0.4, -D + T + 0.2, "LightStone")
        b.box(sx0, sx1, 3.6, 9.6, -D + 0.35, -D + 0.55, "WindowGlass")
        # Window mullions
        mid = 0.5 * (sx0 + sx1)
        b.box(mid - 0.12, mid + 0.12, 3.6, 9.6, -D + 0.25, -D + 0.65, "DarkTrim")
        b.box(sx0, sx1, 6.4, 6.65, -D + 0.25, -D + 0.65, "DarkTrim")
    # Doorway frame + propped-open double timber doors swung inward
    b.box(-4.2, -3.9, y_fl, 10.2, -D - 0.15, -D + T + 0.15, "WarmWood")
    b.box( 3.9,  4.2, y_fl, 10.2, -D - 0.15, -D + T + 0.15, "WarmWood")
    b.box(-4.2,  4.2, 9.9, 10.3, -D - 0.15, -D + T + 0.15, "WarmWood")
    b.box(-4.0, -3.7, y_fl + 0.1, 9.8, -D + T, -D + T + 3.4, "WarmWood")  # left open door leaf
    b.box( 3.7,  4.0, y_fl + 0.1, 9.8, -D + T, -D + T + 3.4, "WarmWood")  # right open door leaf

    # Stepped American Hardware False-Front Parapet + Blank Signboard
    b.box(-W - 0.4, W + 0.4, H, H + 2.8, -D - 0.3, -D + 1.1, "BrickRed")
    b.box(-10.5, 10.5, H + 2.8, H + 5.2, -D - 0.3, -D + 1.1, "BrickRed")
    b.box(-W - 0.7, W + 0.7, H + 2.6, H + 3.1, -D - 0.6, -D + 1.3, "LightStone")
    b.box(-10.9, 10.9, H + 5.0, H + 5.6, -D - 0.6, -D + 1.3, "LightStone")
    b.box(-12.5, 12.5, H + 0.4, H + 4.0, -D - 0.65, -D - 0.25, "SignBoard")
    b.box(-12.8, 12.8, H + 0.2, H + 0.45, -D - 0.75, -D - 0.25, "WarmWood")
    b.box(-12.8, 12.8, H + 4.0, H + 4.25, -D - 0.75, -D - 0.25, "WarmWood")

    # Pitched Gable Roof behind parapet (ridge along Z, slopes left & right)
    b.sloped_x(-W - 0.8, 0.0, H - 0.2, H + 4.6, 0.7, -D + 0.8, D + 0.8, "DarkTrim")
    b.sloped_x(0.0, W + 0.8, H + 4.6, H - 0.2, 0.7, -D + 0.8, D + 0.8, "DarkTrim")
    # Back gable triangle infill (stepped cleanly)
    b.box(-W + 2.0, W - 2.0, H, H + 1.8, D - T, D, "BrickRed")
    b.box(-9.0, 9.0, H + 1.8, H + 3.4, D - T, D, "BrickRed")
    # Exposed interior timber roof trusses
    for tz in (-5.0, 1.0, 7.0):
        b.box(-W + T, W - T, H - 0.6, H + 0.1, tz - 0.3, tz + 0.3, "WarmWood")

    # Deep Covered Timber Front Porch with 6 Posts + Crossbeam
    b.sloped_z(-W - 0.4, W + 0.4, 10.4, 12.2, 0.45, -D - 5.6, -D, "DarkTrim")
    b.box(-W - 0.4, W + 0.4, 9.8, 10.4, -D - 5.4, -D - 4.8, "WarmWood")
    for px in (-15.0, -9.8, -4.6, 4.6, 9.8, 15.0):
        b.box(px - 0.28, px + 0.28, y_fl, 9.9, -D - 5.2, -D - 4.65, "WarmWood")

    # WALK-IN INTERIOR: Checkout Counter + Cash Register + Shelving Racks
    # L-shaped sales counter at back-right
    b.box(2.5, 13.0, y_fl + 0.15, 4.0, 2.5, 4.6, "WarmWood")
    b.box(2.2, 13.3, 4.0, 4.3, 2.2, 4.9, "LightWood")
    b.box(2.5, 4.6, y_fl + 0.15, 4.0, 4.6, 9.5, "WarmWood")
    b.box(8.8, 10.6, 4.3, 5.5, 3.0, 4.2, "BareMetal")  # register
    # Back wall tool pegboard & shelving bays
    for sx in (-10.5, -3.5, 8.0):
        b.box(sx - 2.8, sx + 2.8, y_fl + 0.15, 9.5, D - T - 2.2, D - T - 0.2, "DarkTrim")
        for sy in (2.6, 4.8, 7.0):
            b.box(sx - 2.6, sx + 2.6, sy, sy + 0.25, D - T - 2.1, D - T - 0.3, "LightWood")
    # Left wall hardware aisle rack
    b.box(-W + T + 0.2, -W + T + 2.4, y_fl + 0.15, 8.2, -5.5, 5.5, "DarkTrim")
    for sy in (2.4, 4.5, 6.6):
        b.box(-W + T + 0.3, -W + T + 2.3, sy, sy + 0.22, -5.3, 5.3, "LightWood")

    # POLISH PASS A DETAILS: Wall sconces, porch crates, ceiling lights, POS monitor & shelf stock
    for lx in (-5.2, 5.2):
        b.box(lx - 0.35, lx + 0.35, 8.4, 9.2, -D - 0.75, -D, "DarkTrim")
        b.box(lx - 0.25, lx + 0.25, 8.0, 8.45, -D - 0.65, -D - 0.15, "WarmLamp")
    # Hanging signboard iron brackets
    for bx in (-11.0, 0.0, 11.0):
        b.box(bx - 0.22, bx + 0.22, H + 3.9, H + 4.5, -D - 0.85, -D - 0.1, "DarkTrim")
    # Porch supply crate & lumber stack beside left display window (clear of doorway)
    b.box(-14.2, -11.4, y_fl + 0.12, 2.8, -D - 4.4, -D - 1.6, "WarmWood")
    b.box(-13.8, -11.8, 2.8, 4.5, -D - 4.0, -D - 2.0, "LightWood")
    # Rooftop HVAC unit & duct pipe
    b.box(6.0, 11.0, H + 1.8, H + 3.9, 2.5, 6.8, "BareMetal")
    b.box(6.3, 10.7, H + 3.9, H + 4.3, 2.8, 6.5, "DarkTrim")
    # Interior ceiling light strips + POS monitor + stocked shelf toolboxes
    for lz in (-4.5, 3.5):
        b.box(-7.0, 7.0, H - 0.8, H - 0.45, lz - 0.4, lz + 0.4, "DarkTrim")
        b.box(-6.6, 6.6, H - 0.92, H - 0.78, lz - 0.28, lz + 0.28, "WarmLamp")
    b.box(9.0, 10.4, 4.6, 5.4, 2.9, 3.1, "ScreenGlow")
    for sx in (-11.4, -9.2, -4.4, -2.2):
        b.box(sx - 0.7, sx + 0.7, 2.85, 3.8, D - T - 1.8, D - T - 0.6, "SafetyOrange")
        b.box(sx - 0.5, sx + 0.5, 5.05, 6.0, D - T - 1.7, D - T - 0.7, "BareMetal")

    obj = b.build(col)

    # HOLLOW WALKABLE COLLISION PROXY (floor, roof, 3 walls, split front wall leaving 8x9.5 doorway open)
    cb = BuildingBuilder("MT_Gemini_MillersHardware_Col")
    cb.box(-W - 0.3, W + 0.3, 0.0, y_fl, -D - 5.5, D + 0.3, "DarkTrim")        # Floor + porch
    cb.box(-W, W, y_fl, H, D - T, D, "DarkTrim")                                # Back wall
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkTrim")                          # Left wall
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkTrim")                          # Right wall
    cb.box(-W + T, -4.0, y_fl, H, -D, -D + T, "DarkTrim")                       # Front-left wall
    cb.box( 4.0,  W - T, y_fl, H, -D, -D + T, "DarkTrim")                       # Front-right wall
    cb.box(-4.0,  4.0, 10.1, H, -D, -D + T, "DarkTrim")                         # Doorway lintel
    cb.box(-W - 0.8, W + 0.8, H, H + 4.6, -D - 0.6, D + 0.8, "DarkTrim")        # Roof volume
    cb.box(2.5, 13.0, y_fl, 4.3, 2.5, 4.6, "DarkTrim")                          # Interior counter
    return obj, cb.build(col)


def build_ironworks_equipment(col):
    """Spacious 34x26 walk-in industrial steel hall with raised clerestory monitor roof,
    exposed exterior I-beam buttresses, wide OPEN 12x11.5 roll-up bay door + side entry,
    interior overhead orange gantry crane, heavy sales desk, machinery display plinths,
    and tall brick/steel forge smokestack.
    """
    b = BuildingBuilder("MT_Gemini_IronworksEquipment")
    W, D, H, T = 17.0, 13.0, 16.5, 1.0  # 34 wide x 26 deep x 16.5 eave (22 monitor ridge)
    y_fl = 0.6

    # Concrete shop floor slab + front drive apron
    b.box(-W - 0.5, W + 0.5, 0.0, y_fl, -D - 3.5, D + 0.5, "ConcreteFloor")
    b.box(-W - 0.5, W + 0.5, y_fl, y_fl + 0.12, -D - 3.5, -D - 2.9, "SafetyOrange")

    # Back wall & Side walls (hollow industrial hall)
    b.box(-W, W, y_fl, H, D - T, D, "IronSteel")
    b.box(-W, -W + T, y_fl, H, -D, D - T, "IronSteel")
    b.box( W - T, W,  y_fl, H, -D, D - T, "IronSteel")

    # Exterior structural steel I-beam buttresses along sides & front corners
    for bz in (-D, -6.5, 0.0, 6.5, D - 0.8):
        b.box(-W - 0.65, -W + 0.1, y_fl, H + 0.4, bz - 0.35, bz + 0.45, "DarkTrim")
        b.box( W - 0.1,  W + 0.65, y_fl, H + 0.4, bz - 0.35, bz + 0.45, "DarkTrim")
    # Safety orange industrial wraparound stripe
    b.box(-W - 0.25, -W, 1.0, 2.0, -D, D, "SafetyOrange")
    b.box( W,  W + 0.25, 1.0, 2.0, -D, D, "SafetyOrange")

    # Front wall (-D .. -D+T): HUGE OPEN roll-up bay (x = -6.0 .. 6.0, y = y_fl .. 12.0) + right personnel door (x = 9.5 .. 13.5, y = y_fl .. 9.5)
    b.box(-W + T, W - T, 12.0, H, -D, -D + T, "IronSteel")                # Upper front fascia wall
    b.box(-W + T, -6.0, y_fl, 12.0, -D, -D + T, "IronSteel")              # Front-left wall
    b.box( 6.0,    9.5, y_fl, 12.0, -D, -D + T, "IronSteel")              # Pier between bay and door
    b.box(13.5,  W - T, y_fl, 12.0, -D, -D + T, "IronSteel")              # Front-right corner
    b.box( 9.5,   13.5, 9.5,  12.0, -D, -D + T, "IronSteel")              # Lintel over personnel door
    # Front safety stripes on solid piers
    b.box(-W + T, -6.0, 1.0, 2.0, -D - 0.15, -D, "SafetyOrange")
    b.box( 6.0,    9.5, 1.0, 2.0, -D - 0.15, -D, "SafetyOrange")
    b.box(13.5,  W - T, 1.0, 2.0, -D - 0.15, -D, "SafetyOrange")
    # Rolled-up steel bay door housing + partial retracted slats at top of bay
    b.box(-6.4, 6.4, 11.4, 12.9, -D - 0.9, -D + 0.6, "DarkTrim")
    b.box(-6.0, 6.0, 10.6, 11.4, -D + 0.1, -D + 0.4, "BareMetal")
    # Heavy bay bollards & side office window
    for bx in (-6.6, 6.6):
        b.box(bx - 0.35, bx + 0.35, y_fl, 4.2, -D - 1.4, -D - 0.7, "SafetyOrange")
    b.box(-14.2, -8.2, 4.5, 9.2, -D - 0.25, -D + 0.25, "DarkTrim")
    b.box(-13.8, -8.6, 4.9, 8.8, -D - 0.30, -D + 0.30, "WindowGlass")
    # Overhanging steel rain canopy + blank fascia signboard
    b.sloped_z(-W - 0.4, W + 0.4, 12.8, 13.6, 0.35, -D - 3.6, -D, "DarkTrim")
    b.box(-13.5, 13.5, 13.8, 16.2, -D - 0.55, -D - 0.1, "SignBoard")
    b.box(-13.7, 13.7, 13.5, 13.8, -D - 0.65, -D - 0.1, "SafetyOrange")

    # Pitched Metal Roof + Raised Clerestory Monitor Skylight Roof!
    b.sloped_x(-W - 0.8, -6.5, H - 0.2, H + 2.8, 0.6, -D - 0.6, D + 0.6, "DarkTrim")
    b.sloped_x( 6.5,  W + 0.8, H + 2.8, H - 0.2, 0.6, -D - 0.6, D + 0.6, "DarkTrim")
    # Raised monitor walls with clerestory windows on both sides
    b.box(-6.5, -5.9, H + 2.4, H + 5.2, -D + 0.5, D - 0.5, "WindowGlass")
    b.box( 5.9,  6.5, H + 2.4, H + 5.2, -D + 0.5, D - 0.5, "WindowGlass")
    b.box(-6.5,  6.5, H + 2.4, H + 5.2, -D + 0.4, -D + 1.1, "IronSteel")
    b.box(-6.5,  6.5, H + 2.4, H + 5.2,  D - 1.1,  D - 0.4, "IronSteel")
    b.sloped_x(-7.2, 0.0, H + 5.1, H + 6.4, 0.55, -D - 0.2, D + 0.2, "DarkTrim")
    b.sloped_x( 0.0, 7.2, H + 6.4, H + 5.1, 0.55, -D - 0.2, D + 0.2, "DarkTrim")

    # Tall Forge Smokestack at back-right
    b.box(10.5, 13.8, H + 1.0, H + 10.5, 6.5, 9.8, "BrickRed")
    b.box(10.1, 14.2, H + 10.5, H + 11.2, 6.1, 10.2, "DarkTrim")
    b.box(10.2, 14.1, H + 5.8, H + 6.6, 6.2, 10.1, "SafetyOrange")

    # WALK-IN INTERIOR: Overhead Orange Gantry Crane + Heavy Sales Desk + Machinery Plinths
    # Side gantry rails
    b.box(-W + T, -W + T + 0.8, 12.6, 13.4, -D + 1.5, D - 1.5, "DarkTrim")
    b.box( W - T - 0.8, W - T,  12.6, 13.4, -D + 1.5, D - 1.5, "DarkTrim")
    # Orange bridge crane beam spanning interior + trolley hoist
    b.box(-W + T + 0.4, W - T - 0.4, 13.4, 14.5, -1.5, 0.2, "SafetyOrange")
    b.box(-2.5, 1.5, 12.2, 13.4, -1.3, 0.0, "DarkTrim")
    # Heavy industrial sales desk at back-right
    b.box(4.5, 14.0, y_fl, 4.1, 4.0, 6.4, "DarkTrim")
    b.box(4.2, 14.3, 4.1, 4.4, 3.7, 6.7, "BareMetal")
    # Two raised machinery display plinths on left side of shop floor
    for pz in (-5.5, 4.5):
        b.box(-14.2, -8.2, y_fl, 1.4, pz - 2.6, pz + 2.6, "DarkTrim")
        b.box(-14.4, -8.0, 1.2, 1.45, pz - 2.7, pz + 2.7, "SafetyOrange")

    # POLISH PASS A DETAILS: Industrial bay floodlights, side electrical conduit, high-bay lamps & display props
    for lx in (-7.2, 0.0, 7.2):
        b.box(lx - 0.6, lx + 0.6, 12.2, 12.7, -D - 3.2, -D - 2.2, "DarkTrim")
        b.box(lx - 0.45, lx + 0.45, 12.05, 12.25, -D - 3.05, -D - 2.35, "WarmLamp")
    # Side exterior power junction box & conduit pipe
    b.box(W, W + 0.7, 3.5, 6.8, -4.0, -1.2, "DarkTrim")
    b.box(W, W + 0.4, 6.8, H - 1.0, -2.8, -2.4, "BareMetal")
    # Interior high-bay ceiling lights & sales desk monitor
    for lz in (-5.0, 5.0):
        b.box(-4.0, 4.0, H + 1.8, H + 2.2, lz - 0.5, lz + 0.5, "DarkTrim")
        b.box(-3.6, 3.6, H + 1.6, H + 1.85, lz - 0.35, lz + 0.35, "WarmLamp")
    b.box(8.0, 10.2, 4.4, 5.8, 4.4, 5.2, "DarkTrim")
    b.box(8.2, 10.0, 4.6, 5.6, 4.25, 4.45, "ScreenGlow")
    # Display steel anvil & gearbox mockups on left machinery plinths
    b.box(-12.4, -10.0, 1.45, 3.6, -6.5, -4.5, "BareMetal")
    b.box(-12.8, -9.6, 3.6, 4.4, -6.8, -4.2, "DarkTrim")
    b.box(-12.6, -9.8, 1.45, 3.9, 3.2, 5.8, "RustMetal")

    obj = b.build(col)

    # HOLLOW WALKABLE COLLISION PROXY
    cb = BuildingBuilder("MT_Gemini_IronworksEquipment_Col")
    cb.box(-W - 0.5, W + 0.5, 0.0, y_fl, -D - 3.5, D + 0.5, "DarkTrim")
    cb.box(-W, W, y_fl, H, D - T, D, "DarkTrim")
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkTrim")
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkTrim")
    cb.box(-W + T, -6.0, y_fl, H, -D, -D + T, "DarkTrim")
    cb.box( 6.0,    9.5, y_fl, H, -D, -D + T, "DarkTrim")
    cb.box(13.5,  W - T, y_fl, H, -D, -D + T, "DarkTrim")
    cb.box(-6.0,    6.0, 11.4, H, -D, -D + T, "DarkTrim")
    cb.box( 9.5,   13.5,  9.5, H, -D, -D + T, "DarkTrim")
    cb.box(-W - 0.8, W + 0.8, H, H + 6.4, -D - 0.6, D + 0.6, "DarkTrim")
    cb.box(4.5, 14.0, y_fl, 4.4, 4.0, 6.4, "DarkTrim")
    return obj, cb.build(col)


def build_local_scrap_dealer(col):
    """Spacious 28x22 Salvage Yard HQ: a walk-in weathered-green office cabin on the right
    connected under one sweeping asymmetric corrugated steel roof to an open-air covered
    drive-up/weigh-in sorting pavilion on the left (steel H-columns, interior counter,
    pass-through window, hazard bumpers, roof vent & floodlight mast).
    """
    b = BuildingBuilder("MT_Gemini_LocalScrapDealer")
    W, D, T = 14.0, 11.0, 0.9  # 28 wide x 22 deep total footprint
    y_fl = 0.5

    # Full concrete yard pad (left open weigh bay x=-14..0, right walk-in office x=0..14)
    b.box(-W, W, 0.0, y_fl, -D, D, "ConcreteFloor")
    # Embedded metal weigh-scale platform in the left covered bay
    b.box(-12.5, -1.8, y_fl, y_fl + 0.16, -7.5, 7.5, "BareMetal")
    b.box(-12.7, -1.6, y_fl, y_fl + 0.18, -7.7, -7.2, "HazardYellow")
    b.box(-12.7, -1.6, y_fl, y_fl + 0.18,  7.2,  7.7, "HazardYellow")

    # RIGHT SIDE: Walk-in Office Cabin (x = 0.0 .. 13.5, z = -8.5 .. 10.0, height 12.5)
    ox0, ox1, oz0, oz1, oH = 0.0, 13.5, -8.5, 10.0, 12.5
    b.box(ox0, ox1, y_fl, oH, oz1 - T, oz1, "ScrapGreen")                # Back wall
    b.box(ox1 - T, ox1, y_fl, oH, oz0, oz1 - T, "ScrapGreen")            # Right wall
    # Left cabin wall (faces covered weigh bay) with large pass-through window
    b.box(ox0, ox0 + T, y_fl, 4.0, oz0, oz1 - T, "ScrapGreen")
    b.box(ox0, ox0 + T, 8.2, oH, oz0, oz1 - T, "ScrapGreen")
    b.box(ox0, ox0 + T, 4.0, 8.2, oz0, -3.5, "ScrapGreen")
    b.box(ox0, ox0 + T, 4.0, 8.2,  4.5, oz1 - T, "ScrapGreen")
    b.box(ox0 - 0.8, ox0 + T + 0.4, 3.6, 4.1, -3.7, 4.7, "BareMetal")    # Pass-through counter ledge
    # Front cabin wall (-8.5) with OPEN 6.0-stud wide x 9.0-stud tall walk-in doorway (x = 3.5 .. 9.5)
    b.box(ox0, 3.5, y_fl, oH, oz0, oz0 + T, "ScrapGreen")
    b.box(9.5, ox1, y_fl, oH, oz0, oz0 + T, "ScrapGreen")
    b.box(3.5, 9.5, 9.5, oH, oz0, oz0 + T, "ScrapGreen")
    b.box(3.3, 3.6, y_fl, 9.6, oz0 - 0.15, oz0 + T + 0.15, "DarkTrim")
    b.box(9.4, 9.7, y_fl, 9.6, oz0 - 0.15, oz0 + T + 0.15, "DarkTrim")
    b.box(3.3, 9.7, 9.4, 9.8, oz0 - 0.15, oz0 + T + 0.15, "DarkTrim")
    # Hazard yellow base trim around cabin
    b.box(ox0 - 0.1, 3.5, 0.7, 1.5, oz0 - 0.12, oz0, "HazardYellow")
    b.box(9.5, ox1 + 0.1, 0.7, 1.5, oz0 - 0.12, oz0, "HazardYellow")
    b.box(ox1, ox1 + 0.12, 0.7, 1.5, oz0, oz1, "HazardYellow")

    # LEFT SIDE: Open-Air Covered Weigh & Sorting Pavilion — heavy steel H-columns + truss beams
    for pz in (-9.5, 0.0, 9.5):
        b.box(-13.4, -12.4, y_fl, 14.5, pz - 0.45, pz + 0.45, "DarkTrim")
        b.box(-13.6, -12.2, y_fl, 2.2, pz - 0.6, pz + 0.6, "HazardYellow")  # bumper base
    # Longitudinal steel girder connecting columns
    b.box(-13.5, -12.3, 13.8, 14.8, -10.2, 10.2, "DarkTrim")
    # Steel cross trusses spanning bay to cabin
    for pz in (-9.5, 0.0, 9.5):
        b.box(-12.8, 13.5, 13.0, 13.8, pz - 0.3, pz + 0.3, "RustMetal")

    # Sweeping Asymmetric Slanted Corrugated Steel Roof over BOTH bay & cabin!
    b.sloped_x(-W - 0.8, W + 0.8, 15.2, 13.0, 0.55, -D - 0.6, D + 0.6, "DarkTrim")
    for rz in (-9.0, -5.4, -1.8, 1.8, 5.4, 9.0):
        b.sloped_x(-W - 0.5, W + 0.5, 15.45, 13.25, 0.22, rz - 0.25, rz + 0.25, "BareMetal")

    # Front Fascia Signboard spanning above the pavilion & office
    b.box(-11.5, 11.5, 14.4, 17.2, -D - 0.5, -D + 0.1, "SignBoard")
    b.box(-11.7, 11.7, 14.1, 14.4, -D - 0.6, -D + 0.1, "HazardYellow")
    # Rooftop exhaust vent + scrap yard mast
    b.box(4.5, 7.5, 13.4, 15.6, 2.5, 5.5, "BareMetal")
    b.box(4.2, 7.8, 15.6, 16.0, 2.2, 5.8, "DarkTrim")

    # WALK-IN OFFICE INTERIOR: Sales Counter, Price Board Frame & Storage Crate
    b.box(2.0, 11.5, y_fl, 3.9, 3.0, 5.2, "RustMetal")
    b.box(1.8, 11.7, 3.9, 4.2, 2.8, 5.4, "BareMetal")
    b.box(2.8, 10.8, 5.2, 9.2, oz1 - T - 0.3, oz1 - T, "SignBoard")      # Interior price board
    b.box(2.6, 11.0, 5.0, 5.25, oz1 - T - 0.4, oz1 - T, "HazardYellow")

    # POLISH PASS A DETAILS: Weigh-scale digital readout pillar, pavilion floodlights, cabin AC & desk screen
    b.box(-1.6, -0.4, y_fl, 5.2, -7.8, -6.6, "DarkTrim")
    b.box(-1.5, -0.5, 3.8, 5.0, -7.95, -7.75, "ScreenGlow")
    for pz in (-5.5, 5.5):
        b.box(-8.0, -6.0, 12.6, 13.0, pz - 0.5, pz + 0.5, "DarkTrim")
        b.box(-7.8, -6.2, 12.45, 12.65, pz - 0.35, pz + 0.35, "WarmLamp")
    # Cabin side AC box + interior ceiling light + payout monitor
    b.box(ox1, ox1 + 1.4, 5.0, 7.2, 0.5, 3.5, "BareMetal")
    b.box(4.5, 9.0, oH - 0.6, oH - 0.25, 0.5, 1.5, "WarmLamp")
    b.box(5.6, 7.6, 4.2, 5.5, 3.6, 4.3, "DarkTrim")
    b.box(5.8, 7.4, 4.4, 5.3, 3.45, 3.65, "ScreenGlow")

    obj = b.build(col)

    # HOLLOW WALKABLE COLLISION PROXY
    cb = BuildingBuilder("MT_Gemini_LocalScrapDealer_Col")
    cb.box(-W, W, 0.0, y_fl, -D, D, "DarkTrim")
    cb.box(ox0, ox1, y_fl, oH, oz1 - T, oz1, "DarkTrim")
    cb.box(ox1 - T, ox1, y_fl, oH, oz0, oz1 - T, "DarkTrim")
    cb.box(ox0, ox0 + T, y_fl, oH, oz0, oz1 - T, "DarkTrim")
    cb.box(ox0, 3.5, y_fl, oH, oz0, oz0 + T, "DarkTrim")
    cb.box(9.5, ox1, y_fl, oH, oz0, oz0 + T, "DarkTrim")
    cb.box(3.5, 9.5, 9.5, oH, oz0, oz0 + T, "DarkTrim")
    for pz in (-9.5, 0.0, 9.5):
        cb.box(-13.5, -12.3, y_fl, 14.5, pz - 0.5, pz + 0.5, "DarkTrim")
    cb.box(-W - 0.8, W + 0.8, 13.0, 15.5, -D - 0.6, D + 0.6, "DarkTrim")
    cb.box(2.0, 11.5, y_fl, 4.2, 3.0, 5.2, "DarkTrim")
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
    col = bpy.data.collections.new("MT_Gemini_Buildings_Batch2")
    bpy.context.scene.collection.children.link(col)

    m_obj, m_col = build_millers_hardware(col)
    i_obj, i_col = build_ironworks_equipment(col)
    s_obj, s_col = build_local_scrap_dealer(col)

    for c_obj in (m_col, i_col, s_col):
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))

    print("\n=== MT_Gemini_Buildings_Batch2_v2_Report ===")
    for obj in (m_obj, i_obj, s_obj):
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Buildings_Batch2.blend"))


if __name__ == "__main__":
    main()
