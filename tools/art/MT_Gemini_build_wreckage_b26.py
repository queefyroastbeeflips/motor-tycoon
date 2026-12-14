#!/usr/bin/env python3
"""Motor Tycoon — Batch 26 (Salvage Yard Storage & Wreckage Props Pack, Blender 5.3).

Builds 6 iconic low-poly scrapyard storage & wreckage props (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_CrushedCarCubeStack   (Stacked crushed steel car bales in faded red, blue & teal strapped on heavy pallets)
  2. MT_Gemini_SalvageEngineRack     (2-tier heavy steel engine storage rack holding 3 stripped V8/I4 engine blocks)
  3. MT_Gemini_TirePileMound         (Chunky stacked scrap tire mound w/ scattered alloy rims & orange safety cone)
  4. MT_Gemini_RustyCarFrameShell    (Stripped bare-metal & rusted unibody car frame skeleton on rusted steel stands)
  5. MT_Gemini_IndustrialDumpsterBin (Heavy 10-stud open-top roll-off scrap skip/dumpster bin filled w/ scrap steel)
  6. MT_Gemini_PropaneTankCage       (Galvanized/yellow forklift & torch propane cylinder exchange cage w/ 6 white tanks)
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
    "FadedRed":       (0.68, 0.22, 0.20, 0.64, 0.26),
    "FadedBlue":      (0.22, 0.38, 0.56, 0.64, 0.26),
    "FadedTeal":      (0.24, 0.52, 0.50, 0.62, 0.24),
    "DumpsterGreen":  (0.18, 0.38, 0.26, 0.58, 0.30),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.12),
    "PalletWood":     (0.58, 0.42, 0.25, 0.84, 0.00),
    "PropaneWhite":   (0.92, 0.92, 0.90, 0.44, 0.10),
    "BrassAccent":    (0.84, 0.68, 0.22, 0.32, 0.84),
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


class WreckBuilder:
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


def build_crushed_car_cube_stack(col):
    b = WreckBuilder("MT_Gemini_CrushedCarCubeStack")
    # Heavy timber pallet base (8.6W x 5.4D)
    b.box(-4.3, 4.3, 0.0, 0.55, -2.7, 2.7, "PalletWood")
    # 3 stacked crushed car cubes (bottom-left Red, bottom-right Blue, top-center Teal)
    cubes = [
        (-2.1, 0.55, 0.0, 3.8, 2.5, 4.4, "FadedRed"),
        ( 2.1, 0.55, 0.0, 3.8, 2.5, 4.4, "FadedBlue"),
        (-0.2, 3.05, 0.1, 4.2, 2.4, 4.3, "FadedTeal"),
    ]
    for cx, cy, cz, sx, sy, sz, mk in cubes:
        hx, hz = sx * 0.5, sz * 0.5
        b.box(cx - hx, cx + hx, cy, cy + sy, cz - hz, cz + hz, mk)
        # Crushed panel creases, rust pockets & steel baling bands
        b.box(cx - hx - 0.12, cx + hx + 0.12, cy + sy * 0.35, cy + sy * 0.65, cz - hz * 0.7, cz + hz * 0.7, "RustMetal")
        b.box(cx - hx * 0.6, cx + hx * 0.6, cy + sy * 0.15, cy + sy * 0.85, cz - hz - 0.10, cz + hz + 0.10, "ChromeMetal")
        for bz in (cz - hz * 0.45, cz + hz * 0.45):
            b.box(cx - hx - 0.14, cx + hx + 0.14, cy - 0.04, cy + sy + 0.06, bz - 0.10, bz + 0.10, "DarkSteel")
    obj = b.build(col)

    cb = WreckBuilder("MT_Gemini_CrushedCarCubeStack_Col")
    cb.box(-4.3, 4.3, 0.0, 5.55, -2.7, 2.7, "DarkSteel")
    return obj, cb.build(col)


def build_salvage_engine_rack(col):
    b = WreckBuilder("MT_Gemini_SalvageEngineRack")
    # Heavy welded 2-tier engine storage rack (9.6W x 7.2H x 3.6D)
    W, D, H = 4.8, 1.8, 7.2
    for cx in (-W + 0.2, 0.0, W - 0.2):
        for cz in (-D + 0.2, D - 0.2):
            b.box(cx - 0.18, cx + 0.18, 0.0, H, cz - 0.18, cz + 0.18, "DarkSteel")
    for sy in (0.65, 3.85, 6.95):
        b.box(-W, W, sy - 0.18, sy + 0.18, -D, D, "SafetyOrange")
    # 3 stripped salvage engine blocks resting on rack cradles
    for ex, ey, block_mat, cover_mat in (
        (-2.4, 0.85, "RustMetal", "FadedRed"),
        ( 2.4, 0.85, "GalvSteel", "FadedBlue"),
        (-2.4, 4.05, "DarkSteel", "ChromeMetal"),
    ):
        b.box(ex - 1.05, ex + 1.05, ey, ey + 1.35, -1.15, 1.15, block_mat)
        b.box(ex - 1.35, ex + 1.35, ey + 1.35, ey + 1.95, -1.05, 1.05, cover_mat)
        b.box(ex - 0.55, ex + 0.55, ey + 1.95, ey + 2.45, -0.75, 0.75, "ChromeMetal")
        b.cyl((ex, ey + 0.65, -1.25), (0, 0, 1), 0.36, 0.36, 0.22, 10, "DarkSteel")
    # Spare transmission case on upper-right bay
    b.cyl((2.4, 4.85, 0.0), (0, 0, 1), 0.72, 0.42, 2.35, 10, "GalvSteel")
    obj = b.build(col)

    cb = WreckBuilder("MT_Gemini_SalvageEngineRack_Col")
    cb.box(-W, W, 0.0, H, -D, D, "DarkSteel")
    return obj, cb.build(col)


def build_tire_pile_mound(col):
    b = WreckBuilder("MT_Gemini_TirePileMound")
    # Chunky clustered pile of 11 scrap rubber tires with occasional alloy rims
    tires = [
        (-2.2, 0.45, -1.4, (0, 1, 0), 1.35, False),
        ( 0.6, 0.45, -1.6, (0, 1, 0), 1.40, True),
        ( 2.8, 0.45, -0.2, (0, 1, 0), 1.30, False),
        (-1.4, 0.45,  1.6, (0, 1, 0), 1.45, True),
        ( 1.4, 0.45,  1.8, (0, 1, 0), 1.35, False),
        (-1.5, 1.35, -0.5, (0, 1, 0), 1.32, False),
        ( 1.2, 1.35, -0.3, (0, 1, 0), 1.35, True),
        ( 0.0, 1.35,  1.2, (0, 1, 0), 1.30, False),
        (-0.2, 2.25,  0.1, (0, 1, 0), 1.28, True),
        ( 0.2, 3.12, -0.1, (0, 1, 0), 1.22, False),
        (-3.4, 1.30,  0.6, (0.85, 0.52, 0.0), 1.30, True),
    ]
    for tx, ty, tz, axis, rad, has_rim in tires:
        b.cyl((tx, ty, tz), axis, rad, rad, 0.85, 12, "DarkRubber")
        if has_rim:
            b.cyl((tx, ty, tz), axis, rad * 0.52, rad * 0.52, 0.90, 8, "GalvSteel")
    # Orange safety cone standing in front (-Z)
    b.box(3.0, 4.2, 0.0, 0.20, -3.4, -2.2, "DarkRubber")
    b.cyl((3.6, 1.10, -2.8), (0, 1, 0), 0.50, 0.14, 1.85, 8, "SafetyOrange")
    obj = b.build(col)

    cb = WreckBuilder("MT_Gemini_TirePileMound_Col")
    cb.box(-4.2, 4.2, 0.0, 3.60, -3.4, 3.2, "DarkSteel")
    return obj, cb.build(col)


def build_rusty_car_frame_shell(col):
    b = WreckBuilder("MT_Gemini_RustyCarFrameShell")
    # 4 rusted steel jack stands supporting a stripped bare-metal car frame skeleton
    for sx in (-2.6, 2.6):
        for sz in (-3.6, 3.6):
            b.box(sx - 0.45, sx + 0.45, 0.0, 1.25, sz - 0.45, sz + 0.45, "RustMetal")
    # Twin longitudinal chassis frame rails & crossmembers
    for rx in (-2.5, 2.5):
        b.box(rx - 0.28, rx + 0.28, 1.25, 1.85, -5.8, 5.8, "RustMetal")
    for cz in (-5.6, -2.4, 0.0, 2.4, 5.6):
        b.box(-2.8, 2.8, 1.25, 1.75, cz - 0.25, cz + 0.25, "DarkSteel")
    # Stripped A/B/C roof pillars & roof ring skeleton (hollow open cabin!)
    for sx in (-2.7, 2.7):
        b.box(sx - 0.22, sx + 0.22, 1.85, 4.65, -1.8, -1.4, "RustMetal")
        b.box(sx - 0.22, sx + 0.22, 1.85, 4.65,  0.4,  0.8, "RustMetal")
        b.box(sx - 0.22, sx + 0.22, 1.85, 4.65,  2.6,  3.1, "RustMetal")
        b.box(sx - 0.24, sx + 0.24, 4.55, 4.92, -1.8,  3.1, "RustMetal")
    b.box(-2.8, 2.8, 4.55, 4.92, -1.8, -1.35, "GalvSteel")
    b.box(-2.8, 2.8, 4.55, 4.92,  2.6,  3.10, "GalvSteel")
    # Front radiator core support frame
    b.box(-2.8, 2.8, 1.85, 3.25, -5.8, -5.3, "RustMetal")
    obj = b.build(col)

    cb = WreckBuilder("MT_Gemini_RustyCarFrameShell_Col")
    cb.box(-3.0, 3.0, 0.0, 4.95, -5.8, 5.8, "DarkSteel")
    return obj, cb.build(col)


def build_industrial_dumpster_bin(col):
    b = WreckBuilder("MT_Gemini_IndustrialDumpsterBin")
    # Heavy 10L x 6.4W x 4.8H open-top green roll-off scrap dumpster skip
    W, D, H = 3.2, 5.2, 4.6
    b.box(-W, W, 0.0, 0.55, -D, D, "DarkSteel")                             # skid base
    b.box(-W, -W + 0.42, 0.55, H, -D, D, "DumpsterGreen")
    b.box( W - 0.42, W,  0.55, H, -D, D, "DumpsterGreen")
    b.box(-W, W, 0.55, H, -D, -D + 0.42, "DumpsterGreen")
    b.box(-W, W, 0.55, H,  D - 0.42, D, "DumpsterGreen")
    # Vertical exterior reinforcement ribs & yellow corner hazard stripes
    for rz in (-3.4, 0.0, 3.4):
        b.box(-W - 0.16, -W, 0.6, H, rz - 0.22, rz + 0.22, "DumpsterGreen")
        b.box( W, W + 0.16,  0.6, H, rz - 0.22, rz + 0.22, "DumpsterGreen")
    b.box(-W - 0.18, W + 0.18, H - 0.35, H + 0.10, -D - 0.15, D + 0.15, "DarkSteel")
    b.box(-W - 0.18, -W + 0.3, 0.65, 2.2, -D - 0.12, -D + 0.3, "HazardYellow")
    b.box( W - 0.3, W + 0.18,  0.65, 2.2, -D - 0.12, -D + 0.3, "HazardYellow")
    # Front roll-off hook-lift bar (-Z) & mound of scrap metal plates inside
    b.cyl((0.0, 2.2, -D - 0.45), (1, 0, 0), 0.16, 0.16, 2.2, 8, "GalvSteel")
    b.box(-2.5, 2.5, 0.55, 3.4, -4.4, 4.4, "RustMetal")
    b.box(-1.8, 2.2, 3.4, 4.3, -3.2, 2.8, "GalvSteel")
    b.box(-2.2, 1.2, 4.0, 5.1, -1.6, 1.8, "FadedRed")                       # protruding crushed fender
    obj = b.build(col)

    cb = WreckBuilder("MT_Gemini_IndustrialDumpsterBin_Col")
    cb.box(-W - 0.18, W + 0.18, 0.0, 5.1, -D - 0.55, D + 0.15, "DarkSteel")
    return obj, cb.build(col)


def build_propane_tank_cage(col):
    b = WreckBuilder("MT_Gemini_PropaneTankCage")
    # Industrial yellow/galvanized propane cylinder lock-up cage (7.2W x 6.4H x 3.4D)
    W, D, H = 3.6, 1.7, 6.4
    b.box(-W, W, 0.0, 0.35, -D, D, "DarkSteel")
    b.box(-W, W, H - 0.35, H, -D, D, "HazardYellow")
    for cx in (-W + 0.18, 0.0, W - 0.18):
        for cz in (-D + 0.18, D - 0.18):
            b.box(cx - 0.16, cx + 0.16, 0.35, H - 0.35, cz - 0.16, cz + 0.16, "HazardYellow")
    # Mid shelf & slotted cage mesh bars
    b.box(-W, W, 3.25, 3.45, -D, D, "DarkSteel")
    for bx in (-2.7, -1.8, -0.9, 0.9, 1.8, 2.7):
        b.box(bx - 0.06, bx + 0.06, 0.35, H - 0.35, -D, -D + 0.12, "GalvSteel")
        b.box(bx - 0.06, bx + 0.06, 0.35, H - 0.35,  D - 0.12, D, "GalvSteel")
    # 6 white industrial propane tanks stocked on the 2 shelves
    for sy in (0.35, 3.45):
        for tx in (-2.25, 0.0, 2.25):
            b.cyl((tx, sy + 1.15, 0.0), (0, 1, 0), 0.72, 0.72, 2.15, 12, "PropaneWhite")
            b.cyl((tx, sy + 2.35, 0.0), (0, 1, 0), 0.52, 0.52, 0.32, 10, "GalvSteel")
            b.cyl((tx, sy + 2.48, 0.0), (0, 1, 0), 0.14, 0.14, 0.25, 8, "BrassAccent")
    # Top hazard placard sign
    b.box(-2.4, 2.4, H, H + 1.1, -D, -D + 0.25, "SafetyOrange")
    obj = b.build(col)

    cb = WreckBuilder("MT_Gemini_PropaneTankCage_Col")
    cb.box(-W, W, 0.0, H + 1.1, -D, D, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_WreckageYard"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_WreckageYard_Batch26")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_crushed_car_cube_stack(col),
        build_salvage_engine_rack(col),
        build_tire_pile_mound(col),
        build_rusty_car_frame_shell(col),
        build_industrial_dumpster_bin(col),
        build_propane_tank_cage(col),
    ]

    print("\n=== MT_Gemini_WreckageYard_Batch26_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_WreckageYard_Batch26.blend"))


if __name__ == "__main__":
    main()
