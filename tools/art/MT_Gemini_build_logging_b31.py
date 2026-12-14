#!/usr/bin/env python3
"""Motor Tycoon — Batch 31 (Logging, Timber & Sawmill Pack, Blender 5.3).

Builds 6 release-ready low-poly Pine Ridge & Ridge Sawmill models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_LogStackBunk       (Heavy red/steel log-bunk cradle stacked high w/ 10 fresh-cut pine logs)
  2. MT_Gemini_SawmillBandSaw     (Industrial green/steel horizontal log band-saw mill carriage w/ log deck & console)
  3. MT_Gemini_WoodChipperTrailer (2-wheel orange towable commercial brush & wood chipper w/ discharge chute & hitch)
  4. MT_Gemini_TimberSawhorseRack (Pair of sturdy timber sawhorses holding fresh-cut lumber boards & red chainsaw)
  5. MT_Gemini_FireLookoutCabin   (Iconic 26-stud Pine Ridge timber fire lookout tower w/ catwalk, ladder & glass cab)
  6. MT_Gemini_ChainsawFuelCache  (Weathered tree stump w/ red chainsaw, yellow fuel can & stacked split firewood)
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
    "FreshPine":      (0.76, 0.60, 0.38, 0.78, 0.00),
    "TimberWood":     (0.50, 0.34, 0.20, 0.82, 0.00),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.54, 0.58),
    "GalvSteel":      (0.64, 0.67, 0.71, 0.34, 0.84),
    "ChromeMetal":    (0.86, 0.88, 0.92, 0.16, 0.95),
    "SawmillGreen":   (0.18, 0.44, 0.26, 0.48, 0.28),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.14),
    "LoggerRed":      (0.76, 0.18, 0.16, 0.44, 0.20),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "WindowGlass":    (0.48, 0.72, 0.84, 0.14, 0.12),
    "ScreenGlow":     (0.22, 0.88, 0.58, 0.16, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.14, 0.00),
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


class LoggingBuilder:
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


def build_log_stack_bunk(col):
    b = LoggingBuilder("MT_Gemini_LogStackBunk")
    # Heavy welded red steel log-bunk cradles at z=-4.5 and z=4.5
    for bz in (-4.5, 4.5):
        b.box(-3.8, 3.8, 0.0, 0.55, bz - 0.35, bz + 0.35, "DarkSteel")
        for sx in (-3.6, 3.6):
            b.box(sx - 0.25, sx + 0.25, 0.55, 5.2, bz - 0.28, bz + 0.28, "LoggerRed")
    # Pyramid of 10 fresh-cut pine logs (along Z, 14 studs long) with bright cut end-grain
    rows = [
        (1.25, (-2.4, -0.8, 0.8, 2.4)),
        (2.65, (-1.6,  0.0, 1.6)),
        (4.05, (-0.8,  0.8)),
        (5.40, ( 0.0,)),
    ]
    for ly, xs in rows:
        for lx in xs:
            b.cyl((lx, ly, 0.0), (0, 0, 1), 0.72, 0.68, 13.8, 9, "PineBark")
            b.cyl((lx, ly, -6.95), (0, 0, 1), 0.65, 0.65, 0.14, 9, "FreshPine")
            b.cyl((lx, ly,  6.95), (0, 0, 1), 0.61, 0.61, 0.14, 9, "FreshPine")
    obj = b.build(col)

    cb = LoggingBuilder("MT_Gemini_LogStackBunk_Col")
    cb.box(-3.85, 3.85, 0.0, 6.1, -7.0, 7.0, "DarkSteel")
    return obj, cb.build(col)


def build_sawmill_band_saw(col):
    b = LoggingBuilder("MT_Gemini_SawmillBandSaw")
    # Heavy 16-stud steel sawmill bed track & log clamping dogs
    b.box(-2.8, 2.8, 0.0, 1.45, -8.0, 8.0, "DarkSteel")
    for sx in (-2.5, 2.5):
        b.box(sx - 0.2, sx + 0.2, 1.45, 1.85, -8.0, 8.0, "GalvSteel")
    # Timber log currently clamped on saw deck
    b.cyl((0.0, 2.45, 0.0), (0, 0, 1), 0.95, 0.90, 12.2, 10, "PineBark")
    b.cyl((0.0, 2.45, -6.15), (0, 0, 1), 0.86, 0.86, 0.12, 10, "FreshPine")
    # Industrial green traveling band-saw head gantry straddling the bed
    for sx in (-3.2, 3.2):
        b.box(sx - 0.45, sx + 0.45, 0.45, 6.45, -1.2, 1.2, "SawmillGreen")
    b.box(-3.6, 3.6, 5.2, 6.8, -1.4, 1.4, "SawmillGreen")
    b.box(-3.8, 3.8, 2.8, 3.05, -0.15, 0.15, "ChromeMetal")                 # horizontal band-saw blade
    # Side operator control console (+X)
    b.box(3.6, 4.8, 0.0, 4.2, -1.0, 1.0, "DarkSteel")
    b.box(3.8, 4.6, 4.2, 5.0, -0.8, 0.8, "ScreenGlow")
    obj = b.build(col)

    cb = LoggingBuilder("MT_Gemini_SawmillBandSaw_Col")
    cb.box(-3.8, 4.8, 0.0, 6.8, -8.0, 8.0, "DarkSteel")
    return obj, cb.build(col)


def build_wood_chipper_trailer(col):
    b = LoggingBuilder("MT_Gemini_WoodChipperTrailer")
    # Trailer axle frame, twin tires & hitch tongue (-Z)
    b.box(-2.2, 2.2, 0.90, 1.30, -3.2, 3.4, "DarkSteel")
    b.box(-0.24, 0.24, 0.90, 1.25, -5.8, -3.2, "DarkSteel")
    for wx in (-2.55, 2.55):
        b.cyl((wx, 1.05, 0.0), (1, 0, 0), 1.05, 1.05, 0.68, 12, "DarkRubber")
        b.cyl((wx, 1.05, 0.0), (1, 0, 0), 0.48, 0.48, 0.74, 8, "GalvSteel")
    # Orange engine & chipper drum housing + rear flared feed chute (+Z)
    b.box(-1.8, 1.8, 1.30, 3.85, -2.6, 2.2, "SafetyOrange")
    b.box(-2.1, 2.1, 1.65, 3.65,  2.2, 4.4, "HazardYellow")                 # rear brush infeed chute
    b.box(-1.8, 1.8, 1.85, 3.45,  4.3, 4.5, "DarkSteel")
    # Tall arched wood-chip discharge chute curving forward (-Z)
    b.box(-0.55, 0.55, 3.85, 6.85, -0.8, 0.4, "SafetyOrange")
    b.box(-0.55, 0.55, 6.45, 7.25, -2.4, 0.4, "SafetyOrange")
    obj = b.build(col)

    cb = LoggingBuilder("MT_Gemini_WoodChipperTrailer_Col")
    cb.box(-2.9, 2.9, 0.0, 7.25, -5.8, 4.5, "DarkSteel")
    return obj, cb.build(col)


def build_timber_sawhorse_rack(col):
    b = LoggingBuilder("MT_Gemini_TimberSawhorseRack")
    # Twin sturdy timber A-frame sawhorses at x=-2.8 and x=2.8
    for sx in (-2.8, 2.8):
        b.box(sx - 0.25, sx + 0.25, 2.65, 3.05, -1.8, 1.8, "TimberWood")
        for sz in (-1.4, 1.4):
            b.cyl((sx - 0.55, 1.35, sz), (0.35, 0.94, 0.0), 0.16, 0.16, 2.85, 6, "TimberWood")
            b.cyl((sx + 0.55, 1.35, sz), (-0.35, 0.94, 0.0), 0.16, 0.16, 2.85, 6, "TimberWood")
    # Fresh-cut stacked lumber planks resting across both sawhorses
    for idx, pz in enumerate((-1.0, 0.0, 1.0)):
        b.box(-4.6, 4.6, 3.05, 3.35, pz - 0.38, pz + 0.38, "FreshPine")
        if idx < 2:
            b.box(-4.2, 4.2, 3.35, 3.62, pz - 0.32, pz + 0.32, "FreshPine")
    # Red chainsaw resting on top of the lumber stack
    b.box(-0.8, 0.6, 3.62, 4.25, -0.35, 0.35, "LoggerRed")
    b.box( 0.6, 2.2, 3.78, 4.02, -0.08, 0.08, "ChromeMetal")
    obj = b.build(col)

    cb = LoggingBuilder("MT_Gemini_TimberSawhorseRack_Col")
    cb.box(-4.6, 4.6, 0.0, 4.25, -1.8, 1.8, "DarkSteel")
    return obj, cb.build(col)


def build_fire_lookout_cabin(col):
    """Iconic 26-stud Pine Ridge timber fire lookout tower with catwalk, ladder & glass lookout cab."""
    b = LoggingBuilder("MT_Gemini_FireLookoutCabin")
    # 4 concrete footings & tall heavy timber legs (y=0..16.0)
    for lx in (-4.8, 4.8):
        for lz in (-4.8, 4.8):
            b.box(lx - 0.85, lx + 0.85, 0.0, 1.1, lz - 0.85, lz + 0.85, "ConcreteBase")
            b.box(lx - 0.42, lx + 0.42, 1.1, 16.0, lz - 0.42, lz + 0.42, "TimberWood")
    for ry in (5.5, 11.0):
        b.box(-4.8, 4.8, ry - 0.22, ry + 0.22, -4.9, -4.5, "PineBark")
        b.box(-4.8, 4.8, ry - 0.22, ry + 0.22,  4.5,  4.9, "PineBark")
        b.box(-4.9, -4.5, ry - 0.22, ry + 0.22, -4.8, 4.8, "PineBark")
        b.box( 4.5,  4.9, ry - 0.22, ry + 0.22, -4.8, 4.8, "PineBark")
    # Exterior vertical steel access ladder (+Z)
    for sx in (-0.65, 0.65):
        b.box(sx - 0.08, sx + 0.08, 0.5, 16.5, 5.1, 5.3, "DarkSteel")
    for ly in range(2, 16, 2):
        b.box(-0.65, 0.65, ly - 0.07, ly + 0.07, 5.05, 5.35, "DarkSteel")
    # Wraparound catwalk balcony & 360-degree glass lookout cabin (y=16.0..26.0)
    b.box(-6.4, 6.4, 16.0, 16.7, -6.4, 6.4, "TimberWood")
    for rx in (-6.3, 6.3):
        b.box(rx - 0.16, rx + 0.16, 19.0, 19.3, -6.4, 6.4, "TimberWood")
    for rz in (-6.3, 6.3):
        b.box(-6.4, 6.4, 19.0, 19.3, rz - 0.16, rz + 0.16, "TimberWood")
    b.box(-4.4, 4.4, 16.7, 19.4, -4.4, 4.4, "TimberWood")
    b.box(-4.2, 4.2, 19.4, 22.8, -4.2, 4.2, "WindowGlass")
    # Stepped square hipped green roof aligned cleanly with cabin walls
    b.box(-5.6, 5.6, 22.8, 23.6, -5.6, 5.6, "SawmillGreen")
    b.box(-4.0, 4.0, 23.6, 24.6, -4.0, 4.0, "SawmillGreen")
    b.box(-2.2, 2.2, 24.6, 25.5, -2.2, 2.2, "SawmillGreen")
    b.box(-0.7, 0.7, 25.5, 26.2, -0.7, 0.7, "DarkSteel")                    # lightning rod cupola
    b.box(-2.0, 2.0, 22.1, 22.6, -2.0, 2.0, "WarmLamp")                     # warm interior cabin glow
    obj = b.build(col)

    cb = LoggingBuilder("MT_Gemini_FireLookoutCabin_Col")
    cb.box(-6.4, 6.4, 0.0, 26.0, -6.4, 6.4, "DarkSteel")
    return obj, cb.build(col)


def build_chainsaw_fuel_cache(col):
    b = LoggingBuilder("MT_Gemini_ChainsawFuelCache")
    # Weathered cut pine stump (center-left)
    b.cyl((-1.2, 1.05, 0.0), (0, 1, 0), 1.35, 1.15, 2.1, 10, "PineBark")
    b.cyl((-1.2, 2.12, 0.0), (0, 1, 0), 1.12, 1.12, 0.10, 10, "FreshPine")
    # Red chainsaw resting on stump + yellow/red gas cans beside it + stacked firewood
    b.box(-1.8, -0.5, 2.15, 2.85, -0.38, 0.38, "LoggerRed")
    b.box(-0.5,  0.9, 2.35, 2.60, -0.08, 0.08, "ChromeMetal")
    b.box( 0.8, 1.9, 0.0, 1.75, -0.55, 0.55, "HazardYellow")
    b.box( 1.1, 1.6, 1.75, 2.05, -0.25, 0.25, "DarkRubber")
    for fy in (0.35, 0.95):
        for fx in (2.3, 3.0):
            b.cyl((fx, fy, 0.0), (0, 0, 1), 0.34, 0.32, 2.2, 7, "PineBark")
    obj = b.build(col)

    cb = LoggingBuilder("MT_Gemini_ChainsawFuelCache_Col")
    cb.box(-2.6, 3.4, 0.0, 2.9, -1.4, 1.4, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_PineLogging"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_PineLogging_Batch31")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_log_stack_bunk(col),
        build_sawmill_band_saw(col),
        build_wood_chipper_trailer(col),
        build_timber_sawhorse_rack(col),
        build_fire_lookout_cabin(col),
        build_chainsaw_fuel_cache(col),
    ]

    print("\n=== MT_Gemini_PineLogging_Batch31_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_PineLogging_Batch31.blend"))


if __name__ == "__main__":
    main()
