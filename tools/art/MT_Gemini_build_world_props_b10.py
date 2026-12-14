#!/usr/bin/env python3
"""Motor Tycoon — Batch 10 (World Street & Yard Set-Dressing Pack): 6 Modular Release-Ready Props.

1 unit = 1 stud, +Y up, -Z forward, pivot at ground center (0,0,0):
  1. MT_Gemini_StreetLamp       (2.2 x 16.2 x 4.4)  — Industrial street lamp w/ concrete base, arm & WarmLamp hood
  2. MT_Gemini_ScrapCarCube     (6.0 x  3.4 x 6.0)  — Layered crushed car cube for crusher output & scrapyard stacks
  3. MT_Gemini_OilDrumPallet    (5.2 x  3.8 x 5.2)  — Timber forklift pallet with 4 ribbed steel oil drums
  4. MT_Gemini_ToolCabinet      (4.6 x  5.4 x 2.6)  — Rolling red mechanic chest with drawers, casters & handle
  5. MT_Gemini_YardFenceSection (12.0 x 8.4 x 1.2)  — Modular industrial yard fence with footings & security arms
  6. MT_Gemini_HighwaySignpost  (12.4 x 12.6 x 1.6) — Twin-post regional highway welcome/wayfinder sign frame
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
    "BareMetal":      (0.64, 0.67, 0.71, 0.32, 0.85),
    "ConcreteBase":   (0.56, 0.57, 0.55, 0.82, 0.00),
    "WarmWood":       (0.54, 0.38, 0.22, 0.80, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.15, 0.00),
    "CabinetRed":     (0.74, 0.18, 0.16, 0.44, 0.22),
    "DrumBlue":       (0.20, 0.42, 0.64, 0.48, 0.28),
    "DrumOrange":     (0.86, 0.40, 0.12, 0.46, 0.22),
    "DrumGreen":      (0.22, 0.50, 0.34, 0.50, 0.24),
    "HazardYellow":   (0.92, 0.74, 0.14, 0.46, 0.12),
    "RustMetal":      (0.52, 0.27, 0.16, 0.76, 0.40),
    "SignBoard":      (0.16, 0.26, 0.20, 0.54, 0.18),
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


class PropBuilder:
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


def build_street_lamp(col):
    b = PropBuilder("MT_Gemini_StreetLamp")
    b.box(-0.9, 0.9, 0.0, 1.4, -0.9, 0.9, "ConcreteBase")
    b.box(-0.65, 0.65, 1.4, 1.8, -0.65, 0.65, "DarkSteel")
    b.cyl((0.0, 8.8, 0.0), (0, 1, 0), 0.34, 0.22, 14.0, 8, "DarkSteel")
    b.box(-0.38, 0.38, 2.4, 3.6, -0.46, 0.46, "BareMetal")  # junction access box
    # Overhanging steel lamp arm (-Z toward road) + diagonal brace + cobra head hood
    b.box(-0.16, 0.16, 15.4, 15.8, -3.6, 0.2, "DarkSteel")
    b.box(-0.10, 0.10, 14.4, 15.5, -1.5, -1.2, "DarkSteel")
    b.box(-0.68, 0.68, 15.3, 16.0, -4.3, -2.5, "DarkSteel")
    b.box(-0.54, 0.54, 15.1, 15.35, -4.1, -2.7, "WarmLamp")
    obj = b.build(col)
    cb = PropBuilder("MT_Gemini_StreetLamp_Col")
    cb.box(-0.9, 0.9, 0.0, 16.0, -0.9, 0.9, "DarkSteel")
    return obj, cb.build(col)


def build_scrap_car_cube(col):
    b = PropBuilder("MT_Gemini_ScrapCarCube")
    # Crushed multi-layer metal car bale (6.0 x 3.4 x 6.0)
    b.box(-2.95, 2.95, 0.0, 0.95, -2.95, 2.95, "DarkSteel")
    b.box(-3.05, 3.05, 0.95, 1.85, -2.85, 2.85, "RustMetal")
    b.box(-2.85, 2.85, 1.85, 2.75, -3.02, 3.02, "DrumBlue")
    b.box(-2.95, 2.95, 2.75, 3.35, -2.90, 2.90, "CabinetRed")
    # Folded bumper/chrome strips & crushed wheel hubs sticking out slightly
    b.box(-3.12, 3.12, 0.75, 1.10, -2.2, 2.2, "BareMetal")
    b.box(-2.2, 2.2, 2.55, 2.90, -3.12, 3.12, "BareMetal")
    b.cyl((-2.98, 1.4, -1.4), (1, 0, 0), 0.75, 0.75, 0.35, 10, "DarkRubber")
    b.cyl(( 2.98, 1.5,  1.2), (1, 0, 0), 0.72, 0.72, 0.35, 10, "DarkRubber")
    b.box(-2.4, 2.4, 3.35, 3.55, -1.8, 1.8, "RustMetal")
    obj = b.build(col)
    cb = PropBuilder("MT_Gemini_ScrapCarCube_Col")
    cb.box(-3.05, 3.05, 0.0, 3.50, -3.05, 3.05, "DarkSteel")
    return obj, cb.build(col)


def build_oil_drum_pallet(col):
    b = PropBuilder("MT_Gemini_OilDrumPallet")
    # Timber forklift pallet base (5.2 x 0.65 x 5.2)
    for sx in (-2.3, 0.0, 2.3):
        b.box(sx - 0.28, sx + 0.28, 0.0, 0.45, -2.55, 2.55, "WarmWood")
    for sz in (-2.2, -1.1, 0.0, 1.1, 2.2):
        b.box(-2.6, 2.6, 0.45, 0.65, sz - 0.38, sz + 0.38, "WarmWood")
    # 4 ribbed 55-gallon steel drums standing on pallet
    drums = [
        (-1.25, -1.25, "DrumOrange"),
        ( 1.25, -1.25, "DrumBlue"),
        (-1.25,  1.25, "DrumGreen"),
        ( 1.25,  1.25, "CabinetRed"),
    ]
    for dx, dz, mat in drums:
        b.cyl((dx, 2.15, dz), (0, 1, 0), 1.02, 1.02, 3.0, 12, mat)
        for ry in (0.72, 1.65, 2.65, 3.58):
            b.cyl((dx, ry, dz), (0, 1, 0), 1.08, 1.08, 0.12, 12, "DarkSteel")
        b.cyl((dx + 0.45, 3.70, dz - 0.25), (0, 1, 0), 0.14, 0.14, 0.16, 8, "BareMetal")
    obj = b.build(col)
    cb = PropBuilder("MT_Gemini_OilDrumPallet_Col")
    cb.box(-2.6, 2.6, 0.0, 3.75, -2.6, 2.6, "DarkSteel")
    return obj, cb.build(col)


def build_tool_cabinet(col):
    b = PropBuilder("MT_Gemini_ToolCabinet")
    # 4 heavy casters
    for cx in (-1.75, 1.75):
        for cz in (-0.85, 0.85):
            b.cyl((cx, 0.32, cz), (1, 0, 0), 0.32, 0.32, 0.24, 8, "DarkRubber")
            b.box(cx - 0.18, cx + 0.18, 0.32, 0.65, cz - 0.18, cz + 0.18, "BareMetal")
    # Main red steel cabinet body + top rubber work mat
    b.box(-2.1, 2.1, 0.65, 4.9, -1.2, 1.2, "CabinetRed")
    b.box(-2.15, 2.15, 4.9, 5.15, -1.25, 1.25, "DarkRubber")
    # 5 front drawers with silver full-width pulls (-Z front)
    for dy, dh in ((0.85, 0.85), (1.82, 0.72), (2.66, 0.65), (3.44, 0.58), (4.14, 0.58)):
        b.box(-1.88, 1.88, dy, dy + dh, -1.28, -1.20, "CabinetRed")
        b.box(-1.78, 1.78, dy + dh - 0.16, dy + dh - 0.04, -1.36, -1.26, "BareMetal")
    # Side tubular push handle (+X)
    b.box(2.1, 2.55, 4.2, 4.38, -0.95, -0.78, "BareMetal")
    b.box(2.1, 2.55, 4.2, 4.38,  0.78,  0.95, "BareMetal")
    b.box(2.42, 2.60, 4.18, 4.40, -0.95, 0.95, "DarkRubber")
    obj = b.build(col)
    cb = PropBuilder("MT_Gemini_ToolCabinet_Col")
    cb.box(-2.2, 2.6, 0.0, 5.2, -1.35, 1.25, "DarkSteel")
    return obj, cb.build(col)


def build_yard_fence_section(col):
    b = PropBuilder("MT_Gemini_YardFenceSection")
    # Modular 12-stud wide industrial scrapyard fence section
    for px in (-5.8, 0.0, 5.8):
        b.box(px - 0.45, px + 0.45, 0.0, 0.75, -0.45, 0.45, "ConcreteBase")
        b.box(px - 0.22, px + 0.22, 0.75, 7.6, -0.22, 0.22, "DarkSteel")
        # Angled security top arm
        b.box(px - 0.14, px + 0.14, 7.5, 8.4, -0.65, 0.15, "DarkSteel")
    # Horizontal top/mid/bottom rails
    for ry in (1.0, 4.2, 7.3):
        b.box(-5.8, 5.8, ry, ry + 0.24, -0.14, 0.14, "DarkSteel")
    # Corrugated privacy slats / mesh verticals
    for sx in (-4.8, -3.6, -2.4, -1.2, 1.2, 2.4, 3.6, 4.8):
        b.box(sx - 0.42, sx + 0.42, 1.0, 7.3, -0.08, 0.08, "BareMetal")
    # Top security wire strands
    for wy, wz in ((7.85, -0.30), (8.25, -0.58)):
        b.box(-5.8, 5.8, wy, wy + 0.08, wz - 0.04, wz + 0.04, "BareMetal")
    obj = b.build(col)
    cb = PropBuilder("MT_Gemini_YardFenceSection_Col")
    cb.box(-6.0, 6.0, 0.0, 8.4, -0.45, 0.45, "DarkSteel")
    return obj, cb.build(col)


def build_highway_signpost(col):
    b = PropBuilder("MT_Gemini_HighwaySignpost")
    # Twin-post regional highway welcome / wayfinder sign (12.4 x 12.6 x 1.6)
    for px in (-4.4, 4.4):
        b.box(px - 0.7, px + 0.7, 0.0, 1.1, -0.7, 0.7, "ConcreteBase")
        b.box(px - 0.3, px + 0.3, 1.1, 12.2, -0.3, 0.3, "DarkSteel")
    # Back structural crossbars
    for ry in (7.4, 10.6):
        b.box(-5.8, 5.8, ry, ry + 0.32, 0.15, 0.48, "BareMetal")
    # Highway green signboard with crisp border & top amber accent bar (-Z front)
    b.box(-6.2, 6.2, 6.4, 12.0, -0.35, 0.15, "SignBoard")
    b.box(-6.35, 6.35, 11.8, 12.25, -0.45, 0.20, "HazardYellow")
    b.box(-6.35, 6.35, 6.2, 6.45, -0.45, 0.20, "BareMetal")
    # Overhead twin gooseneck sign lights
    for lx in (-2.8, 2.8):
        b.box(lx - 0.12, lx + 0.12, 12.2, 12.6, -1.4, 0.1, "DarkSteel")
        b.box(lx - 0.55, lx + 0.55, 12.1, 12.4, -1.6, -1.0, "WarmLamp")
    obj = b.build(col)
    cb = PropBuilder("MT_Gemini_HighwaySignpost_Col")
    cb.box(-6.35, 6.35, 0.0, 12.6, -0.7, 0.7, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_WorldProps"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_WorldProps_Batch10")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_street_lamp(col),
        build_scrap_car_cube(col),
        build_oil_drum_pallet(col),
        build_tool_cabinet(col),
        build_yard_fence_section(col),
        build_highway_signpost(col),
    ]

    print("\n=== MT_Gemini_WorldProps_Batch10_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_WorldProps_Batch10.blend"))


if __name__ == "__main__":
    main()
