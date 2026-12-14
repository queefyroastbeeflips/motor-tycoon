#!/usr/bin/env python3
"""Motor Tycoon — Batch 21 (Scrapyard & Salvage Core Infrastructure Pack, Blender 5.3).

Builds 6 iconic Salvage & Haul scrapyard infrastructure models (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_WeighbridgeScale        (12W x 24L drive-on truck weighbridge w/ ramps, yellow curbs & glowing digital totem)
  2. MT_Gemini_ScrapyardSignArch       (26W x 16H open drive-through rusted steel scrapyard entrance arch w/ hanging gears)
  3. MT_Gemini_SalvageSortTable        (8W x 7.5H x 4.5D steel salvage sorting table w/ bolt bins, scale & overhead work lamp)
  4. MT_Gemini_PartsWashTank           (Red industrial solvent parts-washer cabinet w/ open lid, flex nozzle & drain drum)
  5. MT_Gemini_EngineHoistCherryPicker (Rolling hydraulic folding engine hoist w/ boom arm, jack ram & hanging hook chain)
  6. MT_Gemini_BatteryChargingStation  (Rolling shop battery charger cart w/ red/black cables, ammeter & 2 charging batteries)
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
    "ConcreteBase":   (0.56, 0.56, 0.54, 0.84, 0.00),
    "RustMetal":      (0.54, 0.28, 0.16, 0.78, 0.38),
    "ShopRed":        (0.76, 0.18, 0.16, 0.42, 0.22),
    "ShopBlue":       (0.18, 0.40, 0.66, 0.44, 0.26),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.12),
    "SignBoard":      (0.14, 0.16, 0.20, 0.58, 0.20),
    "ScreenGlow":     (0.22, 0.88, 0.58, 0.16, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.14, 0.00),
    "AmberGlow":      (0.98, 0.74, 0.16, 0.14, 0.00),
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


class ScrapyardBuilder:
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

    def wedge_z(self, x0, x1, y_bot, y_z0, y_z1, z0, z1, mat_key):
        pts = [
            (x0, y_bot, z0), (x1, y_bot, z0), (x1, y_bot, z1), (x0, y_bot, z1),
            (x0, y_z0,  z0), (x1, y_z0,  z0), (x1, y_z1,  z1), (x0, y_z1,  z1),
        ]
        vs = [self.bm.verts.new(to_blender(*p)) for p in pts]
        mi = self._mi(mat_key)
        for q in ((0,3,2,1), (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)):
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


def build_weighbridge_scale(col):
    """Drive-on 12W x 24L steel truck weighbridge with ramps, yellow curbs & glowing weight totem."""
    b = ScrapyardBuilder("MT_Gemini_WeighbridgeScale")
    # Heavy steel scale platform (y=0..0.75) + front/rear gentle drive-on concrete ramps
    b.box(-5.6, 5.6, 0.0, 0.75, -9.5, 9.5, "DarkSteel")
    b.box(-5.0, 5.0, 0.75, 0.88, -9.2, 9.2, "GalvSteel")                    # checker-plate weigh deck
    b.wedge_z(-5.6, 5.6, 0.0, 0.08, 0.78, -12.2, -9.5, "ConcreteBase")      # front approach ramp
    b.wedge_z(-5.6, 5.6, 0.0, 0.78, 0.08,   9.5, 12.2, "ConcreteBase")      # rear exit ramp
    # Yellow guide curbs along both sides so trucks center cleanly
    for sx in (-5.5, 5.5):
        b.box(sx - 0.35, sx + 0.35, 0.75, 1.35, -9.4, 9.4, "HazardYellow")
    # Roadside digital weight-readout totem (+X side, clear of wheel lane)
    b.box(6.4, 8.2, 0.0, 1.2, -1.2, 1.2, "ConcreteBase")
    b.box(6.8, 7.8, 1.2, 8.4, -0.5, 0.5, "DarkSteel")
    b.box(6.2, 8.4, 5.8, 8.6, -2.4, 2.4, "SignBoard")
    b.box(6.0, 6.25, 6.2, 8.2, -2.0, 2.0, "ScreenGlow")                     # glowing digital weight display
    b.cyl((7.3, 9.0, 0.0), (0, 1, 0), 0.36, 0.32, 0.8, 10, "AmberGlow")
    obj = b.build(col)

    # Smooth drivable collision proxy
    cb = ScrapyardBuilder("MT_Gemini_WeighbridgeScale_Col")
    cb.box(-5.6, 5.6, 0.0, 0.88, -9.5, 9.5, "DarkSteel")
    cb.wedge_z(-5.6, 5.6, 0.0, 0.08, 0.88, -12.2, -9.5, "DarkSteel")
    cb.wedge_z(-5.6, 5.6, 0.0, 0.88, 0.08,   9.5, 12.2, "DarkSteel")
    cb.box(6.2, 8.4, 0.0, 9.4, -2.4, 2.4, "DarkSteel")
    return obj, cb.build(col)


def build_scrapyard_sign_arch(col):
    """26W x 16H open drive-through rusted steel scrapyard entrance arch with hanging gears & floodlights."""
    b = ScrapyardBuilder("MT_Gemini_ScrapyardSignArch")
    # Left & right heavy I-beam rusted towers (clear width = 20.0 studs, clear height = 13.0 studs!)
    for sx in (-11.6, 11.6):
        b.box(sx - 1.4, sx + 1.4, 0.0, 1.6, -1.6, 1.6, "ConcreteBase")
        b.box(sx - 0.85, sx + 0.85, 1.6, 14.5, -0.85, 0.85, "RustMetal")
        b.box(sx - 0.95, sx + 0.95, 1.6, 2.8, -0.95, 0.95, "HazardYellow")
    # Overhead steel bridge & framed blank scrapyard signboard
    b.box(-12.8, 12.8, 13.0, 14.2, -1.0, 1.0, "DarkSteel")
    b.box(-10.2, 10.2, 13.6, 16.8, -1.35, -0.75, "SignBoard")
    b.box(-10.5, 10.5, 13.3, 13.65, -1.45, -0.65, "SafetyOrange")
    # Iconic hanging scrap gears flanking the signboard
    for gx in (-11.6, 11.6):
        b.cyl((gx, 15.2, -1.1), (0, 0, 1), 1.45, 1.45, 0.35, 10, "RustMetal")
        b.cyl((gx, 15.2, -1.1), (0, 0, 1), 0.55, 0.55, 0.42, 8, "DarkSteel")
    # 3 overhead gooseneck floodlights illuminating the sign
    for lx in (-6.5, 0.0, 6.5):
        b.box(lx - 0.15, lx + 0.15, 16.8, 17.2, -3.2, -0.8, "DarkSteel")
        b.box(lx - 0.85, lx + 0.85, 16.5, 16.85, -3.4, -2.6, "WarmLamp")
    obj = b.build(col)

    # Hollow drive-through collision proxy
    cb = ScrapyardBuilder("MT_Gemini_ScrapyardSignArch_Col")
    for sx in (-11.6, 11.6):
        cb.box(sx - 1.4, sx + 1.4, 0.0, 14.5, -1.6, 1.6, "DarkSteel")
    cb.box(-12.8, 12.8, 13.0, 17.2, -1.45, 1.0, "DarkSteel")
    return obj, cb.build(col)


def build_salvage_sort_table(col):
    b = ScrapyardBuilder("MT_Gemini_SalvageSortTable")
    # Heavy welded steel frame & stainless top (8W x 3.5H x 4.5D)
    for lx in (-3.6, 3.6):
        for lz in (-1.9, 1.9):
            b.box(lx - 0.22, lx + 0.22, 0.0, 3.3, lz - 0.22, lz + 0.22, "DarkSteel")
    b.box(-3.8, 3.8, 0.9, 1.15, -2.0, 2.0, "DarkSteel")
    b.box(-4.0, 4.0, 3.3, 3.65, -2.25, 2.25, "GalvSteel")
    # Color-coded magnetic bolt/scrap sorting trays on tabletop
    for tx, mk in ((-2.6, "ShopRed"), (-1.1, "HazardYellow"), (0.4, "ShopBlue")):
        b.box(tx - 0.58, tx + 0.58, 3.65, 4.15, -1.4, 0.8, mk)
    # Digital bench scale on right side (+X)
    b.box(1.8, 3.4, 3.65, 4.05, -1.1, 0.9, "DarkSteel")
    b.box(1.95, 3.25, 4.05, 4.18, -0.95, 0.75, "ChromeMetal")
    b.box(2.1, 3.1, 3.72, 3.98, -1.18, -1.08, "ScreenGlow")
    # Overhead work-lamp arch spanning back of table
    for lx in (-3.6, 3.6):
        b.box(lx - 0.16, lx + 0.16, 3.65, 7.6, 1.8, 2.1, "DarkSteel")
    b.box(-3.8, 3.8, 7.4, 7.8, -0.6, 2.1, "DarkSteel")
    b.box(-3.2, 3.2, 7.2, 7.45, -0.3, 0.6, "WarmLamp")
    obj = b.build(col)

    cb = ScrapyardBuilder("MT_Gemini_SalvageSortTable_Col")
    cb.box(-4.0, 4.0, 0.0, 3.65, -2.25, 2.25, "DarkSteel")
    cb.box(-3.8, 3.8, 3.65, 7.8, 1.6, 2.1, "DarkSteel")
    return obj, cb.build(col)


def build_parts_wash_tank(col):
    b = ScrapyardBuilder("MT_Gemini_PartsWashTank")
    # Red industrial solvent parts-washer basin on 4 steel legs + lower solvent drum
    for lx in (-1.85, 1.85):
        for lz in (-1.25, 1.25):
            b.box(lx - 0.14, lx + 0.14, 0.0, 2.8, lz - 0.14, lz + 0.14, "DarkSteel")
    b.cyl((0.0, 1.35, 0.0), (0, 1, 0), 0.95, 0.95, 2.5, 12, "DarkSteel")     # solvent supply drum
    # Deep red wash basin (4.0W x 2.8D) with recessed dark interior & steel grate
    b.box(-2.0, 2.0, 2.8, 3.95, -1.4, 1.4, "ShopRed")
    b.box(-1.8, 1.8, 3.85, 4.00, -1.2, 1.2, "GalvSteel")                    # perforated wash grate
    # Propped-open hinged safety lid (+Z back)
    b.box(-2.0, 2.0, 3.95, 6.25, 1.15, 1.45, "ShopRed")
    b.box(-1.85, 1.85, 4.10, 6.10, 1.08, 1.18, "DarkSteel")
    # Flexible chrome gooseneck solvent sprayer & side switch box
    b.cyl((-1.2, 4.65, 0.65), (0, 1, 0), 0.08, 0.08, 1.4, 8, "ChromeMetal")
    b.cyl((-1.2, 5.25, 0.25), (0, 0, 1), 0.08, 0.06, 0.85, 8, "ChromeMetal")
    b.box(2.0, 2.45, 3.1, 3.8, -0.5, 0.5, "DarkSteel")
    b.box(2.38, 2.52, 3.35, 3.62, -0.2, 0.2, "ScreenGlow")
    obj = b.build(col)

    cb = ScrapyardBuilder("MT_Gemini_PartsWashTank_Col")
    cb.box(-2.0, 2.45, 0.0, 6.25, -1.4, 1.45, "DarkSteel")
    return obj, cb.build(col)


def build_engine_hoist_cherry_picker(col):
    b = ScrapyardBuilder("MT_Gemini_EngineHoistCherryPicker")
    # Rolling U-shaped steel outrigger legs on 6 caster wheels
    for lx in (-1.85, 1.85):
        b.box(lx - 0.22, lx + 0.22, 0.35, 0.72, -3.4, 2.2, "ShopRed")
        for wz in (-3.1, 0.0, 1.9):
            b.cyl((lx, 0.22, wz), (1, 0, 0), 0.22, 0.22, 0.22, 8, "DarkRubber")
    b.box(-2.05, 2.05, 0.35, 0.78, 1.75, 2.35, "ShopRed")                   # rear crossbeam
    # Vertical steel mast rising from rear crossbeam (z=2.0)
    b.box(-0.28, 0.28, 0.78, 6.25, 1.75, 2.35, "ShopRed")
    # Angled hydraulic lifting boom arm extending forward (-Z) + hydraulic jack ram
    b.cyl((0.0, 6.75, -0.55), (0, 0.32, -0.95), 0.24, 0.20, 5.8, 6, "ShopRed")
    b.cyl((0.0, 4.45,  0.55), (0, 0.72, -0.69), 0.22, 0.16, 4.2, 8, "DarkSteel")
    b.cyl((0.0, 5.55, -0.45), (0, 0.72, -0.69), 0.11, 0.11, 2.2, 8, "ChromeMetal")
    # Hanging steel hoist chain & forged yellow engine hook at boom tip
    b.cyl((0.0, 6.45, -3.15), (0, 1, 0), 0.09, 0.09, 2.2, 8, "GalvSteel")
    b.box(-0.28, 0.28, 4.95, 5.45, -3.35, -2.95, "HazardYellow")
    obj = b.build(col)

    cb = ScrapyardBuilder("MT_Gemini_EngineHoistCherryPicker_Col")
    cb.box(-2.05, 2.05, 0.0, 7.75, -3.4, 2.35, "DarkSteel")
    return obj, cb.build(col)


def build_battery_charging_station(col):
    b = ScrapyardBuilder("MT_Gemini_BatteryChargingStation")
    # Rolling blue steel battery charger cart on rear wheels
    b.box(-1.6, 1.6, 0.32, 3.65, -1.1, 1.1, "ShopBlue")
    b.box(-1.65, 1.65, 0.25, 0.55, -1.2, 1.2, "DarkSteel")
    for wx in (-1.75, 1.75):
        b.cyl((wx, 0.45, 0.85), (1, 0, 0), 0.45, 0.45, 0.24, 10, "DarkRubber")
    # Sloped top control face with glowing ammeter gauge & voltage dials
    b.box(-1.45, 1.45, 3.65, 4.25, -0.95, 0.95, "DarkSteel")
    b.box(-1.15, 0.35, 3.85, 4.32, -1.02, -0.25, "ScreenGlow")
    b.cyl((0.85, 4.28, -0.45), (0, 1, 0), 0.22, 0.22, 0.16, 8, "ShopRed")
    # Chrome rear push handle & heavy coiled red/black jumper clamps
    b.box(-1.55, 1.55, 4.45, 4.65, 1.15, 1.45, "ChromeMetal")
    for hx in (-1.45, 1.45):
        b.box(hx - 0.08, hx + 0.08, 3.55, 4.60, 0.95, 1.25, "ChromeMetal")
    b.box(-1.85, -1.55, 1.8, 3.1, -0.35, 0.35, "ShopRed")                   # red positive clamp
    b.box( 1.55,  1.85, 1.8, 3.1, -0.35, 0.35, "DarkRubber")                # black negative clamp
    # 2 car batteries sitting beside cart on rubber charging mat (-Z front)
    b.box(-1.8, 1.8, 0.0, 0.12, -2.9, -1.35, "DarkRubber")
    for bx in (-0.95, 0.95):
        b.box(bx - 0.68, bx + 0.68, 0.12, 1.25, -2.65, -1.65, "DarkSteel")
        b.box(bx - 0.62, bx + 0.62, 1.25, 1.38, -2.58, -1.72, "HazardYellow")
    obj = b.build(col)

    cb = ScrapyardBuilder("MT_Gemini_BatteryChargingStation_Col")
    cb.box(-1.85, 1.85, 0.0, 4.65, -2.90, 1.45, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_ScrapyardCore"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_ScrapyardCore_Batch21")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_weighbridge_scale(col),
        build_scrapyard_sign_arch(col),
        build_salvage_sort_table(col),
        build_parts_wash_tank(col),
        build_engine_hoist_cherry_picker(col),
        build_battery_charging_station(col),
    ]

    print("\n=== MT_Gemini_ScrapyardCore_Batch21_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_ScrapyardCore_Batch21.blend"))


if __name__ == "__main__":
    main()
