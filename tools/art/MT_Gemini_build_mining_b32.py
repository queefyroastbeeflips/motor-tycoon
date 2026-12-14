#!/usr/bin/env python3
"""Motor Tycoon — Batch 32 (Desert, Quarry & Mining Pack, Blender 5.3).

Builds 6 release-ready low-poly Dustbowl, Old Smokey & Crusher Quarry models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_QuarryConveyorBelt  (22-stud inclined steel quarry gravel/ore conveyor truss on concrete footings)
  2. MT_Gemini_MineShaftPortal     (Timber-shored desert mine tunnel entrance w/ ore cart rails & hanging warm lantern)
  3. MT_Gemini_OreCartOnRails      (Rusted steel mining ore cart loaded w/ scrap & ore resting on timber-tie rails)
  4. MT_Gemini_DesertCactusCluster (Stylized low-poly saguaro & prickly-pear desert cactus cluster on sandstone rock)
  5. MT_Gemini_OilPumpjackRig      (Iconic dark-steel & yellow desert nodding-donkey oil pumpjack on concrete pad)
  6. MT_Gemini_RustyWaterCistern   (Elevated corrugated galvanized/rusted desert ranch water cistern on timber cribbing)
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
    "RustMetal":      (0.54, 0.28, 0.16, 0.78, 0.38),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "SandstoneRed":   (0.68, 0.42, 0.28, 0.86, 0.00),
    "OreRock":        (0.34, 0.33, 0.36, 0.84, 0.15),
    "CopperOre":      (0.74, 0.44, 0.22, 0.45, 0.72),
    "TimberWood":     (0.48, 0.33, 0.20, 0.84, 0.00),
    "WeatheredWood":  (0.38, 0.32, 0.25, 0.86, 0.00),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "CactusGreen":    (0.24, 0.50, 0.26, 0.78, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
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


class MiningBuilder:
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

    def sloped_z(self, x0, x1, y_z0, y_z1, thick, z0, z1, mat_key):
        pts = [
            (x0, y_z0, z0), (x1, y_z0, z0), (x1, y_z1, z1), (x0, y_z1, z1),
            (x0, y_z0 - thick, z0), (x1, y_z0 - thick, z0), (x1, y_z1 - thick, z1), (x0, y_z1 - thick, z1),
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


def build_quarry_conveyor_belt(col):
    b = MiningBuilder("MT_Gemini_QuarryConveyorBelt")
    # 22-stud inclined steel quarry gravel/ore conveyor belt (z=-10.5..10.5, rising from y=2.0 to y=11.5)
    b.sloped_z(-2.2, 2.2, 2.2, 11.4, 0.85, -10.5, 10.5, "HazardYellow")
    b.sloped_z(-1.6, 1.6, 2.35, 11.55, 0.25, -10.4, 10.4, "DarkRubber")
    # Support steel trestle legs on concrete pads
    for lz, lh in ((-6.5, 3.6), (1.5, 7.2), (8.5, 10.4)):
        for sx in (-2.0, 2.0):
            b.box(sx - 0.55, sx + 0.55, 0.0, 0.65, lz - 0.55, lz + 0.55, "ConcreteBase")
            b.box(sx - 0.22, sx + 0.22, 0.65, lh, lz - 0.22, lz + 0.22, "DarkSteel")
    # Lower loading hopper (-Z) & top discharge chute (+Z)
    b.box(-2.8, 2.8, 0.65, 3.4, -11.4, -8.2, "RustMetal")
    b.box(-2.0, 2.0, 8.6, 11.6, 9.6, 11.4, "DarkSteel")
    obj = b.build(col)

    cb = MiningBuilder("MT_Gemini_QuarryConveyorBelt_Col")
    cb.box(-2.8, 2.8, 0.0, 11.6, -11.4, 11.4, "DarkSteel")
    return obj, cb.build(col)


def build_mine_shaft_portal(col):
    b = MiningBuilder("MT_Gemini_MineShaftPortal")
    # True 3D recessed sandstone hillside brow (left/right/top rock walls + deep dark tunnel interior)
    b.box(-7.2, -4.4, 0.0, 11.2, -1.2, 4.8, "SandstoneRed")                 # left rock brow
    b.box( 4.4,  7.2, 0.0, 11.2, -1.2, 4.8, "SandstoneRed")                 # right rock brow
    b.box(-4.4,  4.4, 8.2, 11.2, -1.2, 4.8, "SandstoneRed")                 # top rock lintel
    b.box(-4.6,  4.6, 0.0,  8.4,  1.8, 4.8, "DarkSteel")                    # deep dark mine shaft interior
    for sx in (-4.6, 4.6):
        b.box(sx - 0.55, sx + 0.55, 0.0, 8.4, -2.4, -0.8, "TimberWood")
    b.box(-5.4, 5.4, 7.8, 9.0, -2.6, -0.8, "TimberWood")
    # Timber ties & twin steel mine rails extending out front (-Z)
    for tz in (-6.2, -4.6, -3.0, -1.4, 0.2):
        b.box(-2.6, 2.6, 0.0, 0.24, tz - 0.3, tz + 0.3, "WeatheredWood")
    for rx in (-1.6, 1.6):
        b.box(rx - 0.14, rx + 0.14, 0.24, 0.44, -6.8, 1.8, "GalvSteel")
    # Hanging warm mine lantern on right beam
    b.box(3.8, 4.6, 6.2, 7.4, -2.8, -2.0, "WarmLamp")
    obj = b.build(col)

    cb = MiningBuilder("MT_Gemini_MineShaftPortal_Col")
    cb.box(-7.2, 7.2, 0.0, 11.2, -2.6, 4.8, "DarkSteel")
    return obj, cb.build(col)


def build_ore_cart_on_rails(col):
    b = MiningBuilder("MT_Gemini_OreCartOnRails")
    # Timber rail ties & twin steel rails (10 studs long)
    for tz in (-4.4, -2.2, 0.0, 2.2, 4.4):
        b.box(-2.4, 2.4, 0.0, 0.22, tz - 0.28, tz + 0.28, "WeatheredWood")
    for rx in (-1.55, 1.55):
        b.box(rx - 0.12, rx + 0.12, 0.22, 0.40, -5.2, 5.2, "GalvSteel")
    # 4 flanged steel mine wheels & rusted steel ore tub
    for wx in (-1.55, 1.55):
        for wz in (-1.65, 1.65):
            b.cyl((wx, 0.95, wz), (1, 0, 0), 0.55, 0.55, 0.24, 10, "DarkSteel")
    b.box(-1.85, 1.85, 1.15, 3.25, -2.75, 2.75, "RustMetal")
    b.box(-2.00, 2.00, 3.05, 3.35, -2.90, 2.90, "DarkSteel")                # reinforced top rim
    # Heaped load of dark ore rocks & gleaming copper scrap chunks
    b.box(-1.55, 1.55, 3.25, 4.05, -2.2, 2.2, "OreRock")
    b.box(-0.95, 1.15, 3.85, 4.55, -1.2, 1.0, "CopperOre")
    obj = b.build(col)

    cb = MiningBuilder("MT_Gemini_OreCartOnRails_Col")
    cb.box(-2.4, 2.4, 0.0, 4.55, -5.2, 5.2, "DarkSteel")
    return obj, cb.build(col)


def build_desert_cactus_cluster(col):
    b = MiningBuilder("MT_Gemini_DesertCactusCluster")
    # Red desert sandstone boulder base
    b.cyl((0.0, 0.65, 0.0), (0, 1, 0), 2.8, 2.2, 1.3, 8, "SandstoneRed")
    # Tall main saguaro cactus trunk + 2 classic bent arms
    b.cyl((0.0, 5.2, 0.0), (0, 1, 0), 0.72, 0.62, 8.6, 8, "CactusGreen")
    b.cyl((-1.35, 5.2, 0.0), (1, 0, 0), 0.46, 0.44, 2.2, 8, "CactusGreen")
    b.cyl((-2.25, 6.8, 0.0), (0, 1, 0), 0.48, 0.42, 3.6, 8, "CactusGreen")
    b.cyl(( 1.25, 4.2, 0.2), (1, 0, 0), 0.44, 0.42, 2.0, 8, "CactusGreen")
    b.cyl(( 2.05, 5.7, 0.2), (0, 1, 0), 0.44, 0.38, 3.2, 8, "CactusGreen")
    # Shorter companion cactus & desert scrub pads
    b.cyl((1.65, 2.4, -1.35), (0, 1, 0), 0.48, 0.42, 3.4, 8, "CactusGreen")
    obj = b.build(col)

    cb = MiningBuilder("MT_Gemini_DesertCactusCluster_Col")
    cb.box(-2.8, 2.8, 0.0, 9.5, -2.8, 2.8, "DarkSteel")
    return obj, cb.build(col)


def build_oil_pumpjack_rig(col):
    b = MiningBuilder("MT_Gemini_OilPumpjackRig")
    # Concrete wellhead pad (6.4W x 13.6L)
    b.box(-3.2, 3.2, 0.0, 0.75, -6.8, 6.8, "ConcreteBase")
    # Central Samson-post A-frame truss (y=0.75..9.6)
    for sx in (-1.4, 1.4):
        b.cyl((sx, 5.2, -1.1), (0, 0.96, 0.26), 0.26, 0.22, 9.0, 6, "DarkSteel")
        b.cyl((sx, 5.2,  1.1), (0, 0.96, -0.26), 0.26, 0.22, 9.0, 6, "DarkSteel")
    b.box(-1.6, 1.6, 9.2, 9.9, -0.6, 0.6, "HazardYellow")                   # pivot bearing saddle
    # Iconic inclined yellow walking beam + curved black horsehead (-Z)
    b.sloped_z(-0.55, 0.55, 11.4, 8.6, 0.95, -5.6, 5.2, "HazardYellow")
    b.box(-0.75, 0.75, 8.4, 12.2, -6.6, -5.2, "DarkSteel")                  # horsehead hammer
    b.cyl((0.0, 4.6, -6.0), (0, 1, 0), 0.14, 0.14, 7.6, 8, "GalvSteel")     # polish rod into wellhead
    b.cyl((0.0, 1.5, -6.0), (0, 1, 0), 0.72, 0.72, 1.6, 10, "RustMetal")    # wellhead pipe collar
    # Rear counterweight crank & drive motor (+Z)
    b.box(-1.8, 1.8, 0.75, 3.6, 2.8, 6.0, "DarkSteel")
    for sx in (-1.95, 1.95):
        b.cyl((sx, 3.2, 4.4), (1, 0, 0), 1.65, 1.65, 0.35, 12, "HazardYellow")
    b.cyl((0.0, 5.8, 4.6), (0, 1, 0), 0.16, 0.16, 5.4, 8, "DarkSteel")      # pitman arm
    obj = b.build(col)

    cb = MiningBuilder("MT_Gemini_OilPumpjackRig_Col")
    cb.box(-3.2, 3.2, 0.0, 12.2, -6.8, 6.8, "DarkSteel")
    return obj, cb.build(col)


def build_rusty_water_cistern(col):
    b = MiningBuilder("MT_Gemini_RustyWaterCistern")
    # Heavy timber cribbing platform (y=0..4.5)
    for tx in (-3.2, 0.0, 3.2):
        for tz in (-3.2, 0.0, 3.2):
            b.box(tx - 0.42, tx + 0.42, 0.0, 4.5, tz - 0.42, tz + 0.42, "WeatheredWood")
    b.box(-4.2, 4.2, 4.2, 4.75, -4.2, 4.2, "TimberWood")
    # Corrugated galvanized & rusted cylindrical ranch water cistern (y=4.75..11.2)
    b.cyl((0.0, 8.0, 0.0), (0, 1, 0), 3.7, 3.7, 6.5, 16, "GalvSteel")
    for ry in (6.2, 8.2, 10.2):
        b.cyl((0.0, ry, 0.0), (0, 1, 0), 3.82, 3.82, 0.28, 16, "RustMetal")
    b.cyl((0.0, 12.0, 0.0), (0, 1, 0), 3.95, 0.65, 1.6, 16, "RustMetal")
    # Front galvanized discharge pipe & ground-level watering trough (-Z)
    b.cyl((0.0, 3.2, -4.4), (0, 1, 0), 0.22, 0.22, 3.2, 8, "GalvSteel")
    b.box(-2.4, 2.4, 0.0, 1.65, -6.6, -4.2, "GalvSteel")
    obj = b.build(col)

    cb = MiningBuilder("MT_Gemini_RustyWaterCistern_Col")
    cb.box(-4.2, 4.2, 0.0, 12.8, -6.6, 4.2, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_DesertMining"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_DesertMining_Batch32")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_quarry_conveyor_belt(col),
        build_mine_shaft_portal(col),
        build_ore_cart_on_rails(col),
        build_desert_cactus_cluster(col),
        build_oil_pumpjack_rig(col),
        build_rusty_water_cistern(col),
    ]

    print("\n=== MT_Gemini_DesertMining_Batch32_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_DesertMining_Batch32.blend"))


if __name__ == "__main__":
    main()
