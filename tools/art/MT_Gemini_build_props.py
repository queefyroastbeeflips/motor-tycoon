#!/usr/bin/env python3
"""Motor Tycoon — Batch 1 Tool & Yard Props Builder (Blender 5.3 / 4.x / 3.6+ compatible).

Builds three Roblox-ready low-poly assets (1 unit = 1 stud, Y-up, -Z forward):
  1. MT_Gemini_CuttingTorch       (pivot at grip center; named groups TorchGrip & NozzleAnchor)
  2. MT_Gemini_ScrapSortingBin    (pivot at ground center; forklift channels, folded rim, amber plate)
  3. MT_Gemini_MillersSupplyCrate (pivot at ground center; stackable frame, handle cutouts, panel seam, blank cream ID plate)

Exports separate OBJ + MTL files (plus simple playable collision proxies), renders previews, and saves .blend.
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
    "PaintedSteel_Teal":  (0.18, 0.44, 0.36, 0.62, 0.30),
    "PaintedSteel_Olive": (0.37, 0.41, 0.24, 0.64, 0.28),
    "PaintedSteel_Torch": (0.55, 0.16, 0.12, 0.55, 0.35),
    "DarkSteel":          (0.16, 0.17, 0.22, 0.58, 0.55),
    "DarkRubber":         (0.09, 0.09, 0.10, 0.88, 0.00),
    "BareMetal":          (0.62, 0.64, 0.68, 0.38, 0.85),
    "BrassMetal":         (0.83, 0.69, 0.22, 0.34, 0.88),
    "AmberAccent":        (0.94, 0.51, 0.08, 0.45, 0.10),
    "CreamPlate":         (0.88, 0.84, 0.72, 0.72, 0.00),
}


def get_or_create_material(mat_key):
    if mat_key in bpy.data.materials:
        return bpy.data.materials[mat_key]
    r, g, b, rough, metal = PALETTE[mat_key]
    mat = bpy.data.materials.new(name=mat_key)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (
            srgb_to_linear(r),
            srgb_to_linear(g),
            srgb_to_linear(b),
            1.0,
        )
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return mat


def to_blender(x, y, z):
    """Maps Roblox game frame (X right, Y up, Z back) to Blender (X, -Z, Y)."""
    return Vector((float(x), float(-z), float(y)))


class PropMeshBuilder:
    def __init__(self, obj_name):
        self.obj_name = obj_name
        self.bm = bmesh.new()
        self.mat_slots = []
        self.face_groups = []

    def _mat_index(self, mat_key):
        if mat_key not in self.mat_slots:
            self.mat_slots.append(mat_key)
        return self.mat_slots.index(mat_key)

    def _register_face(self, face, mat_key, group_name):
        face.material_index = self._mat_index(mat_key)
        self.face_groups.append(group_name)
        return face

    def add_box(self, x0, x1, y0, y1, z0, z1, mat_key, group="Body"):
        vs = [
            self.bm.verts.new(to_blender(x, y, z))
            for z in (z0, z1)
            for y in (y0, y1)
            for x in (x0, x1)
        ]
        quads = [
            (0, 1, 3, 2),
            (4, 6, 7, 5),
            (0, 4, 5, 1),
            (2, 3, 7, 6),
            (0, 2, 6, 4),
            (1, 5, 7, 3),
        ]
        for q in quads:
            f = self.bm.faces.new([vs[i] for i in q])
            self._register_face(f, mat_key, group)

    def add_prism_x(self, pts_yz, x0, x1, mat_key, group="Body"):
        n = len(pts_yz)
        v_l = [self.bm.verts.new(to_blender(x0, y, z)) for (y, z) in pts_yz]
        v_r = [self.bm.verts.new(to_blender(x1, y, z)) for (y, z) in pts_yz]
        for i in range(n):
            j = (i + 1) % n
            f = self.bm.faces.new([v_l[i], v_r[i], v_r[j], v_l[j]])
            self._register_face(f, mat_key, group)
        self._register_face(self.bm.faces.new(v_l), mat_key, group)
        self._register_face(self.bm.faces.new(v_r[::-1]), mat_key, group)

    def add_cylinder(self, center, axis, r0, r1, length, sides, mat_key, group="Body", cap0=True, cap1=True):
        ax, ay, az = axis
        al = math.sqrt(ax * ax + ay * ay + az * az)
        ax, ay, az = ax / al, ay / al, az / al
        if abs(ay) < 0.9:
            ux, uy, uz = -az, 0.0, ax
        else:
            ux, uy, uz = 1.0, 0.0, 0.0
        ul = math.sqrt(ux * ux + uy * uy + uz * uz)
        ux, uy, uz = ux / ul, uy / ul, uz / ul
        vx = ay * uz - az * uy
        vy = az * ux - ax * uz
        vz = ax * uy - ay * ux

        cx, cy, cz = center
        half = length * 0.5
        ring0, ring1 = [], []
        for i in range(sides):
            ang = 2.0 * math.pi * i / sides
            ca, sa = math.cos(ang), math.sin(ang)
            dx = ca * ux + sa * vx
            dy = ca * uy + sa * vy
            dz = ca * uz + sa * vz
            ring0.append(self.bm.verts.new(to_blender(cx - half * ax + r0 * dx, cy - half * ay + r0 * dy, cz - half * az + r0 * dz)))
            ring1.append(self.bm.verts.new(to_blender(cx + half * ax + r1 * dx, cy + half * ay + r1 * dy, cz + half * az + r1 * dz)))

        for i in range(sides):
            j = (i + 1) % sides
            f = self.bm.faces.new([ring0[i], ring1[i], ring1[j], ring0[j]])
            self._register_face(f, mat_key, group)
        if cap0:
            self._register_face(self.bm.faces.new(ring0), mat_key, group)
        if cap1:
            self._register_face(self.bm.faces.new(ring1[::-1]), mat_key, group)

    def build_object(self, collection):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.obj_name + "_Mesh")
        self.bm.to_mesh(mesh)
        mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
        mesh.update()

        obj = bpy.data.objects.new(self.obj_name, mesh)
        collection.objects.link(obj)
        for mat_key in self.mat_slots:
            obj.data.materials.append(get_or_create_material(mat_key))

        group_verts = {}
        for poly, gname in zip(mesh.polygons, self.face_groups):
            group_verts.setdefault(gname, set()).update(poly.vertices)
        for gname, v_indices in group_verts.items():
            vg = obj.vertex_groups.new(name=gname)
            vg.add(sorted(v_indices), 1.0, "REPLACE")

        self.bm.free()
        return obj


def build_cutting_torch(col):
    b = PropMeshBuilder("MT_Gemini_CuttingTorch")

    grip_prof = [(-0.62, 0.14), (-0.62, 0.66), (0.28, 0.46), (0.28, -0.06)]
    b.add_prism_x(grip_prof, -0.20, 0.20, "DarkRubber", group="TorchGrip")
    for k in range(3):
        t = 0.22 + k * 0.24
        y0 = -0.62 + t * 0.90
        zf = 0.14 - t * 0.20
        zb = 0.66 - t * 0.20
        b.add_box(-0.22, 0.22, y0, y0 + 0.09, zf - 0.02, zb + 0.02, "DarkRubber", group="TorchGrip")

    b.add_box(-0.23, 0.23, -0.70, -0.62, 0.11, 0.69, "PaintedSteel_Torch", group="TorchGrip")
    b.add_cylinder((-0.09, -0.78, 0.30), (0, 1, 0), 0.055, 0.065, 0.16, 8, "BareMetal", group="TorchGrip")
    b.add_cylinder(( 0.09, -0.78, 0.48), (0, 1, 0), 0.055, 0.065, 0.16, 8, "BareMetal", group="TorchGrip")

    b.add_box(-0.11, 0.11, -0.34, -0.27, -0.44, 0.12, "PaintedSteel_Torch", group="TorchGrip")
    guard_front = [(-0.34, -0.44), (-0.34, -0.36), (0.14, -0.40), (0.14, -0.48)]
    b.add_prism_x(guard_front, -0.11, 0.11, "PaintedSteel_Torch", group="TorchGrip")
    trig_prof = [(-0.20, -0.22), (-0.20, -0.14), (0.10, -0.10), (0.10, -0.18)]
    b.add_prism_x(trig_prof, -0.06, 0.06, "AmberAccent", group="TorchGrip")

    b.add_box(-0.22, 0.22, 0.22, 0.50, -0.50, 0.54, "PaintedSteel_Torch", group="TorchBody")
    b.add_box(-0.15, 0.15, 0.50, 0.57, -0.42, 0.44, "PaintedSteel_Torch", group="TorchBody")

    b.add_cylinder((0.26, 0.36, 0.24), (1, 0, 0), 0.07, 0.07, 0.08, 8, "BareMetal", group="TorchBody")
    b.add_cylinder((0.33, 0.36, 0.24), (1, 0, 0), 0.16, 0.15, 0.08, 10, "AmberAccent", group="TorchBody")
    b.add_cylinder((0.0, 0.36, 0.60), (0, 0, 1), 0.06, 0.06, 0.12, 8, "BareMetal", group="TorchBody")
    b.add_cylinder((0.0, 0.36, 0.69), (0, 0, 1), 0.13, 0.11, 0.08, 10, "AmberAccent", group="TorchBody")

    b.add_cylinder((0.0, 0.41, -0.92), (0, 0, -1), 0.065, 0.060, 0.86, 10, "BareMetal", group="TorchBody")
    b.add_cylinder((0.0, 0.28, -0.90), (0, 0, -1), 0.055, 0.050, 0.82, 8, "BareMetal", group="TorchBody")
    b.add_box(-0.11, 0.11, 0.21, 0.49, -1.28, -1.16, "PaintedSteel_Torch", group="TorchBody")

    ang = math.radians(35.0)
    dy, dz = -math.sin(ang), -math.cos(ang)
    b.add_cylinder((0.0, 0.35, -1.34), (0, dy, dz), 0.11, 0.10, 0.18, 10, "BrassMetal", group="TorchBody")
    tip_len = 0.36
    tip_cy = 0.35 + dy * (0.09 + tip_len * 0.5)
    tip_cz = -1.34 + dz * (0.09 + tip_len * 0.5)
    b.add_cylinder((0.0, tip_cy, tip_cz), (0, dy, dz), 0.085, 0.052, tip_len, 10, "BrassMetal", group="TorchBody")

    tip_end_y = 0.35 + dy * (0.09 + tip_len)
    tip_end_z = -1.34 + dz * (0.09 + tip_len)
    r_anc = 0.03
    b.add_box(-r_anc, r_anc, tip_end_y - r_anc, tip_end_y + r_anc, tip_end_z - r_anc, tip_end_z + r_anc, "AmberAccent", group="NozzleAnchor")

    torch_obj = b.build_object(col)

    empty = bpy.data.objects.new("MT_Gemini_CuttingTorch_NozzleAnchor", None)
    empty.empty_display_type = "ARROWS"
    empty.empty_display_size = 0.25
    empty.location = to_blender(0.0, tip_end_y, tip_end_z)
    empty.parent = torch_obj
    col.objects.link(empty)

    cb = PropMeshBuilder("MT_Gemini_CuttingTorch_Col")
    cb.add_box(-0.30, 0.30, -0.82, 0.58, -1.72, 0.74, "DarkSteel", group="Collision")
    col_obj = cb.build_object(col)
    return torch_obj, col_obj


def build_scrap_sorting_bin(col):
    b = PropMeshBuilder("MT_Gemini_ScrapSortingBin")

    W, D = 3.20, 2.20
    H_base, H_top, H_rim, T = 0.55, 3.10, 3.30, 0.28
    y_floor = H_base + 0.30

    for cx in (-2.75, 0.0, 2.75):
        b.add_box(cx - 0.35, cx + 0.35, 0.0, H_base, -D + 0.05, D - 0.05, "DarkSteel", group="BinBase")
    b.add_box(-W, W, H_base, y_floor, -D, D, "PaintedSteel_Teal", group="BinBody")

    b.add_box(-W, W, y_floor, H_top, -D, -D + T, "PaintedSteel_Teal", group="BinBody")
    b.add_box(-W, W, y_floor, H_top,  D - T, D,  "PaintedSteel_Teal", group="BinBody")
    b.add_box(-W, -W + T, y_floor, H_top, -D + T, D - T, "PaintedSteel_Teal", group="BinBody")
    b.add_box( W - T, W,  y_floor, H_top, -D + T, D - T, "PaintedSteel_Teal", group="BinBody")

    b.add_box(-0.12, 0.12, y_floor, y_floor + 0.35, -D + T, D - T, "DarkSteel", group="BinBody")
    for sx in (-W, W):
        x0 = sx - (0.10 if sx < 0 else 0.0)
        x1 = sx + (0.0 if sx < 0 else 0.10)
        for cz in (-1.35, 0.0, 1.35):
            b.add_box(x0, x1, y_floor, H_top, cz - 0.14, cz + 0.14, "PaintedSteel_Teal", group="BinBody")

    rim_out, rim_in = 0.16, 0.14
    b.add_box(-W - rim_out, W + rim_out, H_top, H_rim, -D - rim_out, -D + T + rim_in, "DarkSteel", group="BinRim")
    b.add_box(-W - rim_out, W + rim_out, H_top, H_rim,  D - T - rim_in, D + rim_out, "DarkSteel", group="BinRim")
    b.add_box(-W - rim_out, -W + T + rim_in, H_top, H_rim, -D + T + rim_in, D - T - rim_in, "DarkSteel", group="BinRim")
    b.add_box( W - T - rim_in, W + rim_out,  H_top, H_rim, -D + T + rim_in, D - T - rim_in, "DarkSteel", group="BinRim")
    b.add_box(-W - rim_out, W + rim_out, H_top - 0.18, H_top, -D - rim_out, -D, "DarkSteel", group="BinRim")
    b.add_box(-W - rim_out, W + rim_out, H_top - 0.18, H_top,  D, D + rim_out, "DarkSteel", group="BinRim")

    b.add_box(-1.35, 1.35, 1.45, 2.45, -D - 0.08, -D, "AmberAccent", group="AccentPlate")
    for bx in (-1.20, 1.20):
        for by in (1.60, 2.30):
            b.add_box(bx - 0.06, bx + 0.06, by - 0.06, by + 0.06, -D - 0.12, -D - 0.08, "BareMetal", group="AccentPlate")

    bin_obj = b.build_object(col)

    cb = PropMeshBuilder("MT_Gemini_ScrapSortingBin_Col")
    cb.add_box(-W, W, 0.0, y_floor, -D, D, "DarkSteel", group="Collision")
    cb.add_box(-W - rim_out, W + rim_out, y_floor, H_rim, -D - rim_out, -D + T, "DarkSteel", group="Collision")
    cb.add_box(-W - rim_out, W + rim_out, y_floor, H_rim,  D - T, D + rim_out, "DarkSteel", group="Collision")
    cb.add_box(-W - rim_out, -W + T, y_floor, H_rim, -D + T, D - T, "DarkSteel", group="Collision")
    cb.add_box( W - T, W + rim_out,  y_floor, H_rim, -D + T, D - T, "DarkSteel", group="Collision")
    col_obj = cb.build_object(col)
    return bin_obj, col_obj


def build_millers_supply_crate(col):
    b = PropMeshBuilder("MT_Gemini_MillersSupplyCrate")

    W, F = 1.92, 2.00
    y_bot, y_seam0, y_seam1, H_frame = 0.24, 1.70, 1.78, 3.40

    for sx in (-1.45, 1.45):
        b.add_box(sx - 0.25, sx + 0.25, 0.0, y_bot, -1.70, 1.70, "DarkSteel", group="CrateFrame")

    b.add_box(-W, W, y_bot, y_seam0, -W, W, "PaintedSteel_Olive", group="CrateBody")
    b.add_box(-W + 0.05, W - 0.05, y_seam0, y_seam1, -W + 0.05, W - 0.05, "DarkSteel", group="CrateBody")

    b.add_box(-W + 0.22, W - 0.22, y_seam1, 3.24, -W + 0.22, W - 0.22, "DarkSteel", group="CrateBody")
    b.add_box(-W, W, y_seam1, 3.24, -W, -W + 0.22, "PaintedSteel_Olive", group="CrateBody")
    b.add_box(-W, W, y_seam1, 3.24,  W - 0.22, W,  "PaintedSteel_Olive", group="CrateBody")

    for sx_a, sx_b in ((-W, -W + 0.22), (W - 0.22, W)):
        b.add_box(sx_a, sx_b, y_seam1, 2.22, -W + 0.22, W - 0.22, "PaintedSteel_Olive", group="CrateBody")
        b.add_box(sx_a, sx_b, 2.66, 3.24, -W + 0.22, W - 0.22, "PaintedSteel_Olive", group="CrateBody")
        b.add_box(sx_a, sx_b, 2.22, 2.66, -W + 0.22, -0.62, "PaintedSteel_Olive", group="CrateBody")
        b.add_box(sx_a, sx_b, 2.22, 2.66,  0.62, W - 0.22, "PaintedSteel_Olive", group="CrateBody")

    for sx in (-W + 0.11, W - 0.11):
        b.add_box(sx - 0.05, sx + 0.05, 2.48, 2.58, -0.62, 0.62, "BareMetal", group="CrateHandles")

    t_post = 0.24
    for cx in (-1, 1):
        for cz in (-1, 1):
            x0 = cx * F - (0.0 if cx < 0 else t_post)
            x1 = cx * F + (t_post if cx < 0 else 0.0)
            z0 = cz * F - (0.0 if cz < 0 else t_post)
            z1 = cz * F + (t_post if cz < 0 else 0.0)
            b.add_box(x0, x1, y_bot, H_frame, z0, z1, "DarkSteel", group="CrateFrame")

    b.add_box(-F, F, y_bot, 0.46, -F, -F + 0.12, "DarkSteel", group="CrateFrame")
    b.add_box(-F, F, y_bot, 0.46,  F - 0.12, F, "DarkSteel", group="CrateFrame")
    b.add_box(-F, -F + 0.12, y_bot, 0.46, -F + 0.12, F - 0.12, "DarkSteel", group="CrateFrame")
    b.add_box( F - 0.12, F,  y_bot, 0.46, -F + 0.12, F - 0.12, "DarkSteel", group="CrateFrame")

    b.add_box(-F, F, 3.16, H_frame, -F, -F + 0.16, "DarkSteel", group="CrateFrame")
    b.add_box(-F, F, 3.16, H_frame,  F - 0.16, F, "DarkSteel", group="CrateFrame")
    b.add_box(-F, -F + 0.16, 3.16, H_frame, -F + 0.16, F - 0.16, "DarkSteel", group="CrateFrame")
    b.add_box( F - 0.16, F,  3.16, H_frame, -F + 0.16, F - 0.16, "DarkSteel", group="CrateFrame")

    b.add_box(-0.88, 0.88, 0.72, 1.48, -W - 0.04, -W, "DarkSteel", group="IDPlate")
    b.add_box(-0.80, 0.80, 0.78, 1.42, -W - 0.08, -W - 0.04, "CreamPlate", group="IDPlate")

    crate_obj = b.build_object(col)

    cb = PropMeshBuilder("MT_Gemini_MillersSupplyCrate_Col")
    cb.add_box(-F, F, 0.0, H_frame, -F, F, "DarkSteel", group="Collision")
    col_obj = cb.build_object(col)
    return crate_obj, col_obj


def export_obj(obj, filepath, use_groups=True):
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
        export_vertex_groups=use_groups,
    )


def render_previews(outdir, assets):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 32
    scene.render.resolution_x = 960
    scene.render.resolution_y = 720

    world = bpy.data.worlds.new("MT_World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.86, 0.81, 0.74, 1.0)
        bg.inputs[1].default_value = 1.0

    sun_data = bpy.data.lights.new("MT_Sun", "SUN")
    sun_data.energy = 3.2
    sun_obj = bpy.data.objects.new("MT_Sun", sun_data)
    sun_obj.rotation_euler = (math.radians(48), math.radians(15), math.radians(-38))
    scene.collection.objects.link(sun_obj)

    cam_data = bpy.data.cameras.new("MT_Cam")
    cam_data.lens = 42
    cam_obj = bpy.data.objects.new("MT_Cam", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    views_by_asset = {
        "MT_Gemini_CuttingTorch": [
            ("3q",       to_blender( 2.8,  1.4, -3.2), to_blender(0.0, -0.05, -0.45)),
            ("side",     to_blender( 4.2,  0.0, -0.45), to_blender(0.0, -0.05, -0.45)),
            ("low_grip", to_blender( 1.9, -1.4, -1.6), to_blender(0.0, -0.15,  0.10)),
        ],
        "MT_Gemini_ScrapSortingBin": [
            ("3q",       to_blender( 8.2,  6.4, -7.8), to_blender(0.0,  1.50,  0.0)),
            ("side",     to_blender(11.0,  2.2,  0.0), to_blender(0.0,  1.50,  0.0)),
        ],
        "MT_Gemini_MillersSupplyCrate": [
            ("3q",       to_blender( 6.4,  4.8, -6.4), to_blender(0.0,  1.65,  0.0)),
            ("side",     to_blender( 8.2,  1.9,  0.0), to_blender(0.0,  1.65,  0.0)),
        ],
    }

    for name, obj in assets.items():
        for other in assets.values():
            other.hide_render = (other != obj)
        for tag, cam_pos, target in views_by_asset[name]:
            cam_obj.location = cam_pos
            cam_obj.rotation_euler = (target - cam_pos).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(outdir, f"{name}_{tag}.png")
            bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    outdir = argv[0] if argv else "MT_Gemini_Props"
    os.makedirs(outdir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_Props")
    bpy.context.scene.collection.children.link(col)

    torch_obj, torch_col = build_cutting_torch(col)
    bin_obj, bin_col = build_scrap_sorting_bin(col)
    crate_obj, crate_col = build_millers_supply_crate(col)

    for c_obj in (torch_col, bin_col, crate_col):
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"), use_groups=False)

    assets = {
        "MT_Gemini_CuttingTorch": torch_obj,
        "MT_Gemini_ScrapSortingBin": bin_obj,
        "MT_Gemini_MillersSupplyCrate": crate_obj,
    }

    print("\n=== MT_Gemini_Prop_Build_Report ===")
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)
    for name, obj in assets.items():
        export_obj(obj, os.path.join(outdir, f"{name}.obj"), use_groups=True)
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        dims = obj.dimensions
        print(f"{name}: {tris} tris | dims(X,Y,Z)=({dims.x:.2f}, {dims.z:.2f}, {dims.y:.2f}) studs")

    render_previews(outdir, assets)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Props.blend"))


def export_material_parts(obj, outdir):
    """Exports per-material sub-meshes (<Name>_<Material>.obj) matching prop_kit.py's Roblox MeshPart pipeline."""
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
        export_obj(part_obj, os.path.join(outdir, f"{obj.name}_{mat_name}.obj"), use_groups=False)
        bpy.data.objects.remove(part_obj, do_unlink=True)
        bpy.data.meshes.remove(part_mesh, do_unlink=True)
    eval_obj.to_mesh_clear()


if __name__ == "__main__":
    main()
