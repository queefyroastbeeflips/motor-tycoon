#!/usr/bin/env python3
"""Motor Tycoon — Batch 12 (Pine Ridge & Quarry Nature / Roadside Pack, Blender 5.3).

Builds 6 release-ready low-poly nature & roadside modular assets (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_PineCluster           (3-tree staggered low-poly pine cluster; trunk-only collision proxy so trucks don't snag)
  2. MT_Gemini_QuarryBoulderCluster  (Faceted quarry rock outcrop w/ mossy caps & iron-ore veins)
  3. MT_Gemini_WoodenGuardrail       (16-stud modular rustic timber rail w/ steel bolts & amber reflectors)
  4. MT_Gemini_ConcreteJerseyBarrier (12-stud heavy sloped highway/bridge barrier w/ lift slots & hazard stripe)
  5. MT_Gemini_RusticSignpost        (Crossroads trail direction signpost w/ 3 arrow boards & stone base)
  6. MT_Gemini_RoadWorkBarricade     (A-frame detour barricade w/ orange hazard boards & twin amber flashers)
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
    "PineBark":       (0.32, 0.22, 0.14, 0.88, 0.00),
    "PineDark":       (0.14, 0.30, 0.17, 0.84, 0.00),
    "PineMid":        (0.20, 0.40, 0.22, 0.82, 0.00),
    "MossGreen":      (0.30, 0.46, 0.24, 0.84, 0.00),
    "QuarryRock":     (0.46, 0.47, 0.49, 0.86, 0.00),
    "RockDark":       (0.32, 0.34, 0.37, 0.88, 0.00),
    "OreRust":        (0.58, 0.31, 0.18, 0.72, 0.38),
    "TimberWood":     (0.52, 0.36, 0.22, 0.82, 0.00),
    "WeatheredWood":  (0.42, 0.35, 0.27, 0.84, 0.00),
    "ConcreteGray":   (0.64, 0.64, 0.61, 0.84, 0.00),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.56, 0.56),
    "BareMetal":      (0.66, 0.69, 0.73, 0.32, 0.84),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.10),
    "HazardYellow":   (0.92, 0.74, 0.16, 0.46, 0.10),
    "OffWhite":       (0.88, 0.88, 0.84, 0.65, 0.00),
    "AmberGlow":      (0.98, 0.78, 0.20, 0.15, 0.00),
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


class NatureBuilder:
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

    def cone(self, cx, y0, y1, cz, r_bot, r_top, sides, mat_key):
        self.cyl((cx, 0.5 * (y0 + y1), cz), (0, 1, 0), r_bot, r_top, y1 - y0, sides, mat_key)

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


def build_pine_cluster(col):
    b = NatureBuilder("MT_Gemini_PineCluster")
    cb = NatureBuilder("MT_Gemini_PineCluster_Col")
    trees = [
        ( 0.0,  0.0, 1.00, "PineDark", "PineMid"),
        (-4.6,  2.8, 0.78, "PineMid",  "PineDark"),
        ( 4.2, -2.4, 0.64, "PineDark", "MossGreen"),
    ]
    for tx, tz, sc, m1, m2 in trees:
        b.cone(tx, 0.0, 6.2 * sc, tz, 1.05 * sc, 0.62 * sc, 7, "PineBark")
        b.cone(tx, 4.6 * sc, 11.4 * sc, tz, 4.6 * sc, 1.5 * sc, 7, m1)
        b.cone(tx, 9.2 * sc, 15.6 * sc, tz, 3.6 * sc, 0.9 * sc, 7, m2)
        b.cone(tx, 13.4 * sc, 19.6 * sc, tz, 2.4 * sc, 0.15 * sc, 7, m1)
        # Trunk-only collision proxy so trucks don't snag on overhanging pine branches
        r = 1.05 * sc
        cb.box(tx - r, tx + r, 0.0, 7.5 * sc, tz - r, tz + r, "DarkSteel")
    return b.build(col), cb.build(col)


def build_quarry_boulder_cluster(col):
    b = NatureBuilder("MT_Gemini_QuarryBoulderCluster")
    b.cone( 0.0, 0.0, 5.8,  0.0, 4.6, 2.8, 7, "QuarryRock")
    b.cone( 0.0, 5.2, 6.3,  0.0, 2.9, 1.8, 7, "MossGreen")
    b.cone(-3.8, 0.0, 3.6,  2.2, 3.2, 1.9, 6, "RockDark")
    b.cone( 3.6, 0.0, 3.1, -1.8, 2.8, 1.5, 6, "QuarryRock")
    b.cone( 3.6, 2.7, 3.5, -1.8, 1.6, 0.9, 6, "MossGreen")
    b.box(-2.4, 1.8, 1.2, 3.2, -3.6, -2.4, "OreRust")
    b.box( 1.4, 3.8, 0.6, 2.2,  1.6,  3.0, "OreRust")
    obj = b.build(col)

    cb = NatureBuilder("MT_Gemini_QuarryBoulderCluster_Col")
    cb.box(-6.8, 6.2, 0.0, 5.8, -4.6, 5.2, "DarkSteel")
    return obj, cb.build(col)


def build_wooden_guardrail(col):
    b = NatureBuilder("MT_Gemini_WoodenGuardrail")
    for px in (-6.8, -2.25, 2.25, 6.8):
        b.box(px - 0.55, px + 0.55, 0.0, 0.45, -0.55, 0.55, "ConcreteGray")
        b.box(px - 0.36, px + 0.36, 0.45, 3.55, -0.36, 0.36, "TimberWood")
        b.box(px - 0.16, px + 0.16, 2.45, 2.85, -0.68, -0.52, "AmberGlow")
    b.box(-8.0, 8.0, 1.95, 2.95, -0.58, -0.26, "WeatheredWood")
    b.box(-8.0, 8.0, 0.95, 1.45, -0.52, -0.28, "WeatheredWood")
    for bx in (-6.8, -2.25, 2.25, 6.8):
        b.box(bx - 0.10, bx + 0.10, 2.25, 2.45, -0.64, 0.42, "BareMetal")
    obj = b.build(col)

    cb = NatureBuilder("MT_Gemini_WoodenGuardrail_Col")
    cb.box(-8.0, 8.0, 0.0, 3.55, -0.65, 0.55, "DarkSteel")
    return obj, cb.build(col)


def build_concrete_jersey_barrier(col):
    b = NatureBuilder("MT_Gemini_ConcreteJerseyBarrier")
    b.box(-6.0, 6.0, 0.0, 0.85, -1.45, 1.45, "ConcreteGray")
    b.box(-6.0, 6.0, 0.85, 2.10, -1.02, 1.02, "ConcreteGray")
    b.box(-6.0, 6.0, 2.10, 3.45, -0.56, 0.56, "ConcreteGray")
    b.box(-5.6, 5.6, 2.65, 3.20, -0.60, 0.60, "HazardYellow")
    for sx in (-3.2, 0.0, 3.2):
        b.box(sx - 0.65, sx + 0.65, 2.65, 3.20, -0.62, 0.62, "DarkSteel")
    for lx in (-3.4, 3.4):
        b.box(lx - 0.65, lx + 0.65, 0.0, 0.45, -1.48, 1.48, "DarkSteel")
    obj = b.build(col)

    cb = NatureBuilder("MT_Gemini_ConcreteJerseyBarrier_Col")
    cb.box(-6.0, 6.0, 0.0, 3.45, -1.45, 1.45, "DarkSteel")
    return obj, cb.build(col)


def build_rustic_signpost(col):
    b = NatureBuilder("MT_Gemini_RusticSignpost")
    b.cone(0.0, 0.0, 1.35, 0.0, 1.45, 0.95, 7, "QuarryRock")
    b.box(-0.32, 0.32, 1.0, 10.6, -0.32, 0.32, "TimberWood")
    b.box(-0.44, 0.44, 10.6, 10.95, -0.44, 0.44, "DarkSteel")
    b.box(-0.2, 4.4, 8.8, 9.9, -0.50, -0.26, "WeatheredWood")
    b.box( 4.4, 5.0, 9.0, 9.7, -0.50, -0.26, "HazardYellow")
    b.box(-4.4, 0.2, 7.2, 8.3,  0.26,  0.50, "WeatheredWood")
    b.box(-5.0,-4.4, 7.4, 8.1,  0.26,  0.50, "SafetyOrange")
    b.box(-0.50, -0.26, 5.6, 6.7, -4.4, 0.2, "WeatheredWood")
    b.box(-0.50, -0.26, 5.8, 6.5, -5.0,-4.4, "MossGreen")
    b.box(-1.8, -0.3, 9.9, 10.1, -0.10, 0.10, "DarkSteel")
    b.box(-1.85, -1.25, 8.9, 9.8, -0.30, 0.30, "AmberGlow")
    obj = b.build(col)

    cb = NatureBuilder("MT_Gemini_RusticSignpost_Col")
    cb.box(-1.45, 1.45, 0.0, 10.95, -1.45, 1.45, "DarkSteel")
    return obj, cb.build(col)


def build_roadwork_barricade(col):
    b = NatureBuilder("MT_Gemini_RoadWorkBarricade")
    for sx in (-3.2, 3.2):
        b.cyl((sx, 1.85, -0.65), (0, 0.94, 0.34), 0.14, 0.14, 3.9, 6, "DarkSteel")
        b.cyl((sx, 1.85,  0.65), (0, 0.94,-0.34), 0.14, 0.14, 3.9, 6, "DarkSteel")
        b.box(sx - 0.18, sx + 0.18, 0.0, 0.18, -1.45, 1.45, "DarkSteel")
    b.box(-4.2, 4.2, 2.35, 3.35, -0.45, -0.15, "SafetyOrange")
    for wx in (-2.6, 0.0, 2.6):
        b.box(wx - 0.65, wx + 0.65, 2.35, 3.35, -0.48, -0.12, "OffWhite")
    b.box(-4.2, 4.2, 1.15, 1.85, -0.82, -0.55, "SafetyOrange")
    for wx in (-2.6, 0.0, 2.6):
        b.box(wx - 0.65, wx + 0.65, 1.15, 1.85, -0.85, -0.52, "OffWhite")
    for fx in (-2.8, 2.8):
        b.box(fx - 0.32, fx + 0.32, 3.35, 3.65, -0.45, -0.05, "DarkSteel")
        b.cyl((fx, 3.95, -0.25), (0, 1, 0), 0.28, 0.24, 0.58, 10, "AmberGlow")
    obj = b.build(col)

    cb = NatureBuilder("MT_Gemini_RoadWorkBarricade_Col")
    cb.box(-4.2, 4.2, 0.0, 4.25, -1.45, 1.45, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_NatureRoadside"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_NatureRoadside_Batch12")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_pine_cluster(col),
        build_quarry_boulder_cluster(col),
        build_wooden_guardrail(col),
        build_concrete_jersey_barrier(col),
        build_rustic_signpost(col),
        build_roadwork_barricade(col),
    ]

    print("\n=== MT_Gemini_NatureRoadside_Batch12_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_NatureRoadside_Batch12.blend"))


if __name__ == "__main__":
    main()
