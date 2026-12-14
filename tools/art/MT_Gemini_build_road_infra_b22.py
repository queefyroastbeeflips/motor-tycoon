#!/usr/bin/env python3
"""Motor Tycoon — Batch 22 (Road & Highway Infrastructure Pack, Blender 5.3).

Builds 6 release-ready low-poly county road & highway network assets (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_HighwayGantrySign  (28W x 18.5H | 22W x 14.5H open highway overhead green direction gantry w/ floodlights)
  2. MT_Gemini_TrafficLightPole   (Cantilevered steel intersection signal mast w/ red/amber/green glowing lenses)
  3. MT_Gemini_UtilityPowerPole   (24-stud weathered timber power pole w/ crossarms, ceramic insulators & transformer)
  4. MT_Gemini_BusStopShelter     (Walk-in roadside glass & steel town bus shelter w/ timber bench & ceiling lamp)
  5. MT_Gemini_HighwayMileMarker  (Reflective steel milepost & solar amber chevron curve-warning sign pair)
  6. MT_Gemini_RoadsideRestBench  (Timber picnic table, steel trash bin & canvas shade umbrella for scenic pull-offs)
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
    "GalvSteel":      (0.64, 0.67, 0.71, 0.34, 0.84),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "HighwayGreen":   (0.12, 0.44, 0.28, 0.52, 0.12),
    "SignWhite":      (0.92, 0.92, 0.90, 0.50, 0.00),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "TimberWood":     (0.48, 0.33, 0.20, 0.84, 0.00),
    "PoleWood":       (0.36, 0.26, 0.17, 0.88, 0.00),
    "WindowGlass":    (0.48, 0.72, 0.84, 0.14, 0.12),
    "RedGlow":        (0.96, 0.20, 0.16, 0.14, 0.00),
    "AmberGlow":      (0.98, 0.76, 0.16, 0.14, 0.00),
    "GreenGlow":      (0.20, 0.90, 0.46, 0.14, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.14, 0.00),
    "UmbrellaBlue":   (0.22, 0.44, 0.68, 0.82, 0.00),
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


class RoadBuilder:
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


def build_highway_gantry_sign(col):
    b = RoadBuilder("MT_Gemini_HighwayGantrySign")
    # Twin galvanized steel truss towers (22W x 14.5H open highway clearance!)
    for sx in (-12.5, 12.5):
        b.box(sx - 1.3, sx + 1.3, 0.0, 1.5, -1.5, 1.5, "ConcreteBase")
        for pz in (-0.85, 0.85):
            b.cyl((sx, 9.2, pz), (0, 1, 0), 0.36, 0.32, 15.4, 8, "GalvSteel")
        for ry in (4.5, 9.0, 13.5):
            b.box(sx - 0.35, sx + 0.35, ry - 0.16, ry + 0.16, -0.95, 0.95, "GalvSteel")
    # Overhead galvanized horizontal bridge truss (y=14.6..16.2)
    b.box(-13.4, 13.4, 14.6, 15.1, -0.95, 0.95, "GalvSteel")
    b.box(-13.4, 13.4, 16.0, 16.4, -0.95, 0.95, "GalvSteel")
    # Twin highway-green direction sign panels with white borders (-Z front)
    for px in (-5.6, 5.6):
        b.box(px - 4.8, px + 4.8, 14.2, 18.6, -1.45, -1.05, "HighwayGreen")
        b.box(px - 4.9, px + 4.9, 14.1, 14.3, -1.50, -1.00, "SignWhite")
        b.box(px - 4.9, px + 4.9, 18.5, 18.7, -1.50, -1.00, "SignWhite")
        b.box(px - 0.6, px + 0.6, 13.8, 14.1, -2.5, -1.4, "DarkSteel")
        b.box(px - 0.5, px + 0.5, 14.0, 14.2, -2.4, -1.8, "WarmLamp")
    obj = b.build(col)

    cb = RoadBuilder("MT_Gemini_HighwayGantrySign_Col")
    for sx in (-12.5, 12.5):
        cb.box(sx - 1.3, sx + 1.3, 0.0, 16.5, -1.5, 1.5, "DarkSteel")
    cb.box(-13.4, 13.4, 14.2, 18.7, -1.5, 1.0, "DarkSteel")
    return obj, cb.build(col)


def build_traffic_light_pole(col):
    b = RoadBuilder("MT_Gemini_TrafficLightPole")
    b.cyl((0.0, 0.8, 0.0), (0, 1, 0), 0.95, 0.80, 1.6, 8, "ConcreteBase")
    b.cyl((0.0, 9.2, 0.0), (0, 1, 0), 0.38, 0.26, 15.6, 8, "DarkSteel")
    # Cantilever horizontal mast arm extending over road (-X: 0..-12.5)
    b.cyl((-6.2, 16.2, 0.0), (1, 0, 0), 0.22, 0.16, 12.6, 8, "DarkSteel")
    # 2 hanging vertical 3-lens signal heads (Red, Amber, Green)
    for sx in (-5.5, -10.8):
        b.box(sx - 0.65, sx + 0.65, 13.0, 16.0, -0.55, 0.55, "HazardYellow")
        for ly, mk in ((15.25, "RedGlow"), (14.45, "AmberGlow"), (13.65, "GreenGlow")):
            b.cyl((sx, ly, -0.58), (0, 0, 1), 0.30, 0.30, 0.16, 10, mk)
            b.box(sx - 0.38, sx + 0.38, ly + 0.24, ly + 0.36, -0.92, -0.52, "DarkSteel")  # sun visor
    # Pedestrian crosswalk button box on main pole
    b.box(-0.55, 0.55, 4.2, 5.4, -0.55, 0.55, "GalvSteel")
    obj = b.build(col)

    cb = RoadBuilder("MT_Gemini_TrafficLightPole_Col")
    cb.box(-0.95, 0.95, 0.0, 16.8, -0.95, 0.95, "DarkSteel")
    return obj, cb.build(col)


def build_utility_power_pole(col):
    b = RoadBuilder("MT_Gemini_UtilityPowerPole")
    # 24-stud weathered timber pole
    b.cyl((0.0, 12.0, 0.0), (0, 1, 0), 0.62, 0.42, 24.0, 8, "PoleWood")
    # Dual timber crossarms & ceramic insulator bells at top
    for cy in (20.4, 22.8):
        b.box(-4.2, 4.2, cy - 0.22, cy + 0.22, -0.25, 0.25, "TimberWood")
        for ix in (-3.6, -1.8, 1.8, 3.6):
            b.cyl((ix, cy + 0.42, 0.0), (0, 1, 0), 0.18, 0.12, 0.44, 8, "SignWhite")
    # Cylindrical galvanized pole-mounted step-down transformer
    b.cyl((1.35, 16.8, 0.0), (0, 1, 0), 0.92, 0.92, 3.2, 10, "GalvSteel")
    b.cyl((1.35, 18.65, 0.0), (0, 1, 0), 0.16, 0.12, 0.55, 8, "SignWhite")
    obj = b.build(col)

    cb = RoadBuilder("MT_Gemini_UtilityPowerPole_Col")
    cb.box(-0.65, 0.65, 0.0, 24.0, -0.65, 0.65, "DarkSteel")
    return obj, cb.build(col)


def build_bus_stop_shelter(col):
    b = RoadBuilder("MT_Gemini_BusStopShelter")
    # Concrete sidewalk pad (14W x 7D)
    b.box(-7.0, 7.0, 0.0, 0.45, -3.5, 3.5, "ConcreteBase")
    # Dark steel structural frame & back/side glass windbreaks (open front -Z!)
    for px in (-6.4, 0.0, 6.4):
        b.box(px - 0.24, px + 0.24, 0.45, 9.2, 2.6, 3.1, "DarkSteel")
    for px in (-6.4, 6.4):
        b.box(px - 0.24, px + 0.24, 0.45, 9.2, -2.6, -2.1, "DarkSteel")
    b.box(-6.2, 6.2, 1.2, 8.6, 2.75, 2.95, "WindowGlass")
    b.box(-6.45, -6.25, 1.2, 8.6, -2.2, 2.7, "WindowGlass")
    b.box( 6.25,  6.45, 1.2, 8.6, -2.2, 2.7, "WindowGlass")
    # Overhanging steel canopy roof + glowing ceiling strip + interior timber bench
    b.box(-7.2, 7.2, 9.0, 9.75, -3.4, 3.4, "DarkSteel")
    b.box(-7.3, 7.3, 9.2, 9.55, -3.5, -3.3, "HazardYellow")
    b.box(-4.2, 4.2, 8.78, 9.02, -0.6, 0.6, "WarmLamp")
    b.box(-4.6, 4.6, 1.95, 2.35, 0.6, 2.2, "TimberWood")
    for bx in (-3.8, 3.8):
        b.box(bx - 0.2, bx + 0.2, 0.45, 1.95, 0.8, 2.0, "DarkSteel")
    obj = b.build(col)

    cb = RoadBuilder("MT_Gemini_BusStopShelter_Col")
    cb.box(-7.0, 7.0, 0.0, 0.45, -3.5, 3.5, "DarkSteel")
    cb.box(-6.6, 6.6, 0.45, 9.2, 2.5, 3.1, "DarkSteel")
    cb.box(-6.6, -6.1, 0.45, 9.2, -2.6, 2.6, "DarkSteel")
    cb.box( 6.1,  6.6, 0.45, 9.2, -2.6, 2.6, "DarkSteel")
    cb.box(-7.2, 7.2, 9.0, 9.75, -3.4, 3.4, "DarkSteel")
    return obj, cb.build(col)


def build_highway_mile_marker(col):
    b = RoadBuilder("MT_Gemini_HighwayMileMarker")
    # Left: Reflective green highway milepost | Right: Solar amber curve chevron sign
    b.box(-2.4, -2.0, 0.0, 4.2, -0.15, 0.15, "GalvSteel")
    b.box(-2.65, -1.75, 2.4, 4.4, -0.24, -0.10, "HighwayGreen")
    b.box(-2.55, -1.85, 3.4, 4.2, -0.28, -0.20, "SignWhite")
    # Right: Tall chevron curve-warning sign with top solar amber beacon
    b.box(1.8, 2.2, 0.0, 6.8, -0.18, 0.18, "GalvSteel")
    b.box(0.6, 3.4, 4.2, 7.2, -0.30, -0.12, "HazardYellow")
    b.box(1.2, 2.8, 5.4, 6.0, -0.36, -0.26, "DarkSteel")                    # chevron accent
    b.cyl((2.0, 7.65, -0.15), (0, 1, 0), 0.34, 0.30, 0.65, 10, "AmberGlow")
    obj = b.build(col)

    cb = RoadBuilder("MT_Gemini_HighwayMileMarker_Col")
    cb.box(-2.65, 3.4, 0.0, 7.95, -0.36, 0.36, "DarkSteel")
    return obj, cb.build(col)


def build_roadside_rest_bench(col):
    b = RoadBuilder("MT_Gemini_RoadsideRestBench")
    # Timber picnic table (x=-4.2..2.2) + steel shade umbrella + roadside trash bin (x=4.2)
    b.box(-4.2, 2.2, 2.75, 3.10, -1.8, 1.8, "TimberWood")                   # tabletop
    for bz in (-3.1, 3.1):
        b.box(-4.2, 2.2, 1.55, 1.85, bz - 0.65, bz + 0.65, "TimberWood")    # benches
    for lx in (-3.2, 1.2):
        b.box(lx - 0.22, lx + 0.22, 0.0, 2.75, -2.6, 2.6, "DarkSteel")
    # Center steel shade umbrella
    b.cyl((-1.0, 4.8, 0.0), (0, 1, 0), 0.16, 0.16, 9.2, 8, "GalvSteel")
    b.cyl((-1.0, 9.2, 0.0), (0, 1, 0), 4.6, 0.35, 1.8, 8, "UmbrellaBlue")
    # Matching roadside steel trash bin on +X
    b.cyl((4.4, 1.8, 0.0), (0, 1, 0), 1.05, 1.15, 3.6, 10, "DarkSteel")
    b.cyl((4.4, 3.7, 0.0), (0, 1, 0), 1.22, 0.85, 0.45, 10, "HighwayGreen")
    obj = b.build(col)

    cb = RoadBuilder("MT_Gemini_RoadsideRestBench_Col")
    cb.box(-4.2, 2.2, 0.0, 3.10, -3.75, 3.75, "DarkSteel")
    cb.box( 3.2, 5.6, 0.0, 3.95, -1.25, 1.25, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_RoadInfra"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_RoadInfra_Batch22")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_highway_gantry_sign(col),
        build_traffic_light_pole(col),
        build_utility_power_pole(col),
        build_bus_stop_shelter(col),
        build_highway_mile_marker(col),
        build_roadside_rest_bench(col),
    ]

    print("\n=== MT_Gemini_RoadInfra_Batch22_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_RoadInfra_Batch22.blend"))


if __name__ == "__main__":
    main()
