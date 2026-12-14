#!/usr/bin/env python3
"""Motor Tycoon — Batch 9 (Enterable & High-Detail): Core World Hubs & Landmarks.

Builds three iconic gameplay hub structures (1 unit = 1 stud, +Y up, -Z front):
  1. MT_Gemini_StarterGarage    (~34 x 19 x 26 studs) — Enterable player Starter Garage with wide 14x11.5 drive-in bay
       for pickups/trailers, roof parapet & blank signboard, interior hydraulic lift pad, tire rack, parts counter,
       tool chest, diagnostic monitor, air compressor & warm overhead bay lights.
  2. MT_Gemini_ContractBoardHub (~18 x 12.5 x 8 studs) — Covered town Contract & Rumor Board kiosk with pitched
       shingle roof, timber framing, twin glowing lamps, large blank contract board, side rumor board & bench.
  3. MT_Gemini_FoundryFurnace   (~44 x 30 x 28 studs) — Iconic Ironworks Foundry with twin tall brick-and-steel
       smokestacks, glowing molten furnace arches on the front face, heavy steel catwalk, crane beam & roof monitor.
"""

import os
import sys
import bpy
import bmesh
from mathutils import Vector


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


PALETTE = {
    "GarageTan":      (0.74, 0.70, 0.62, 0.78, 0.00),
    "GarageRed":      (0.72, 0.20, 0.16, 0.48, 0.18),
    "GarageBlue":     (0.22, 0.42, 0.64, 0.48, 0.25),
    "FoundryBrick":   (0.46, 0.23, 0.17, 0.82, 0.00),
    "FoundrySteel":   (0.28, 0.31, 0.36, 0.56, 0.52),
    "MoltenGlow":     (0.98, 0.44, 0.08, 0.15, 0.00),
    "WarmWood":       (0.48, 0.32, 0.19, 0.80, 0.00),
    "FreshPine":      (0.68, 0.54, 0.36, 0.76, 0.00),
    "DarkSteel":      (0.14, 0.16, 0.19, 0.54, 0.55),
    "ConcreteFloor":  (0.54, 0.55, 0.54, 0.84, 0.00),
    "BareMetal":      (0.64, 0.67, 0.71, 0.32, 0.84),
    "HazardYellow":   (0.92, 0.74, 0.16, 0.48, 0.10),
    "SignBoard":      (0.16, 0.18, 0.22, 0.58, 0.20),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.15, 0.00),
    "ScreenGlow":     (0.22, 0.86, 0.62, 0.18, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.86, 0.00),
    "WindowGlass":    (0.48, 0.70, 0.80, 0.16, 0.12),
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


class HubBuilder:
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


def build_starter_garage(col):
    b = HubBuilder("MT_Gemini_StarterGarage")
    W, D, H, T, y_fl = 17.0, 13.0, 15.0, 1.0, 0.5
    b.box(-W - 0.5, W + 0.5, 0.0, y_fl, -D - 3.0, D + 0.5, "ConcreteFloor")
    b.box(-W, W, y_fl, H, D - T, D, "GarageTan")
    b.box(-W, -W + T, y_fl, H, -D, D - T, "GarageTan")
    b.box( W - T, W,  y_fl, H, -D, D - T, "GarageTan")
    b.box(-W - 0.15, W + 0.15, 1.0, 2.2, D - 0.1, D + 0.15, "GarageRed")
    b.box(-W - 0.15, -W, 1.0, 2.2, -D, D, "GarageRed")
    b.box( W,  W + 0.15, 1.0, 2.2, -D, D, "GarageRed")

    # Front wall: wide 14x11.5 open drive-in bay (x=-12..2) + office window + side walk-in door (x=10..14)
    b.box(-W, W, 12.0, H, -D, -D + T, "GarageTan")
    b.box(-W, -12.0, y_fl, 12.0, -D, -D + T, "GarageTan")
    b.box( 2.0, 10.0, y_fl, 12.0, -D, -D + T, "GarageTan")
    b.box(14.0, W,    y_fl, 12.0, -D, -D + T, "GarageTan")
    b.box(10.0, 14.0, 9.2, 12.0, -D, -D + T, "GarageTan")
    b.box(-12.3, 2.3, 11.4, 12.8, -D - 0.7, -D + 0.4, "DarkSteel")
    b.box(-12.0, 2.0, 10.6, 11.4, -D + 0.1, -D + 0.4, "BareMetal")
    for bx in (-12.6, 2.6):
        b.box(bx - 0.35, bx + 0.35, y_fl, 3.8, -D - 1.4, -D - 0.7, "HazardYellow")
    b.box(3.5, 8.8, 4.2, 8.6, -D - 0.2, -D + 0.2, "DarkSteel")
    b.box(3.8, 8.5, 4.5, 8.3, -D - 0.25, -D + 0.25, "WindowGlass")

    # Roof parapet + blank signboard + exterior & interior lamps
    b.box(-W - 0.6, W + 0.6, H, H + 1.2, -D - 0.6, D + 0.6, "DarkSteel")
    b.box(-13.5, 13.5, H + 1.2, H + 4.4, -D - 0.4, -D + 0.8, "GarageTan")
    b.box(-13.8, 13.8, H + 4.2, H + 4.7, -D - 0.6, -D + 1.0, "GarageRed")
    b.box(-11.5, 11.5, H + 1.5, H + 3.9, -D - 0.75, -D - 0.35, "SignBoard")
    for lx in (-9.0, -1.0, 12.0):
        b.box(lx - 1.0, lx + 1.0, 12.4, 12.8, -D - 1.2, -D - 0.4, "DarkSteel")
        b.box(lx - 0.8, lx + 0.8, 12.2, 12.45, -D - 1.1, -D - 0.5, "WarmLamp")
    for lz in (-5.0, 4.0):
        b.box(-10.0, 10.0, H - 0.45, H - 0.1, lz - 0.5, lz + 0.5, "WarmLamp")

    # Walk-in interior: floor lift pad, parts counter + diag monitor, red tool chest & tire rack
    b.box(-9.0, -1.0, y_fl, y_fl + 0.25, -5.5, 5.5, "DarkSteel")
    b.box(-8.6, -6.2, y_fl + 0.25, y_fl + 0.45, -4.8, 4.8, "GarageBlue")
    b.box(-3.8, -1.4, y_fl + 0.25, y_fl + 0.45, -4.8, 4.8, "GarageBlue")
    b.box(5.5, 14.5, y_fl, 3.8, 4.5, 6.8, "GarageRed")
    b.box(5.2, 14.8, 3.8, 4.1, 4.2, 7.1, "BareMetal")
    b.box(9.0, 11.5, 4.1, 5.8, 5.2, 5.6, "DarkSteel")
    b.box(9.2, 11.3, 4.3, 5.6, 5.1, 5.3, "ScreenGlow")
    b.box(-15.2, -13.2, y_fl, 4.2, 2.0, 9.5, "GarageRed")
    b.box(-15.5, -13.5, y_fl, 7.6, -8.0, -1.0, "DarkSteel")
    for ty in (2.2, 5.0):
        b.box(-15.3, -13.7, ty, ty + 1.8, -7.4, -1.6, "DarkRubber")
    obj = b.build(col)

    cb = HubBuilder("MT_Gemini_StarterGarage_Col")
    cb.box(-W - 0.5, W + 0.5, 0.0, y_fl, -D - 3.0, D + 0.5, "DarkSteel")
    cb.box(-W, W, y_fl, H, D - T, D, "DarkSteel")
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkSteel")
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkSteel")
    cb.box(-W, -12.0, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box( 2.0, 10.0, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box(14.0, W,    y_fl, H, -D, -D + T, "DarkSteel")
    cb.box(-12.0, 2.0, 12.0, H, -D, -D + T, "DarkSteel")
    cb.box( 10.0, 14.0, 9.2, H, -D, -D + T, "DarkSteel")
    cb.box(-W - 0.6, W + 0.6, H, H + 1.4, -D - 0.6, D + 0.6, "DarkSteel")
    cb.box(5.5, 14.5, y_fl, 4.1, 4.5, 6.8, "DarkSteel")
    return obj, cb.build(col)


def build_contract_board_hub(col):
    b = HubBuilder("MT_Gemini_ContractBoardHub")
    y_fl = 0.5
    b.box(-9.0, 9.0, 0.0, y_fl, -4.2, 4.2, "ConcreteFloor")
    for px in (-8.0, 8.0):
        for pz in (-3.2, 3.2):
            b.box(px - 0.4, px + 0.4, y_fl, 9.5, pz - 0.4, pz + 0.4, "WarmWood")
            b.box(px - 0.55, px + 0.55, y_fl, 1.4, pz - 0.55, pz + 0.55, "DarkSteel")
    b.sloped_z(-9.4, 9.4, 9.2, 12.2, 0.45, -4.8, 0.0, "DarkSteel")
    b.sloped_z(-9.4, 9.4, 12.2, 9.2, 0.45,  0.0, 4.8, "DarkSteel")
    b.box(-8.6, 8.6, 9.0, 9.5, -3.6, 3.6, "WarmWood")
    b.box(-7.2, 2.6, 2.6, 8.2, -0.5, 0.5, "WarmWood")
    b.box(-6.8, 2.2, 3.0, 7.8, -0.65, 0.65, "SignBoard")
    b.box(3.4, 7.2, 3.2, 7.6, -0.45, 0.45, "WarmWood")
    b.box(3.7, 6.9, 3.5, 7.3, -0.6, 0.6, "FreshPine")
    for lx in (-4.2, 0.0, 5.2):
        b.box(lx - 0.8, lx + 0.8, 8.6, 9.0, -2.0, -1.2, "DarkSteel")
        b.box(lx - 0.6, lx + 0.6, 8.4, 8.65, -1.9, -1.3, "WarmLamp")
    b.box(-5.5, 1.5, 1.6, 1.95, -3.6, -2.2, "FreshPine")
    for bx in (-4.8, 0.8):
        b.box(bx - 0.25, bx + 0.25, y_fl, 1.6, -3.4, -2.4, "DarkSteel")
    obj = b.build(col)

    cb = HubBuilder("MT_Gemini_ContractBoardHub_Col")
    cb.box(-9.0, 9.0, 0.0, y_fl, -4.2, 4.2, "DarkSteel")
    cb.box(-7.2, 7.2, y_fl, 8.2, -0.65, 0.65, "DarkSteel")
    cb.box(-9.4, 9.4, 9.0, 12.2, -4.8, 4.8, "DarkSteel")
    return obj, cb.build(col)


def build_foundry_furnace(col):
    b = HubBuilder("MT_Gemini_FoundryFurnace")
    W, D, H, y_fl = 22.0, 14.0, 18.0, 0.8
    b.box(-W - 0.8, W + 0.8, 0.0, y_fl, -D - 3.0, D + 0.8, "ConcreteFloor")
    b.box(-W, W, y_fl, H, -D, D, "FoundryBrick")
    for px in (-21.8, -11.0, 0.0, 11.0, 21.8):
        b.box(px - 0.7, px + 0.7, y_fl, H + 0.6, -D - 0.6, -D + 0.4, "DarkSteel")
        b.box(px - 0.7, px + 0.7, y_fl, H + 0.6,  D - 0.4,  D + 0.6, "DarkSteel")
    for fx in (-14.0, 0.0, 14.0):
        b.box(fx - 4.2, fx + 4.2, y_fl, 9.2, -D - 0.5, -D + 0.2, "DarkSteel")
        b.box(fx - 3.4, fx + 3.4, y_fl + 0.6, 8.0, -D - 0.65, -D - 0.35, "MoltenGlow")
        b.sloped_z(fx - 4.6, fx + 4.6, 9.4, 11.2, 0.45, -D - 3.2, -D, "FoundrySteel")
        b.box(fx - 4.2, fx + 4.2, y_fl, 0.7, -D - 2.6, -D, "HazardYellow")
    b.box(-W - 0.4, W + 0.4, 12.0, 12.5, -D - 3.2, -D, "FoundrySteel")
    b.box(-W - 0.4, W + 0.4, 14.4, 14.7, -D - 3.2, -D - 2.9, "HazardYellow")
    for rx in (-21.0, -14.0, -7.0, 0.0, 7.0, 14.0, 21.0):
        b.box(rx - 0.18, rx + 0.18, 12.5, 14.6, -D - 3.15, -D - 2.85, "DarkSteel")
    b.sloped_x(-W - 1.0, -6.0, H - 0.2, H + 3.4, 0.65, -D - 0.8, D + 0.8, "DarkSteel")
    b.sloped_x( 6.0,  W + 1.0, H + 3.4, H - 0.2, 0.65, -D - 0.8, D + 0.8, "DarkSteel")
    b.box(-6.0, 6.0, H + 3.0, H + 6.2, -D + 1.0, D - 1.0, "FoundrySteel")
    b.box(-6.2, 6.2, H + 4.0, H + 5.2, -D + 2.0, D - 2.0, "MoltenGlow")
    b.box(-6.6, 6.6, H + 6.2, H + 6.9, -D + 0.5, D - 0.5, "DarkSteel")
    for sx in (-12.5, 12.5):
        b.box(sx - 2.6, sx + 2.6, H + 1.0, H + 12.0, 4.0, 9.2, "FoundryBrick")
        b.box(sx - 2.9, sx + 2.9, H + 12.0, H + 12.8, 3.7, 9.5, "DarkSteel")
        b.box(sx - 2.8, sx + 2.8, H + 7.2, H + 8.2, 3.8, 9.4, "HazardYellow")
    obj = b.build(col)

    cb = HubBuilder("MT_Gemini_FoundryFurnace_Col")
    cb.box(-W - 0.8, W + 0.8, 0.0, H + 1.0, -D - 0.8, D + 0.8, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_Buildings"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_Landmarks_Batch9")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_starter_garage(col),
        build_contract_board_hub(col),
        build_foundry_furnace(col),
    ]

    print("\n=== MT_Gemini_Landmarks_Batch9_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Landmarks_Batch9.blend"))


if __name__ == "__main__":
    main()
