#!/usr/bin/env python3
"""Motor Tycoon — Batch 28 (Off-Road & Frontier Outpost Pack, Blender 5.3).

Builds 6 release-ready low-poly frontier biome & off-road recovery models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_QuarryGuardTower      (Elevated steel quarry watchtower w/ ladder, caged catwalk & rotating amber searchlight)
  2. MT_Gemini_PortableGeneratorSkid (Towable yellow/dark-steel diesel generator skid w/ exhaust stack, fuel cap & control panel)
  3. MT_Gemini_FieldRepairCanopy     (Open 15W x 10.5H drive-in steel/canvas field repair tent w/ workbench & overhead floodlights)
  4. MT_Gemini_FuelBowserTrailer     (2-wheel red/steel mobile diesel fuel bowser tank trailer w/ hose reel & hazard placards)
  5. MT_Gemini_RoadsideBarricadeSet  (Concrete jersey barrier + striped saw-horse barricade w/ glowing amber warning lamps)
  6. MT_Gemini_MudRecoveryWinchPost  (Buried timber/steel off-road winch anchor bollard w/ red tow ring & recovery boards)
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
    "ChromeMetal":    (0.86, 0.88, 0.92, 0.16, 0.95),
    "RustMetal":      (0.54, 0.28, 0.16, 0.78, 0.38),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.12),
    "FuelRed":        (0.76, 0.16, 0.15, 0.42, 0.22),
    "CanvasOlive":    (0.36, 0.40, 0.26, 0.86, 0.00),
    "TimberWood":     (0.48, 0.33, 0.20, 0.84, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "WindowGlass":    (0.48, 0.72, 0.84, 0.14, 0.12),
    "ScreenGlow":     (0.22, 0.88, 0.58, 0.16, 0.00),
    "AmberGlow":      (0.98, 0.76, 0.16, 0.14, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.14, 0.00),
    "SignWhite":      (0.92, 0.92, 0.90, 0.50, 0.00),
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


class FrontierBuilder:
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


def build_quarry_guard_tower(col):
    b = FrontierBuilder("MT_Gemini_QuarryGuardTower")
    # 4 concrete footings & braced steel tower legs rising to y=13.5
    for lx in (-4.2, 4.2):
        for lz in (-4.2, 4.2):
            b.box(lx - 0.85, lx + 0.85, 0.0, 1.0, lz - 0.85, lz + 0.85, "ConcreteBase")
            b.box(lx - 0.35, lx + 0.35, 1.0, 13.5, lz - 0.35, lz + 0.35, "DarkSteel")
    for ry in (5.0, 9.5):
        b.box(-4.2, 4.2, ry - 0.18, ry + 0.18, -4.3, -4.0, "RustMetal")
        b.box(-4.2, 4.2, ry - 0.18, ry + 0.18,  4.0,  4.3, "RustMetal")
        b.box(-4.3, -4.0, ry - 0.18, ry + 0.18, -4.2, 4.2, "RustMetal")
        b.box( 4.0,  4.3, ry - 0.18, ry + 0.18, -4.2, 4.2, "RustMetal")
    # Exterior vertical steel ladder on +Z side
    for sx in (-0.65, 0.65):
        b.box(sx - 0.08, sx + 0.08, 0.5, 14.0, 4.45, 4.65, "GalvSteel")
    for ly in range(2, 14, 2):
        b.box(-0.65, 0.65, ly - 0.07, ly + 0.07, 4.42, 4.68, "GalvSteel")
    # Elevated catwalk deck & lookout cabin (y=13.5..21.5)
    b.box(-5.4, 5.4, 13.5, 14.2, -5.4, 5.4, "GalvSteel")
    b.box(-5.4, 5.4, 16.4, 16.7, -5.4, -5.1, "HazardYellow")
    b.box(-5.4, 5.4, 16.4, 16.7,  5.1,  5.4, "HazardYellow")
    b.box(-5.4, -5.1, 16.4, 16.7, -5.4, 5.4, "HazardYellow")
    b.box( 5.1,  5.4, 16.4, 16.7, -5.4, 5.4, "HazardYellow")
    b.box(-3.8, 3.8, 14.2, 17.0, -3.8, 3.8, "RustMetal")
    b.box(-3.6, 3.6, 17.0, 20.6, -3.6, 3.6, "WindowGlass")
    b.box(-4.6, 4.6, 20.6, 21.6, -4.6, 4.6, "DarkSteel")
    # Roof searchlight & rotating amber warning beacon
    b.cyl((0.0, 22.3, -2.5), (0, 0, 1), 0.72, 0.52, 1.3, 10, "DarkSteel")
    b.cyl((0.0, 22.3, -3.2), (0, 0, 1), 0.64, 0.64, 0.14, 10, "WarmLamp")
    b.cyl((0.0, 22.1,  1.8), (0, 1, 0), 0.42, 0.36, 0.85, 10, "AmberGlow")
    obj = b.build(col)

    cb = FrontierBuilder("MT_Gemini_QuarryGuardTower_Col")
    cb.box(-5.4, 5.4, 0.0, 22.8, -5.4, 5.4, "DarkSteel")
    return obj, cb.build(col)


def build_portable_generator_skid(col):
    b = FrontierBuilder("MT_Gemini_PortableGeneratorSkid")
    # Heavy dark-steel forklift skid base (4.8W x 8.4L)
    b.box(-2.4, 2.4, 0.0, 0.65, -4.2, 4.2, "DarkSteel")
    # Yellow acoustic diesel generator housing + side radiator vents
    b.box(-2.1, 2.1, 0.65, 4.45, -3.6, 3.2, "HazardYellow")
    for vz in (-2.4, -1.2, 0.0, 1.2):
        b.box(-2.20, -2.08, 1.4, 3.6, vz - 0.35, vz + 0.35, "DarkSteel")
        b.box( 2.08,  2.20, 1.4, 3.6, vz - 0.35, vz + 0.35, "DarkSteel")
    # Rear glowing telemetry/breaker control panel (+Z) & chrome top exhaust stack
    b.box(-1.6, 1.6, 1.6, 3.8, 3.2, 3.55, "DarkSteel")
    b.box(-1.2, 0.5, 2.5, 3.5, 3.52, 3.64, "ScreenGlow")
    b.cyl((1.1, 3.0, 3.58), (0, 0, 1), 0.25, 0.25, 0.14, 8, "FuelRed")
    b.cyl((0.0, 5.45, -1.8), (0, 1, 0), 0.26, 0.26, 2.2, 10, "ChromeMetal")
    b.box(-0.6, 0.6, 4.45, 5.15, 0.4, 1.6, "DarkSteel")                     # central lifting bail
    obj = b.build(col)

    cb = FrontierBuilder("MT_Gemini_PortableGeneratorSkid_Col")
    cb.box(-2.4, 2.4, 0.0, 6.55, -4.2, 4.2, "DarkSteel")
    return obj, cb.build(col)


def build_field_repair_canopy(col):
    """Open 15W x 10.5H drive-in steel & olive canvas field repair tent with workbench & overhead lights."""
    b = FrontierBuilder("MT_Gemini_FieldRepairCanopy")
    W, D, H = 8.4, 10.5, 10.6
    # 6 corner/mid galvanized steel tent legs (clear width = 15.6 studs!)
    for px in (-W + 0.4, W - 0.4):
        for pz in (-D + 0.6, 0.0, D - 0.6):
            b.box(px - 0.42, px + 0.42, 0.0, 0.55, pz - 0.42, pz + 0.42, "ConcreteBase")
            b.cyl((px, H * 0.5, pz), (0, 1, 0), 0.22, 0.22, H, 8, "GalvSteel")
    # Pitched olive canvas canopy roof
    b.sloped_x(-W - 0.4, 0.0, H - 0.2, H + 3.2, 0.45, -D - 0.4, D + 0.4, "CanvasOlive")
    b.sloped_x( 0.0, W + 0.4, H + 3.2, H - 0.2, 0.45, -D - 0.4, D + 0.4, "CanvasOlive")
    # Side drop-down canvas valance flaps & overhead warm work light strips
    b.box(-W - 0.2, -W + 0.2, H - 1.6, H, -D, D, "CanvasOlive")
    b.box( W - 0.2,  W + 0.2, H - 1.6, H, -D, D, "CanvasOlive")
    for lz in (-5.0, 5.0):
        b.box(-3.6, 3.6, H + 1.2, H + 1.55, lz - 0.35, lz + 0.35, "WarmLamp")
    # Tucked side field workbench along +X edge (clear of vehicle drive-in lane)
    b.box(6.0, 7.8, 0.0, 3.2, -3.2, 3.2, "TimberWood")
    b.box(6.2, 7.6, 3.2, 4.1, -2.4, -0.4, "FuelRed")                        # field toolbox
    obj = b.build(col)

    # Hollow drive-in collision proxy
    cb = FrontierBuilder("MT_Gemini_FieldRepairCanopy_Col")
    cb.box(-W, -W + 0.8, 0.0, H, -D, D, "DarkSteel")
    cb.box( W - 0.8, W,  0.0, H, -D, D, "DarkSteel")
    cb.box(-W - 0.4, W + 0.4, H - 0.4, H + 3.4, -D - 0.4, D + 0.4, "DarkSteel")
    return obj, cb.build(col)


def build_fuel_bowser_trailer(col):
    b = FrontierBuilder("MT_Gemini_FuelBowserTrailer")
    # Heavy steel trailer frame, twin tires & front hitch tongue (-Z)
    b.box(-2.4, 2.4, 0.95, 1.35, -3.8, 3.6, "DarkSteel")
    b.box(-0.26, 0.26, 0.95, 1.30, -6.2, -3.8, "DarkSteel")
    b.cyl((0.0, 0.65, -5.6), (0, 1, 0), 0.14, 0.14, 1.3, 8, "ChromeMetal")  # jockey stand
    for wx in (-2.75, 2.75):
        b.cyl((wx, 1.10, 0.2), (1, 0, 0), 1.10, 1.10, 0.72, 12, "DarkRubber")
        b.cyl((wx, 1.10, 0.2), (1, 0, 0), 0.52, 0.52, 0.78, 8, "GalvSteel")
        b.box(wx - 0.45, wx + 0.45, 2.25, 2.45, -1.4, 1.8, "DarkSteel")
    # Cylindrical red mobile diesel fuel tank (radius 1.75, length 6.2)
    b.cyl((0.0, 3.15, 0.0), (0, 0, 1), 1.75, 1.75, 6.2, 14, "FuelRed")
    b.cyl((0.0, 5.05, -1.0), (0, 1, 0), 0.45, 0.45, 0.45, 10, "ChromeMetal") # fill dome
    # Side hazard fuel placards & rear pump/hose reel cabinet (+Z)
    for sx in (-1.82, 1.82):
        b.box(sx - 0.06, sx + 0.06, 2.55, 3.75, -0.8, 0.8, "HazardYellow")
    b.box(-1.6, 1.6, 1.35, 3.85, 3.1, 4.2, "DarkSteel")
    b.cyl((0.0, 2.55, 4.35), (0, 0, 1), 0.72, 0.72, 0.35, 12, "DarkRubber") # fuel hose reel
    obj = b.build(col)

    cb = FrontierBuilder("MT_Gemini_FuelBowserTrailer_Col")
    cb.box(-3.15, 3.15, 0.0, 5.25, -6.2, 4.5, "DarkSteel")
    return obj, cb.build(col)


def build_roadside_barricade_set(col):
    b = FrontierBuilder("MT_Gemini_RoadsideBarricadeSet")
    # Left: Heavy precast concrete jersey barrier (x=-5.2..-0.4)
    b.box(-5.2, -0.4, 0.0, 1.0, -1.1, 1.1, "ConcreteBase")
    b.box(-5.2, -0.4, 1.0, 2.6, -0.65, 0.65, "ConcreteBase")
    b.box(-5.2, -0.4, 2.6, 3.2, -0.38, 0.38, "ConcreteBase")
    # Right: Striped orange/white saw-horse road barricade w/ twin blinking amber lamps (x=0.6..5.4)
    for lx in (1.2, 4.8):
        b.box(lx - 0.16, lx + 0.16, 0.0, 3.6, -0.85, 0.85, "GalvSteel")
    b.box(0.6, 5.4, 2.65, 3.45, -0.22, 0.22, "SafetyOrange")
    for sx in (1.4, 3.0, 4.6):
        b.box(sx - 0.35, sx + 0.35, 2.68, 3.42, -0.26, 0.26, "SignWhite")
    b.box(0.6, 5.4, 1.55, 2.15, -0.20, 0.20, "SignWhite")
    for lx in (1.2, 4.8):
        b.cyl((lx, 3.85, 0.0), (0, 1, 0), 0.26, 0.24, 0.45, 8, "AmberGlow")
    obj = b.build(col)

    cb = FrontierBuilder("MT_Gemini_RoadsideBarricadeSet_Col")
    cb.box(-5.2, 5.4, 0.0, 4.10, -1.1, 1.1, "DarkSteel")
    return obj, cb.build(col)


def build_mud_recovery_winch_post(col):
    b = FrontierBuilder("MT_Gemini_MudRecoveryWinchPost")
    # Heavy concrete collar & buried steel/timber off-road winch anchor post
    b.cyl((0.0, 0.45, 0.0), (0, 1, 0), 1.45, 1.25, 0.90, 10, "ConcreteBase")
    b.cyl((0.0, 2.65, 0.0), (0, 1, 0), 0.68, 0.64, 4.4, 10, "TimberWood")
    b.cyl((0.0, 4.95, 0.0), (0, 1, 0), 0.72, 0.72, 0.30, 10, "HazardYellow")
    # Forged red steel winch D-ring eye bolted to front (-Z)
    b.box(-0.55, 0.55, 2.25, 3.05, -1.25, -0.60, "FuelRed")
    # Twin orange off-road traction recovery boards leaning against the post (+X)
    for ox, oz in ((1.25, 0.35), (1.75, -0.25)):
        b.box(ox - 0.22, ox + 0.22, 0.0, 3.45, oz - 0.58, oz + 0.58, "SafetyOrange")
    obj = b.build(col)

    cb = FrontierBuilder("MT_Gemini_MudRecoveryWinchPost_Col")
    cb.box(-1.45, 2.05, 0.0, 5.10, -1.45, 1.45, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_FrontierOutpost"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_FrontierOutpost_Batch28")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_quarry_guard_tower(col),
        build_portable_generator_skid(col),
        build_field_repair_canopy(col),
        build_fuel_bowser_trailer(col),
        build_roadside_barricade_set(col),
        build_mud_recovery_winch_post(col),
    ]

    print("\n=== MT_Gemini_FrontierOutpost_Batch28_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_FrontierOutpost_Batch28.blend"))


if __name__ == "__main__":
    main()
