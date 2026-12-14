#!/usr/bin/env python3
"""Motor Tycoon — Batch 6 (Polished Shop Tools): Hand-Held & Recovery Equipment.

Builds 5 release-ready shop tools matching Shops.luau (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_PlasmaCutter   (Grip origin 0,0,0 | ArcAnchor at nozzle tip)
  2. MT_Gemini_HydraulicShear (Grip origin 0,0,0 | CutAnchor at jaw pivot)
  3. MT_Gemini_HandCart       (Ground center 0,0,0 | 2-wheel steel dolly)
  4. MT_Gemini_MetalDetector  (Grip origin 0,0,0 | CoilAnchor at search disk)
  5. MT_Gemini_HeavyWinch     (Base center 0,0,0 | HookAnchor at front tow hook)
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
    "PlasmaBlue":     (0.16, 0.42, 0.72, 0.42, 0.25),
    "PlasmaGlow":     (0.20, 0.88, 0.98, 0.15, 0.00),
    "SafetyOrange":   (0.88, 0.40, 0.10, 0.44, 0.12),
    "CartRed":        (0.68, 0.18, 0.16, 0.48, 0.20),
    "HazardYellow":   (0.92, 0.74, 0.14, 0.46, 0.12),
    "DetectorGreen":  (0.24, 0.78, 0.36, 0.25, 0.00),
    "DarkSteel":      (0.16, 0.17, 0.21, 0.56, 0.52),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.86, 0.00),
    "BareMetal":      (0.66, 0.69, 0.73, 0.30, 0.86),
    "BrassAccent":    (0.82, 0.66, 0.22, 0.34, 0.82),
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


class ToolBuilder:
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


def build_plasma_cutter(col):
    b = ToolBuilder("MT_Gemini_PlasmaCutter")
    b.box(-0.18, 0.18, -0.65, 0.28, -0.18, 0.34, "DarkRubber")
    b.box(-0.22, 0.22, -0.75, -0.65, -0.20, 0.38, "DarkSteel")
    b.cyl((0.0, -0.88, 0.12), (0, 1, 0), 0.09, 0.11, 0.28, 8, "DarkRubber")
    b.box(-0.08, 0.08, -0.35, -0.28, -0.58, -0.18, "DarkSteel")
    b.box(-0.08, 0.08, -0.35,  0.22, -0.64, -0.56, "DarkSteel")
    b.box(-0.05, 0.05, -0.18,  0.14, -0.36, -0.24, "HazardYellow")
    b.box(-0.28, 0.28, 0.16, 0.72, -1.15, 0.56, "PlasmaBlue")
    b.box(-0.32, 0.32, 0.34, 0.58, -0.95, 0.35, "DarkSteel")
    b.box(-0.16, 0.16, 0.72, 0.88, -0.80, 0.28, "DarkSteel")
    b.box(-0.18, 0.18, 0.76, 0.84, -0.70, 0.18, "PlasmaGlow")
    b.cyl((0.0, 0.44, -1.48), (0, 0, -1), 0.16, 0.13, 0.68, 10, "BareMetal")
    b.cyl((0.0, 0.44, -1.92), (0, 0, -1), 0.12, 0.07, 0.26, 10, "BrassAccent")
    b.cyl((0.0, 0.44, -2.10), (0, 0, -1), 0.06, 0.04, 0.12, 8, "PlasmaGlow")
    # Polish Pass C: cooling louvers, side pressure dial, brass hose collar & nozzle shroud
    for lz in (-0.82, -0.58, -0.34, -0.10):
        b.box(-0.34, 0.34, 0.38, 0.54, lz - 0.04, lz + 0.04, "DarkSteel")
    b.cyl((0.32, 0.46, 0.36), (1, 0, 0), 0.11, 0.11, 0.08, 10, "BrassAccent")
    b.cyl((0.0, -0.78, 0.12), (0, 1, 0), 0.12, 0.12, 0.08, 8, "BrassAccent")
    b.cyl((0.0, 0.44, -1.24), (0, 0, -1), 0.20, 0.18, 0.14, 10, "DarkSteel")
    obj = b.build(col)
    cb = ToolBuilder("MT_Gemini_PlasmaCutter_Col")
    cb.box(-0.32, 0.32, -1.02, 0.88, -2.16, 0.56, "DarkSteel")
    return obj, cb.build(col)


def build_hydraulic_shear(col):
    b = ToolBuilder("MT_Gemini_HydraulicShear")
    b.box(-0.16, 0.16, -0.45, 0.45, -0.16, 0.16, "DarkRubber")
    b.box(-0.18, 0.18, -0.55, -0.40, -0.55, 0.22, "DarkSteel")
    b.box(-0.18, 0.18,  0.40,  0.55, -0.55, 0.22, "DarkSteel")
    b.cyl((0.0, 0.05, -1.15), (0, 0, -1), 0.36, 0.34, 1.25, 10, "SafetyOrange")
    b.box(-0.42, 0.42, 0.42, 0.54, -1.55, -0.75, "DarkSteel")
    b.box(-0.42, -0.30, 0.05, 0.54, -1.25, -1.05, "DarkSteel")
    b.box( 0.30,  0.42, 0.05, 0.54, -1.25, -1.05, "DarkSteel")
    b.box(-0.34, 0.34, -0.26, 0.36, -2.05, -1.72, "DarkSteel")
    b.cyl((0.0, 0.05, -1.90), (0, 1, 0), 0.10, 0.10, 0.72, 8, "BrassAccent")
    b.box(-0.44, -0.12, -0.18, 0.28, -2.85, -1.98, "BareMetal")
    b.box( 0.12,  0.44, -0.18, 0.28, -2.85, -1.98, "BareMetal")
    b.box(-0.32, -0.06, -0.14, 0.24, -3.15, -2.80, "BareMetal")
    b.box( 0.06,  0.32, -0.14, 0.24, -3.15, -2.80, "BareMetal")
    # Polish Pass C: dual hydraulic hoses, bolted nose flange, caution band & trigger paddle
    for hx in (-0.38, 0.38):
        b.cyl((hx, -0.05, -1.15), (0, 0, -1), 0.05, 0.05, 1.18, 8, "DarkRubber")
    b.cyl((0.0, 0.05, -1.72), (0, 0, -1), 0.40, 0.40, 0.12, 10, "DarkSteel")
    b.cyl((0.0, 0.05, -0.68), (0, 0, -1), 0.38, 0.38, 0.10, 10, "HazardYellow")
    b.box(-0.06, 0.06, -0.20, 0.18, -0.32, -0.20, "HazardYellow")
    obj = b.build(col)
    cb = ToolBuilder("MT_Gemini_HydraulicShear_Col")
    cb.box(-0.44, 0.44, -0.55, 0.55, -3.15, 0.22, "DarkSteel")
    return obj, cb.build(col)


def build_hand_cart(col):
    b = ToolBuilder("MT_Gemini_HandCart")
    b.cyl((-1.05, 0.55, 0.55), (1, 0, 0), 0.55, 0.55, 0.26, 12, "DarkRubber")
    b.cyl(( 1.05, 0.55, 0.55), (1, 0, 0), 0.55, 0.55, 0.26, 12, "DarkRubber")
    b.cyl((-1.05, 0.55, 0.55), (1, 0, 0), 0.22, 0.22, 0.30, 8, "BareMetal")
    b.cyl(( 1.05, 0.55, 0.55), (1, 0, 0), 0.22, 0.22, 0.30, 8, "BareMetal")
    b.cyl(( 0.00, 0.55, 0.55), (1, 0, 0), 0.08, 0.08, 2.35, 8, "BareMetal")
    for sx in (-0.82, 0.82):
        b.box(sx - 0.09, sx + 0.09, 0.35, 4.15, 0.15, 0.35, "CartRed")
        b.box(sx - 0.09, sx + 0.09, 4.05, 4.25, 0.15, 0.95, "CartRed")
        b.box(sx - 0.12, sx + 0.12, 4.02, 4.28, 0.65, 1.15, "DarkRubber")
    for cy in (1.1, 2.0, 2.9, 3.7):
        b.box(-0.82, 0.82, cy - 0.08, cy + 0.08, 0.16, 0.34, "CartRed")
    b.box(-1.05, 1.05, 0.05, 0.22, -1.25, 0.38, "DarkSteel")
    b.box(-0.92, -0.78, 0.22, 0.72, 0.15, 0.58, "CartRed")
    b.box( 0.78,  0.92, 0.22, 0.72, 0.15, 0.58, "CartRed")
    # Polish Pass C: center spine strap, wheel fender guards & rubber frame bumpers
    b.box(-0.08, 0.08, 0.22, 3.78, 0.16, 0.30, "CartRed")
    for sx in (-0.88, 0.88):
        b.box(sx - 0.06, sx + 0.06, 0.22, 1.25, 0.08, 0.88, "DarkSteel")
        b.box(sx - 0.11, sx + 0.11, 1.50, 3.30, 0.10, 0.17, "DarkRubber")
    obj = b.build(col)
    cb = ToolBuilder("MT_Gemini_HandCart_Col")
    cb.box(-1.18, 1.18, 0.0, 4.28, -1.25, 1.15, "DarkSteel")
    return obj, cb.build(col)


def build_metal_detector(col):
    b = ToolBuilder("MT_Gemini_MetalDetector")
    b.box(-0.12, 0.12, -0.35, 0.35, -0.14, 0.14, "DarkRubber")
    b.cyl((0.0, 0.42, 0.45), (0, 0.25, 1), 0.06, 0.06, 1.10, 8, "BareMetal")
    b.box(-0.24, 0.24, 0.45, 0.82, 0.82, 1.15, "DarkSteel")
    b.box(-0.22, 0.22, 0.35, 0.82, -0.68, -0.16, "DarkSteel")
    b.box(-0.18, 0.18, 0.68, 0.85, -0.62, -0.22, "DetectorGreen")
    b.cyl((0.0, -0.82, -1.35), (0, -0.62, -0.78), 0.055, 0.045, 3.25, 8, "BareMetal")
    b.cyl((0.0, -2.15, -2.65), (0, 1, 0), 0.68, 0.68, 0.14, 12, "DarkSteel")
    b.cyl((0.0, -2.12, -2.65), (0, 1, 0), 0.52, 0.52, 0.16, 12, "HazardYellow")
    b.cyl((0.0, -2.10, -2.65), (0, 1, 0), 0.28, 0.28, 0.18, 10, "DarkSteel")
    # Polish Pass C: battery pack under cuff, shaft locking collar & cable wrap rings
    b.box(-0.18, 0.18, 0.18, 0.46, 0.68, 1.12, "DarkSteel")
    b.cyl((0.0, -0.60, -1.08), (0, -0.62, -0.78), 0.085, 0.085, 0.16, 8, "BrassAccent")
    for t in (-0.35, -0.95, -1.55):
        b.cyl((0.0, t * 0.95, t * 1.15 - 0.45), (0, -0.62, -0.78), 0.075, 0.075, 0.08, 8, "DarkRubber")
    obj = b.build(col)
    cb = ToolBuilder("MT_Gemini_MetalDetector_Col")
    cb.box(-0.68, 0.68, -2.22, 0.85, -3.33, 1.15, "DarkSteel")
    return obj, cb.build(col)


def build_heavy_winch(col):
    b = ToolBuilder("MT_Gemini_HeavyWinch")
    b.box(-1.35, 1.35, 0.0, 0.22, -0.85, 0.85, "DarkSteel")
    b.box(-0.78, -0.60, 0.22, 1.18, -0.65, 0.65, "DarkSteel")
    b.box( 0.60,  0.78, 0.22, 1.18, -0.65, 0.65, "DarkSteel")
    b.cyl((0.0, 0.72, 0.0), (1, 0, 0), 0.42, 0.42, 1.22, 12, "BareMetal")
    b.cyl((0.0, 0.72, 0.0), (1, 0, 0), 0.46, 0.46, 0.12, 12, "DarkSteel")
    b.cyl((-1.08, 0.72, 0.0), (1, 0, 0), 0.36, 0.36, 0.64, 10, "DarkRubber")
    b.cyl(( 1.06, 0.72, 0.0), (1, 0, 0), 0.34, 0.30, 0.58, 10, "DarkSteel")
    b.box(-0.55, 0.55, 1.12, 1.48, -0.45, 0.45, "DarkSteel")
    b.box(-0.50, 0.50, 1.38, 1.52, -0.40, 0.40, "HazardYellow")
    b.box(-0.62, 0.62, 0.42, 0.98, -0.96, -0.78, "HazardYellow")
    b.box(-0.48, 0.48, 0.54, 0.86, -1.04, -0.84, "BareMetal")
    b.box(-0.16, 0.16, 0.52, 0.88, -1.48, -0.98, "CartRed")
    b.box(-0.12, 0.12, 0.36, 0.60, -1.58, -1.24, "CartRed")
    # Polish Pass C: motor cooling ribs, upper tie rods, clutch engagement lever & mount bolts
    for mx in (-1.24, -1.08, -0.92):
        b.cyl((mx, 0.72, 0.0), (1, 0, 0), 0.40, 0.40, 0.05, 10, "DarkSteel")
    for tz in (-0.52, 0.52):
        b.cyl((0.0, 1.06, tz), (1, 0, 0), 0.05, 0.05, 1.44, 8, "BareMetal")
    b.box(1.12, 1.38, 1.02, 1.24, -0.10, 0.10, "CartRed")  # freespool clutch lever
    for bx in (-1.22, 1.22):
        for bz in (-0.72, 0.72):
            b.box(bx - 0.07, bx + 0.07, 0.22, 0.32, bz - 0.07, bz + 0.07, "BareMetal")
    obj = b.build(col)
    cb = ToolBuilder("MT_Gemini_HeavyWinch_Col")
    cb.box(-1.40, 1.40, 0.0, 1.52, -1.58, 0.85, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_Equipment"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_Tools_Batch6")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_plasma_cutter(col),
        build_hydraulic_shear(col),
        build_hand_cart(col),
        build_metal_detector(col),
        build_heavy_winch(col),
    ]

    print("\n=== MT_Gemini_Tools_Batch6_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Tools_Batch6.blend"))


if __name__ == "__main__":
    main()
