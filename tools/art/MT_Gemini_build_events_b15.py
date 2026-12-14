#!/usr/bin/env python3
"""Motor Tycoon — Batch 15 (Event & Mission Anchor Props Pack, Blender 5.3).

Builds 6 release-ready low-poly dynamic world-event & mission anchor models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_CargoSpillContainer    (Tipped/opened ribbed shipping container w/ spilled wooden crates & hazard cones)
  2. MT_Gemini_AbandonedConvoyTrailer (Rusted military/haulage flatbed trailer wreck w/ broken axle & cargo tarp)
  3. MT_Gemini_BuriedClassicDigSite   (Excavation dirt mound w/ protruding chrome tailfin, bumper & work floodlight)
  4. MT_Gemini_StormDebrisLog         (Fallen splintered pine trunk w/ broken branches & twin orange road cones)
  5. MT_Gemini_ContractBulletinKiosk  (Covered roadside timber/steel contract & rumour board w/ pinned notes & lamp)
  6. MT_Gemini_ScrapRushDropPod       (Heavy steel salvage drop hopper/cage w/ amber beacon, stripes & lift rings)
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
    "ContainerOrange": (0.82, 0.36, 0.14, 0.56, 0.32),
    "RustMetal":       (0.54, 0.27, 0.16, 0.78, 0.38),
    "DarkSteel":       (0.15, 0.16, 0.20, 0.56, 0.58),
    "BareMetal":       (0.66, 0.69, 0.73, 0.32, 0.84),
    "ChromeMetal":     (0.86, 0.88, 0.92, 0.16, 0.95),
    "ClassicTeal":     (0.24, 0.62, 0.60, 0.38, 0.28),
    "TailRed":         (0.86, 0.16, 0.14, 0.18, 0.00),
    "DirtBrown":       (0.42, 0.30, 0.20, 0.92, 0.00),
    "MudDark":         (0.28, 0.20, 0.14, 0.90, 0.00),
    "PineBark":        (0.32, 0.22, 0.14, 0.88, 0.00),
    "FreshPine":       (0.68, 0.52, 0.33, 0.78, 0.00),
    "PineDark":        (0.16, 0.32, 0.18, 0.84, 0.00),
    "CrateWood":       (0.60, 0.44, 0.26, 0.80, 0.00),
    "CanvasTarp":      (0.54, 0.52, 0.38, 0.86, 0.00),
    "SafetyOrange":    (0.90, 0.40, 0.10, 0.46, 0.10),
    "HazardYellow":    (0.94, 0.74, 0.14, 0.46, 0.12),
    "OffWhite":        (0.90, 0.89, 0.84, 0.62, 0.00),
    "SignBoard":       (0.16, 0.18, 0.22, 0.58, 0.20),
    "WarmLamp":        (0.98, 0.90, 0.62, 0.14, 0.00),
    "AmberGlow":       (0.98, 0.76, 0.18, 0.14, 0.00),
    "DarkRubber":      (0.09, 0.09, 0.10, 0.88, 0.00),
    "ConcreteBase":    (0.56, 0.56, 0.54, 0.84, 0.00),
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


class EventBuilder:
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


def build_cargo_spill_container(col):
    b = EventBuilder("MT_Gemini_CargoSpillContainer")
    # Open-ended ribbed shipping container (9W x 8.5H x 16L, open at -Z)
    W, H, D = 4.4, 8.4, 8.0
    b.box(-W, W, 0.0, 0.55, -D, D, "DarkSteel")                             # floor
    b.box(-W, W, H - 0.5, H, -D, D, "ContainerOrange")                      # roof
    b.box(-W, -W + 0.55, 0.55, H - 0.5, -D, D, "ContainerOrange")           # left wall
    b.box( W - 0.55, W,  0.55, H - 0.5, -D, D, "ContainerOrange")           # right wall
    b.box(-W, W, 0.55, H - 0.5, D - 0.55, D, "ContainerOrange")             # back wall
    for rz in (-6.5, -4.0, -1.5, 1.0, 3.5, 6.0):
        b.box(-W - 0.14, -W, 0.6, H - 0.6, rz - 0.25, rz + 0.25, "ContainerOrange")
        b.box( W, W + 0.14,  0.6, H - 0.6, rz - 0.25, rz + 0.25, "ContainerOrange")
    # Swung-open container rear doors (-Z end)
    b.box(-W - 3.2, -W + 0.3, 0.4, H - 0.4, -D - 0.4, -D + 0.1, "ContainerOrange")
    b.box( W - 0.3,  W + 3.2, 0.4, H - 0.4, -D - 0.4, -D + 0.1, "ContainerOrange")
    # Spilled wooden cargo crates tumbling out the front (-Z)
    crates = [
        (-2.2, 0.0, -9.8, 2.6, "CrateWood"),
        ( 1.2, 0.0, -10.8, 2.4, "CrateWood"),
        (-0.4, 2.4, -9.4, 2.0, "CrateWood"),
        (-1.4, 0.55, -5.2, 2.8, "CrateWood"),
        ( 1.5, 0.55, -3.5, 2.6, "CrateWood"),
    ]
    for cx, cy, cz, sz, mk in crates:
        hs = sz * 0.5
        b.box(cx - hs, cx + hs, cy, cy + sz, cz - hs, cz + hs, mk)
        b.box(cx - hs - 0.05, cx + hs + 0.05, cy + sz - 0.22, cy + sz + 0.04, cz - hs - 0.05, cz + hs + 0.05, "DarkSteel")
    # Twin safety cones + amber hazard strobe in front
    for kx in (-5.2, 5.2):
        b.box(kx - 0.65, kx + 0.65, 0.0, 0.22, -12.6, -11.3, "DarkRubber")
        b.cyl((kx, 1.15, -11.95), (0, 1, 0), 0.52, 0.14, 1.9, 8, "SafetyOrange")
        b.cyl((kx, 1.35, -11.95), (0, 1, 0), 0.36, 0.28, 0.35, 8, "OffWhite")
    b.cyl((0.0, H + 0.45, -D + 0.6), (0, 1, 0), 0.42, 0.36, 0.85, 10, "AmberGlow")
    obj = b.build(col)

    cb = EventBuilder("MT_Gemini_CargoSpillContainer_Col")
    cb.box(-W, W, 0.0, H, -D, D, "DarkSteel")
    cb.box(-3.6, 2.6, 0.0, 4.4, -12.2, -D, "DarkSteel")
    return obj, cb.build(col)


def build_abandoned_convoy_trailer(col):
    b = EventBuilder("MT_Gemini_AbandonedConvoyTrailer")
    # Heavy rusted flatbed trailer chassis tilted slightly down at front (-Z)
    b.sloped_z(-4.2, 4.2, 1.65, 2.85, 0.55, -10.5, 10.5, "RustMetal")
    b.sloped_z(-3.8, 3.8, 1.80, 3.00, 0.20, -10.2, 10.2, "CrateWood")       # weathered deck planks
    # Front fifth-wheel hitch kingpin & collapsed landing gear legs
    b.box(-3.6, 3.6, 0.0, 1.25, -9.8, -8.8, "DarkSteel")
    b.cyl((0.0, 0.75, -10.0), (0, 1, 0), 0.35, 0.35, 1.2, 8, "DarkSteel")
    # Rear tandem rubber dual-wheels (z=5.5, 8.6)
    for wz in (5.5, 8.6):
        b.cyl((0.0, 1.25, wz), (1, 0, 0), 0.28, 0.28, 8.8, 8, "DarkSteel")
        for wx in (-4.1, 4.1):
            b.cyl((wx, 1.25, wz), (1, 0, 0), 1.25, 1.25, 0.95, 12, "DarkRubber")
            b.cyl((wx, 1.25, wz), (1, 0, 0), 0.55, 0.55, 1.02, 8, "RustMetal")
    # Bent rusted side stake rails
    for sz in (-8.0, -4.0, 0.0, 4.0, 8.0):
        b.box(-4.35, -4.0, 2.2, 5.2, sz - 0.18, sz + 0.18, "RustMetal")
        b.box( 4.0,  4.35, 2.2, 5.2, sz - 0.18, sz + 0.18, "RustMetal")
    # Tarp-draped military/industrial salvage cargo mound on deck
    b.box(-3.4, 3.4, 2.4, 6.2, -5.8, 5.4, "CanvasTarp")
    b.box(-2.8, 2.8, 6.2, 7.1, -4.6, 4.2, "CanvasTarp")
    for sz in (-4.2, 0.0, 4.2):
        b.box(-3.55, 3.55, 2.3, 6.3, sz - 0.14, sz + 0.14, "HazardYellow")  # cargo tie-down straps
    obj = b.build(col)

    cb = EventBuilder("MT_Gemini_AbandonedConvoyTrailer_Col")
    cb.box(-4.5, 4.5, 0.0, 7.1, -10.5, 10.5, "DarkSteel")
    return obj, cb.build(col)


def build_buried_classic_dig_site(col):
    b = EventBuilder("MT_Gemini_BuriedClassicDigSite")
    # Layered excavated dirt & mud mound
    b.cyl((0.0, 1.1, 0.0), (0, 1, 0), 7.4, 5.6, 2.2, 10, "DirtBrown")
    b.cyl((-1.2, 2.2, 0.8), (0, 1, 0), 4.6, 2.6, 2.0, 8, "MudDark")
    b.cyl((2.8, 0.9, -1.8), (0, 1, 0), 3.4, 2.0, 1.8, 8, "DirtBrown")
    # Protruding iconic 1959-style teal classic car rear tailfin & chrome bumper!
    b.sloped_z(-2.6, 2.6, 1.8, 3.6, 1.6, -4.8, 1.6, "ClassicTeal")          # trunk deck emerging from dirt
    for fx in (-2.5, 2.5):
        b.sloped_z(fx - 0.35, fx + 0.35, 2.6, 5.1, 1.2, -4.4, 1.2, "ClassicTeal")  # dramatic twin tailfins
        b.cyl((fx, 4.15, -4.35), (0, 0, 1), 0.28, 0.22, 0.9, 8, "TailRed")         # bullet tail lamps
        b.box(fx - 0.18, fx + 0.18, 4.95, 5.20, -4.3, 1.1, "ChromeMetal")          # chrome fin trim
    b.box(-2.95, 2.95, 1.5, 2.35, -5.2, -4.4, "ChromeMetal")                # heavy chrome rear bumper
    # Timber dig-site shoring planks & portable yellow tripod work floodlight
    b.box(-6.8, -5.8, 0.0, 3.2, -3.5, 3.5, "CrateWood")
    b.cyl((5.4, 3.2, -4.2), (0, 1, 0), 0.14, 0.12, 6.4, 6, "HazardYellow")
    b.box(4.6, 6.2, 6.0, 7.1, -4.6, -3.8, "DarkSteel")
    b.box(4.75, 6.05, 6.15, 6.95, -4.72, -4.55, "WarmLamp")
    obj = b.build(col)

    cb = EventBuilder("MT_Gemini_BuriedClassicDigSite_Col")
    cb.box(-7.0, 7.0, 0.0, 5.2, -5.4, 6.8, "DarkSteel")
    return obj, cb.build(col)


def build_storm_debris_log(col):
    b = EventBuilder("MT_Gemini_StormDebrisLog")
    # Fallen splintered pine trunk lying across road (along X, 16 studs wide)
    b.cyl((0.0, 1.25, 0.0), (1, 0, 0), 1.35, 0.95, 15.6, 9, "PineBark")
    # Splintered light-wood cut/broken ends
    b.cyl((-7.85, 1.25, 0.0), (1, 0, 0), 1.22, 1.22, 0.16, 9, "FreshPine")
    b.cyl(( 7.85, 1.25, 0.0), (1, 0, 0), 0.85, 0.85, 0.16, 9, "FreshPine")
    # Broken protruding branches & crushed pine foliage tufts (grounded cleanly >= y=0)
    b.cyl((-3.2, 2.4, -1.1), (0.3, 0.65, -0.7), 0.36, 0.16, 3.4, 7, "PineBark")
    b.cyl(( 2.6, 2.1,  1.2), (-0.2, 0.55, 0.8), 0.32, 0.14, 3.2, 7, "PineBark")
    b.cyl(( 5.2, 2.35, -0.9), (0.5, 0.45, -0.7), 1.45, 0.35, 3.4, 7, "PineDark")
    b.cyl((-4.8, 2.35,  0.8), (-0.4, 0.5, 0.7), 1.35, 0.30, 3.0, 7, "PineDark")
    # Twin orange reflective road cones placed in front (-Z)
    for kx in (-5.6, 5.6):
        b.box(kx - 0.65, kx + 0.65, 0.0, 0.22, -3.4, -2.1, "DarkRubber")
        b.cyl((kx, 1.15, -2.75), (0, 1, 0), 0.52, 0.14, 1.9, 8, "SafetyOrange")
        b.cyl((kx, 1.35, -2.75), (0, 1, 0), 0.36, 0.28, 0.35, 8, "OffWhite")
    obj = b.build(col)

    cb = EventBuilder("MT_Gemini_StormDebrisLog_Col")
    cb.box(-7.9, 7.9, 0.0, 2.6, -1.6, 1.6, "DarkSteel")
    return obj, cb.build(col)


def build_contract_bulletin_kiosk(col):
    b = EventBuilder("MT_Gemini_ContractBulletinKiosk")
    # Concrete base pad + twin heavy timber/steel posts
    b.box(-5.6, 5.6, 0.0, 0.45, -2.2, 2.2, "ConcreteBase")
    for px in (-4.8, 4.8):
        b.box(px - 0.38, px + 0.38, 0.45, 9.6, -0.38, 0.38, "PineBark")
        b.box(px - 0.52, px + 0.52, 0.45, 1.4, -0.52, 0.52, "DarkSteel")
    # Framed cork/slate contract & rumour notice board (y=3.0..8.4)
    b.box(-4.6, 4.6, 3.0, 8.4, -0.45, 0.45, "DarkSteel")
    b.box(-4.2, 4.2, 3.4, 8.0, -0.55, 0.55, "CrateWood")
    # Pinned white & amber contract flyers on both faces
    for fx, fy, mk in ((-2.8, 6.4, "OffWhite"), (-0.6, 6.6, "HazardYellow"), (1.8, 6.2, "OffWhite"),
                       (-2.2, 4.4, "HazardYellow"), (0.4, 4.6, "OffWhite"), (2.6, 4.5, "SafetyOrange")):
        b.box(fx - 0.72, fx + 0.72, fy - 0.82, fy + 0.82, -0.62, -0.52, mk)
        b.box(fx - 0.72, fx + 0.72, fy - 0.82, fy + 0.82,  0.52,  0.62, mk)
    # Pitched protective gable rain roof + warm under-eave reading lamp
    b.sloped_z(-5.8, 5.8, 9.2, 11.2, 0.42, -2.4, 0.0, "DarkSteel")
    b.sloped_z(-5.8, 5.8, 11.2, 9.2, 0.42,  0.0, 2.4, "DarkSteel")
    b.box(-3.2, 3.2, 8.95, 9.25, -1.5, -0.8, "WarmLamp")
    b.box(-3.2, 3.2, 8.95, 9.25,  0.8,  1.5, "WarmLamp")
    obj = b.build(col)

    cb = EventBuilder("MT_Gemini_ContractBulletinKiosk_Col")
    cb.box(-5.6, 5.6, 0.0, 11.2, -2.2, 2.2, "DarkSteel")
    return obj, cb.build(col)


def build_scrap_rush_drop_pod(col):
    b = EventBuilder("MT_Gemini_ScrapRushDropPod")
    # Heavy 10x10 industrial steel salvage rush drop cage/hopper with open top
    W, H = 5.0, 6.4
    b.box(-W, W, 0.0, 0.85, -W, W, "DarkSteel")
    b.box(-W - 0.2, W + 0.2, 0.0, 0.55, -W - 0.2, -W, "HazardYellow")
    b.box(-W - 0.2, W + 0.2, 0.0, 0.55,  W, W + 0.2, "HazardYellow")
    # 4 heavy corner stanchions + top lifting eye rings
    for cx in (-W + 0.45, W - 0.45):
        for cz in (-W + 0.45, W - 0.45):
            b.box(cx - 0.48, cx + 0.48, 0.85, H, cz - 0.48, cz + 0.48, "SafetyOrange")
            b.cyl((cx, H + 0.55, cz), (1, 0, 0), 0.42, 0.42, 0.26, 8, "BareMetal")
    # Slotted cage containment walls + top hazard rim
    for wy in (2.2, 4.2, 6.0):
        b.box(-W, W, wy - 0.25, wy + 0.25, -W, -W + 0.35, "DarkSteel")
        b.box(-W, W, wy - 0.25, wy + 0.25,  W - 0.35, W, "DarkSteel")
        b.box(-W, -W + 0.35, wy - 0.25, wy + 0.25, -W, W, "DarkSteel")
        b.box( W - 0.35, W,  wy - 0.25, wy + 0.25, -W, W, "DarkSteel")
    # Glowing amber Scrap Rush beacon mast on front-right corner
    b.box(W - 0.6, W + 0.2, H, H + 2.4, -W - 0.2, -W + 0.6, "DarkSteel")
    b.cyl((W - 0.2, H + 2.85, -W + 0.2), (0, 1, 0), 0.52, 0.44, 0.95, 10, "AmberGlow")
    # Pile of scrap steel plates inside the drop cage
    b.box(-3.6, 3.4, 0.85, 2.8, -3.4, 3.2, "RustMetal")
    b.box(-2.4, 2.8, 2.8, 4.1, -2.2, 2.4, "BareMetal")
    obj = b.build(col)

    cb = EventBuilder("MT_Gemini_ScrapRushDropPod_Col")
    cb.box(-W - 0.2, W + 0.2, 0.0, H + 0.8, -W - 0.2, W + 0.2, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_EventProps"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_EventProps_Batch15")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_cargo_spill_container(col),
        build_abandoned_convoy_trailer(col),
        build_buried_classic_dig_site(col),
        build_storm_debris_log(col),
        build_contract_bulletin_kiosk(col),
        build_scrap_rush_drop_pod(col),
    ]

    print("\n=== MT_Gemini_EventProps_Batch15_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_EventProps_Batch15.blend"))


if __name__ == "__main__":
    main()
