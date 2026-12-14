#!/usr/bin/env python3
"""Render transparent 256x256 flat-shaded low-poly isometric 3/4 UI icons for all Motor Tycoon shop vehicles."""

import glob
import math
import os
import bpy
import bmesh
from mathutils import Vector

REPO = r"C:\Users\Parker\motor-tycoon"
CARS_DIR = os.path.join(REPO, "assets", "meshes", "cars")
OUT_DIR = os.path.join(REPO, "MT_Gemini_UI_Icons")


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def make_mat(name, rgb, rough=0.52, metal=0.18):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (
            srgb_to_linear(rgb[0] / 255.0),
            srgb_to_linear(rgb[1] / 255.0),
            srgb_to_linear(rgb[2] / 255.0),
            1.0,
        )
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return mat


PART_COLORS = {
    "Glass":    ((40, 62, 84),   0.18, 0.12),
    "Trim":     ((28, 30, 36),   0.65, 0.25),
    "Interior": ((36, 34, 32),   0.78, 0.00),
    "LampF":    ((255, 236, 150), 0.15, 0.00),
    "LampR":    ((230, 42, 42),  0.20, 0.00),
    "Boom":     ((242, 184, 24), 0.45, 0.20),
    "Stripe":   ((240, 240, 240), 0.45, 0.05),
    "Roof":     ((230, 225, 205), 0.50, 0.05),
    "Beacon":   ((255, 158, 18), 0.15, 0.00),
}

VEHICLES = [
    ("HeavyPickup", "Pickup",   (178, 56, 42)),
    ("Offroad4x4",  "Trail",    (52, 128, 86)),
    ("MudCrawler",  "Trail",    (216, 126, 36)),
    ("TowTruck",    "TowTruck", (218, 166, 38)),
    ("Flatbed",     "Flatbed",  (64, 108, 164)),
]


def setup_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 256
    scene.render.resolution_y = 256
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"

    scene.world = bpy.data.worlds.new("VehIconWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.78, 0.80, 0.85, 1.0)
        bg.inputs[1].default_value = 0.78

    for name, energy, rot, color in (
        ("Key", 3.2, (math.radians(48), math.radians(15), math.radians(38)), (1.0, 0.97, 0.92)),
        ("Rim", 1.4, (math.radians(65), math.radians(0), math.radians(215)), (0.78, 0.88, 1.0)),
    ):
        ld = bpy.data.lights.new(name, type="SUN")
        ld.energy = energy
        ld.color = color
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = rot
        scene.collection.objects.link(lo)

    cd = bpy.data.cameras.new("Cam")
    co = bpy.data.objects.new("Cam", cd)
    scene.collection.objects.link(co)
    scene.camera = co
    return scene, co


def render_objs(scene, cam_obj, objs, out_path):
    corners = []
    for o in objs:
        for c in o.bound_box:
            corners.append(o.matrix_world @ Vector(c))
    mn = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    mx = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    center = (mn + mx) * 0.5
    size = mx - mn
    radius = max(size.x, size.y, size.z)

    view_dir = Vector((0.76, -0.78, 0.48)).normalized()
    dist = radius * 3.0 + 2.0
    cam_obj.location = center + view_dir * dist
    cam_obj.rotation_euler = (center - cam_obj.location).normalized().to_track_quat("-Z", "Y").to_euler()
    cam_obj.data.type = "ORTHO"

    rot_inv = cam_obj.matrix_world.to_3x3().inverted()
    proj = [rot_inv @ (c - center) for c in corners]
    span_x = max(p.x for p in proj) - min(p.x for p in proj)
    span_y = max(p.y for p in proj) - min(p.y for p in proj)
    cam_obj.data.ortho_scale = max(span_x, span_y) * 1.18
    cam_obj.data.clip_start = 0.05
    cam_obj.data.clip_end = dist * 4.0

    scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)


def build_utility_trailer(scene):
    # Clean low-poly utility trailer matching Motor Tycoon scale
    bm = bmesh.new()
    mats = [
        make_mat("Frame", (42, 46, 56), 0.55, 0.55),
        make_mat("Deck",  (138, 102, 66), 0.78, 0.00),
        make_mat("Wheel", (24, 24, 28), 0.82, 0.00),
        make_mat("Rim",   (168, 174, 184), 0.35, 0.80),
        make_mat("Rail",  (228, 168, 36), 0.48, 0.20),
    ]

    def add_box(x0, x1, y0, y1, z0, z1, mi):
        vs = [bm.verts.new(Vector((x, -z, y))) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
        for q in ((0,1,3,2), (4,6,7,5), (0,4,5,1), (2,3,7,6), (0,2,6,4), (1,5,7,3)):
            f = bm.faces.new([vs[i] for i in q])
            f.material_index = mi

    # Main bed deck & frame
    add_box(-3.2, 3.2, 1.4, 1.85, -4.8, 4.8, 0)
    add_box(-3.0, 3.0, 1.85, 2.05, -4.6, 4.6, 1)
    # Side rails & front rail
    add_box(-3.2, -2.95, 2.0, 3.2, -4.8, 4.8, 4)
    add_box( 2.95,  3.2, 2.0, 3.2, -4.8, 4.8, 4)
    add_box(-3.2,   3.2, 2.0, 3.2, -4.8, -4.55, 4)
    # A-frame tongue hitch (-Z front)
    add_box(-0.35, 0.35, 1.35, 1.75, -7.8, -4.8, 0)
    add_box(-1.6, -1.25, 1.4, 1.75, -6.2, -4.8, 0)
    add_box( 1.25,  1.6, 1.4, 1.75, -6.2, -4.8, 0)
    # Wheels & fenders
    for sx in (-3.45, 3.45):
        add_box(sx - 0.38, sx + 0.38, 0.2, 2.1, -1.0, 1.0, 2)
        add_box(sx - 0.42, sx + 0.42, 0.7, 1.6, -0.45, 0.45, 3)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("UtilityTrailerMesh")
    bm.to_mesh(mesh)
    mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))
    mesh.update()
    bm.free()
    obj = bpy.data.objects.new("UtilityTrailer", mesh)
    for m in mats:
        obj.data.materials.append(m)
    scene.collection.objects.link(obj)
    return [obj]


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for icon_id, prefix, body_rgb in VEHICLES:
        scene, cam = setup_scene()
        objs = []
        body_mat = make_mat(f"{icon_id}_Body", body_rgb, 0.42, 0.22)
        for path in sorted(glob.glob(os.path.join(CARS_DIR, f"{prefix}_*.obj"))):
            part = os.path.basename(path)[len(prefix) + 1 : -4]
            bpy.ops.wm.obj_import(filepath=path, forward_axis="NEGATIVE_Z", up_axis="Y")
            for o in bpy.context.selected_objects:
                if o.type == "MESH":
                    o.data.materials.clear()
                    if part == "Body":
                        o.data.materials.append(body_mat)
                    else:
                        rgb, rough, metal = PART_COLORS.get(part, ((120, 126, 136), 0.5, 0.3))
                        o.data.materials.append(make_mat(f"{icon_id}_{part}", rgb, rough, metal))
                    o.data.polygons.foreach_set("use_smooth", [False] * len(o.data.polygons))
                    o.data.update()
                    objs.append(o)
        if objs:
            out_path = os.path.join(OUT_DIR, f"Icon_{icon_id}.png")
            render_objs(scene, cam, objs, out_path)
            print("Rendered", out_path)

    scene, cam = setup_scene()
    t_objs = build_utility_trailer(scene)
    out_path = os.path.join(OUT_DIR, "Icon_UtilityTrailer.png")
    render_objs(scene, cam, t_objs, out_path)
    print("Rendered", out_path)


if __name__ == "__main__":
    main()
