#!/usr/bin/env python3
"""Motor Tycoon — Batch 25 (Town Life, Diner & Roadside Services Pack, Blender 5.3).

Builds 6 release-ready low-poly town & roadside service models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_RoadsideDiner        (32W x 15H x 20L | Enterable retro chrome & red highway diner w/ booths, counter & neon sign)
  2. MT_Gemini_AutoCarWashBay       (18W x 14H x 22L | Open 13.6W x 11H drive-through car wash bay w/ blue spin rollers & nozzles)
  3. MT_Gemini_RetroPylonSign       (10W x 24H x 4L  | Tall 50s roadside neon motel/town welcome pylon w/ arrow & glow strips)
  4. MT_Gemini_VendingMachinePair   (7.2W x 6.5H x 3D | Glowing red soda & blue snack vending machine duo for fuel/garage pads)
  5. MT_Gemini_RuralMailboxCluster  (7.6W x 4.6H x 2.2D | Timber roadside rural mailbox rack w/ 4 metal boxes & red flags)
  6. MT_Gemini_HydrantBollardSet    (6.2W x 3.2H x 2.0D | Classic red fire hydrant flanked by twin yellow concrete street bollards)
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
    "ChromeMetal":    (0.84, 0.86, 0.90, 0.18, 0.94),
    "GalvSteel":      (0.64, 0.67, 0.71, 0.34, 0.84),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.54, 0.58),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "DinerRed":       (0.80, 0.18, 0.16, 0.38, 0.18),
    "DinerCream":     (0.94, 0.90, 0.82, 0.55, 0.00),
    "WashBlue":       (0.18, 0.48, 0.78, 0.42, 0.22),
    "BrushCyan":      (0.24, 0.72, 0.88, 0.68, 0.00),
    "TimberWood":     (0.50, 0.34, 0.20, 0.82, 0.00),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "SignBoard":      (0.14, 0.16, 0.20, 0.58, 0.20),
    "WindowGlass":    (0.48, 0.72, 0.84, 0.14, 0.12),
    "AmberGlow":      (0.98, 0.76, 0.16, 0.14, 0.00),
    "CyanGlow":       (0.18, 0.88, 0.96, 0.14, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.14, 0.00),
    "RedGlow":        (0.96, 0.22, 0.18, 0.14, 0.00),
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


class TownBuilder:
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


def build_roadside_diner(col):
    """Enterable retro chrome & red 50s roadside diner (32W x 15H x 20L) with booths, counter & neon sign."""
    b = TownBuilder("MT_Gemini_RoadsideDiner")
    W, D, H, T, y_fl = 16.0, 9.5, 11.8, 0.9, 0.55
    b.box(-W - 0.6, W + 0.6, 0.0, y_fl, -D - 2.6, D + 0.6, "ConcreteBase")
    b.box(-W + 0.5, W - 0.5, y_fl, y_fl + 0.1, -D + 0.5, D - 0.5, "DinerCream")  # checkered-style light floor
    # Hollow chrome/steel exterior walls
    b.box(-W, W, y_fl, H, D - T, D, "ChromeMetal")                          # back wall
    b.box(-W, -W + T, y_fl, H, -D, D - T, "ChromeMetal")                    # left wall
    b.box( W - T, W,  y_fl, H, -D, D - T, "ChromeMetal")                    # right wall
    # Front wall (-D) with OPEN 6.4x8.6 double entry (x=-3.2..3.2) + wide wraparound diner windows
    b.box(-W, W, 9.2, H, -D, -D + T, "ChromeMetal")
    b.box(-W, -3.2, y_fl, 3.6, -D, -D + T, "ChromeMetal")
    b.box( 3.2,  W, y_fl, 3.6, -D, -D + T, "ChromeMetal")
    b.box(-W, -14.2, 3.6, 9.2, -D, -D + T, "ChromeMetal")
    b.box( 14.2,  W, 3.6, 9.2, -D, -D + T, "ChromeMetal")
    b.box(-4.2, -3.2, 3.6, 9.2, -D, -D + T, "ChromeMetal")
    b.box( 3.2,  4.2, 3.6, 9.2, -D, -D + T, "ChromeMetal")
    for wx0, wx1 in ((-14.2, -4.2), (4.2, 14.2)):
        b.box(wx0, wx1, 3.6, 8.8, -D + 0.25, -D + 0.55, "WindowGlass")
    # Classic red enamel beltline & glowing cyan/amber neon roof fascia!
    b.box(-W - 0.12, -3.2, 2.6, 3.4, -D - 0.14, -D, "DinerRed")
    b.box( 3.2,  W + 0.12, 2.6, 3.4, -D - 0.14, -D, "DinerRed")
    b.box(-W - 0.5, W + 0.5, H, H + 1.0, -D - 1.2, D + 0.5, "DinerRed")
    b.box(-W - 0.6, W + 0.6, H + 0.3, H + 0.6, -D - 1.35, -D - 1.15, "CyanGlow")
    # Rooftop vintage neon signboard
    b.box(-9.5, 9.5, H + 1.0, H + 4.2, -D - 0.6, -D + 0.2, "SignBoard")
    b.box(-9.2, 9.2, H + 1.3, H + 1.55, -D - 0.72, -D - 0.55, "AmberGlow")
    b.box(-9.2, 9.2, H + 3.65, H + 3.9, -D - 0.72, -D - 0.55, "AmberGlow")
    # WALK-IN INTERIOR: Long rear soda-fountain counter, chrome stools, red diner booths & ceiling lamps
    b.box(-10.5, 10.5, y_fl, 3.6, 2.8, 5.2, "DinerRed")
    b.box(-10.7, 10.7, 3.6, 3.9, 2.5, 5.4, "DinerCream")
    for sx in (-8.0, -4.0, 0.0, 4.0, 8.0):
        b.cyl((sx, 1.5, 1.2), (0, 1, 0), 0.16, 0.16, 1.9, 8, "ChromeMetal")
        b.cyl((sx, 2.55, 1.2), (0, 1, 0), 0.65, 0.65, 0.28, 10, "DinerRed")
    for bx in (-11.5, 11.5):
        b.box(bx - 2.2, bx + 2.2, y_fl, 2.8, -5.8, -3.4, "DinerCream")      # booth table
        b.box(bx - 2.2, bx + 2.2, y_fl, 3.4, -7.2, -5.9, "DinerRed")        # booth seat
    for lx in (-8.5, 0.0, 8.5):
        b.box(lx - 2.2, lx + 2.2, H - 0.5, H - 0.15, -2.5, 1.5, "WarmLamp")
    obj = b.build(col)

    cb = TownBuilder("MT_Gemini_RoadsideDiner_Col")
    cb.box(-W - 0.6, W + 0.6, 0.0, y_fl, -D - 2.6, D + 0.6, "DarkSteel")
    cb.box(-W, W, y_fl, H, D - T, D, "DarkSteel")
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkSteel")
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkSteel")
    cb.box(-W, -3.2, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box( 3.2,  W, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box(-3.2, 3.2, 9.2, H, -D, -D + T, "DarkSteel")
    cb.box(-W - 0.5, W + 0.5, H, H + 4.2, -D - 1.2, D + 0.5, "DarkSteel")
    cb.box(-10.5, 10.5, y_fl, 3.9, 2.8, 5.2, "DarkSteel")
    return obj, cb.build(col)


def build_auto_car_wash_bay(col):
    """Open 13.6W x 11H drive-through automatic car wash bay with spinning blue brush rollers!"""
    b = TownBuilder("MT_Gemini_AutoCarWashBay")
    # Concrete wash slab with center floor drain grate & yellow wheel guide rails
    b.box(-9.0, 9.0, 0.0, 0.45, -11.0, 11.0, "ConcreteBase")
    b.box(-1.2, 1.2, 0.45, 0.52, -9.8, 9.8, "DarkSteel")                    # center drain grate
    for gx in (-5.6, 5.6):
        b.box(gx - 0.32, gx + 0.32, 0.45, 1.05, -10.0, 10.0, "HazardYellow")
    # Open-ended steel & blue-clad wash tunnel (x=-9..-7 and x=7..9 -> 14W clear!)
    for sx in (-8.2, 8.2):
        b.box(sx - 0.85, sx + 0.85, 0.45, 12.2, -10.2, 10.2, "WashBlue")
        b.box(sx - 0.95, sx + 0.95, 4.2, 8.4, -7.5, 7.5, "WindowGlass")
    b.box(-9.2, 9.2, 11.4, 13.4, -10.8, 10.8, "WashBlue")
    b.box(-9.4, 9.4, 12.0, 12.5, -11.0, 11.0, "CyanGlow")
    # Twin vertical spinning cyan brush drums (tucked near walls so trucks pass cleanly!) & top overhead roller
    for bx in (-6.2, 6.2):
        b.cyl((bx, 5.8, 0.0), (0, 1, 0), 1.05, 1.05, 8.6, 12, "BrushCyan")
        b.cyl((bx, 5.8, 0.0), (0, 1, 0), 0.25, 0.25, 9.6, 8, "ChromeMetal")
    b.cyl((0.0, 10.2, 2.5), (1, 0, 0), 0.95, 0.95, 11.8, 12, "BrushCyan")
    # Front "ENTER" illuminated sign & overhead warm bay lights
    b.box(-5.5, 5.5, 11.6, 13.6, -11.3, -10.7, "SignBoard")
    b.box(-4.8, 4.8, 12.0, 13.2, -11.45, -11.25, "AmberGlow")
    for lz in (-5.5, 5.5):
        b.box(-4.2, 4.2, 11.15, 11.45, lz - 0.4, lz + 0.4, "WarmLamp")
    obj = b.build(col)

    cb = TownBuilder("MT_Gemini_AutoCarWashBay_Col")
    cb.box(-9.0, 9.0, 0.0, 0.45, -11.0, 11.0, "DarkSteel")
    cb.box(-9.1, -7.2, 0.45, 13.4, -10.8, 10.8, "DarkSteel")
    cb.box( 7.2,  9.1, 0.45, 13.4, -10.8, 10.8, "DarkSteel")
    cb.box(-9.2,  9.2, 11.2, 13.6, -10.8, 10.8, "DarkSteel")
    return obj, cb.build(col)


def build_retro_pylon_sign(col):
    b = TownBuilder("MT_Gemini_RetroPylonSign")
    # Tapered stone planter base + twin chrome/steel pylon masts rising to y=24
    b.box(-3.6, 3.6, 0.0, 1.8, -2.0, 2.0, "ConcreteBase")
    for px in (-2.2, 2.2):
        b.cyl((px, 12.8, 0.0), (0, 1, 0), 0.45, 0.35, 22.0, 8, "GalvSteel")
    # Main mid-height retro signboard cabinet + glowing cyan & amber neon bars
    b.box(-5.2, 5.2, 12.5, 19.5, -1.0, 1.0, "SignBoard")
    b.box(-5.4, 5.4, 12.2, 12.6, -1.15, 1.15, "DinerRed")
    b.box(-5.4, 5.4, 19.4, 19.8, -1.15, 1.15, "DinerRed")
    b.box(-4.8, 4.8, 13.1, 13.4, -1.18, 1.18, "CyanGlow")
    b.box(-4.8, 4.8, 18.6, 18.9, -1.18, 1.18, "AmberGlow")
    # Lower illuminated arrow blade pointing right (+X) & top red beacon star
    b.box(-3.5, 6.2, 8.2, 10.6, -0.6, 0.6, "DinerRed")
    b.box(-3.0, 5.6, 9.1, 9.7, -0.72, 0.72, "AmberGlow")
    b.cyl((0.0, 22.4, 0.0), (0, 0, 1), 1.85, 1.85, 0.65, 10, "DinerRed")
    b.cyl((0.0, 22.4, 0.0), (0, 0, 1), 1.35, 1.35, 0.78, 10, "WarmLamp")
    obj = b.build(col)

    cb = TownBuilder("MT_Gemini_RetroPylonSign_Col")
    cb.box(-3.6, 3.6, 0.0, 12.5, -2.0, 2.0, "DarkSteel")
    cb.box(-5.4, 5.4, 12.2, 24.2, -1.2, 1.2, "DarkSteel")
    return obj, cb.build(col)


def build_vending_machine_pair(col):
    b = TownBuilder("MT_Gemini_VendingMachinePair")
    # Left: Red glowing soda machine | Right: Blue glass-front snack machine
    for ox, body_mat, glow_mat in ((-1.9, "DinerRed", "AmberGlow"), (1.9, "WashBlue", "CyanGlow")):
        b.box(ox - 1.65, ox + 1.65, 0.0, 6.45, -1.45, 1.45, body_mat)
        b.box(ox - 1.70, ox + 1.70, 0.0, 0.35, -1.50, 1.50, "DarkSteel")
        b.box(ox - 1.35, ox + 0.65, 2.25, 5.85, -1.55, -1.35, glow_mat)     # lit display front
        b.box(ox + 0.85, ox + 1.45, 3.05, 4.85, -1.55, -1.35, "DarkSteel")  # keypad & coin slot
        b.box(ox - 1.35, ox + 1.35, 0.75, 1.65, -1.55, -1.35, "DarkSteel")  # pickup chute
    obj = b.build(col)

    cb = TownBuilder("MT_Gemini_VendingMachinePair_Col")
    cb.box(-3.6, 3.6, 0.0, 6.45, -1.55, 1.50, "DarkSteel")
    return obj, cb.build(col)


def build_rural_mailbox_cluster(col):
    b = TownBuilder("MT_Gemini_RuralMailboxCluster")
    # Twin weathered timber posts + horizontal crossbar supporting 4 metal rural mailboxes
    for px in (-2.8, 2.8):
        b.box(px - 0.25, px + 0.25, 0.0, 3.65, -0.25, 0.25, "TimberWood")
    b.box(-3.8, 3.8, 3.35, 3.72, -0.35, 0.35, "TimberWood")
    box_mats = ["GalvSteel", "DarkSteel", "WashBlue", "DinerRed"]
    for idx, mx in enumerate((-2.7, -0.9, 0.9, 2.7)):
        mk = box_mats[idx]
        b.box(mx - 0.55, mx + 0.55, 3.72, 4.45, -1.05, 1.05, mk)
        b.cyl((mx, 4.45, 0.0), (0, 0, 1), 0.55, 0.55, 2.10, 10, mk)         # rounded top
        b.box(mx + 0.56, mx + 0.66, 4.05, 4.78, -0.55, -0.38, "DinerRed")   # raised red mail flag
    obj = b.build(col)

    cb = TownBuilder("MT_Gemini_RuralMailboxCluster_Col")
    cb.box(-3.8, 3.8, 0.0, 4.85, -1.05, 1.05, "DarkSteel")
    return obj, cb.build(col)


def build_hydrant_bollard_set(col):
    b = TownBuilder("MT_Gemini_HydrantBollardSet")
    # Classic red cast-iron fire hydrant at center
    b.cyl((0.0, 0.18, 0.0), (0, 1, 0), 0.72, 0.65, 0.36, 10, "DarkSteel")
    b.cyl((0.0, 1.35, 0.0), (0, 1, 0), 0.52, 0.48, 2.05, 10, "DinerRed")
    b.cyl((0.0, 2.52, 0.0), (0, 1, 0), 0.58, 0.22, 0.42, 10, "DinerRed")
    b.cyl((0.0, 2.82, 0.0), (0, 1, 0), 0.16, 0.16, 0.24, 6, "ChromeMetal")  # top nut
    b.cyl((0.0, 1.75, 0.0), (1, 0, 0), 0.24, 0.24, 1.55, 8, "ChromeMetal")  # twin side nozzles
    b.cyl((0.0, 1.55, -0.55), (0, 0, 1), 0.30, 0.30, 0.36, 8, "ChromeMetal")
    # Twin protective yellow street bollards flanking the hydrant
    for bx in (-2.5, 2.5):
        b.cyl((bx, 0.20, 0.0), (0, 1, 0), 0.55, 0.52, 0.40, 10, "ConcreteBase")
        b.cyl((bx, 1.65, 0.0), (0, 1, 0), 0.36, 0.36, 2.65, 10, "HazardYellow")
        b.cyl((bx, 2.65, 0.0), (0, 1, 0), 0.38, 0.38, 0.32, 10, "DarkSteel")
    obj = b.build(col)

    cb = TownBuilder("MT_Gemini_HydrantBollardSet_Col")
    cb.box(-3.05, 3.05, 0.0, 3.05, -0.75, 0.75, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_TownLife"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_TownLife_Batch25")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_roadside_diner(col),
        build_auto_car_wash_bay(col),
        build_retro_pylon_sign(col),
        build_vending_machine_pair(col),
        build_rural_mailbox_cluster(col),
        build_hydrant_bollard_set(col),
    ]

    print("\n=== MT_Gemini_TownLife_Batch25_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_TownLife_Batch25.blend"))


if __name__ == "__main__":
    main()
