#!/usr/bin/env python3
"""Motor Tycoon — Batch 9 (World Street & Yard Environment Props Pack, Blender 5.3).

Builds 6 release-ready low-poly world-dressing props (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_StreetLamp        (Industrial gooseneck streetlamp w/ concrete base & warm lamp)
  2. MT_Gemini_RoadsideBillboard (Highway steel-truss billboard w/ catwalk, rail & 3 floodlights)
  3. MT_Gemini_ScrapCarStack     (3-high crushed flattened car stack for scrapyards & Ironworks)
  4. MT_Gemini_OilDrumPallet     (Timber shipping pallet w/ 4 ribbed 55-gal drums & yellow strap)
  5. MT_Gemini_TireStack         (Stacked chunky off-road tires w/ steel rims & leaning spare)
  6. MT_Gemini_Dumpster          (Commercial front-load dumpster w/ twin lids & forklift pockets)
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
    "BareMetal":      (0.64, 0.67, 0.71, 0.32, 0.84),
    "ConcreteBase":   (0.56, 0.56, 0.54, 0.84, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.60, 0.15, 0.00),
    "SignBoard":      (0.16, 0.18, 0.22, 0.58, 0.20),
    "HazardYellow":   (0.92, 0.74, 0.16, 0.46, 0.12),
    "SafetyOrange":   (0.86, 0.40, 0.12, 0.46, 0.14),
    "RustRed":        (0.58, 0.23, 0.18, 0.72, 0.25),
    "FadedBlue":      (0.26, 0.40, 0.54, 0.68, 0.22),
    "WeatheredOlive": (0.36, 0.40, 0.24, 0.72, 0.20),
    "DumpsterTeal":   (0.17, 0.42, 0.36, 0.58, 0.22),
    "PalletWood":     (0.60, 0.45, 0.28, 0.82, 0.00),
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


class EnvBuilder:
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


def build_street_lamp(col):
    b = EnvBuilder("MT_Gemini_StreetLamp")
    # Tapered octagonal concrete bollard base + steel anchor flange
    b.cyl((0.0, 0.9, 0.0), (0, 1, 0), 0.85, 0.70, 1.8, 8, "ConcreteBase")
    b.cyl((0.0, 1.88, 0.0), (0, 1, 0), 0.56, 0.56, 0.16, 8, "DarkSteel")
    # Main tapered steel lamp post (y=1.9..18.4) + junction box + caution collar
    b.cyl((0.0, 10.15, 0.0), (0, 1, 0), 0.34, 0.22, 16.5, 8, "DarkSteel")
    b.cyl((0.0, 2.5, 0.0), (0, 1, 0), 0.36, 0.36, 0.45, 8, "HazardYellow")
    b.box(-0.34, 0.34, 5.0, 6.2, 0.18, 0.52, "DarkSteel")
    # Gooseneck bracket extending toward road (-Z) + angled support strut
    b.cyl((0.0, 18.6, -1.6), (0, 0.18, -1), 0.14, 0.12, 3.6, 8, "DarkSteel")
    b.cyl((0.0, 17.5, -1.0), (0, 0.65, -1), 0.08, 0.08, 2.5, 8, "DarkSteel")
    # Hooded cobra-head luminaire + glowing warm lamp lens
    b.box(-0.72, 0.72, 18.75, 19.35, -4.4, -2.6, "DarkSteel")
    b.box(-0.56, 0.56, 18.52, 18.78, -4.2, -2.8, "WarmLamp")
    obj = b.build(col)

    cb = EnvBuilder("MT_Gemini_StreetLamp_Col")
    cb.box(-0.85, 0.85, 0.0, 19.35, -0.85, 0.85, "DarkSteel")
    return obj, cb.build(col)


def build_roadside_billboard(col):
    b = EnvBuilder("MT_Gemini_RoadsideBillboard")
    # Twin concrete footings + heavy H-beam steel support towers (x=-8.5, +8.5)
    for sx in (-8.5, 8.5):
        b.box(sx - 1.4, sx + 1.4, 0.0, 1.6, -1.6, 1.6, "ConcreteBase")
        b.box(sx - 0.65, sx + 0.65, 1.6, 19.5, -0.75, 0.75, "DarkSteel")
        b.box(sx - 0.75, sx + 0.75, 1.6, 2.6, -0.85, 0.85, "HazardYellow")
    # Horizontal steel girder crossbeams
    for gy in (5.5, 10.0, 19.2):
        b.box(-9.2, 9.2, gy - 0.35, gy + 0.35, -0.45, 0.45, "DarkSteel")
    # Large framed blank signboard (26 wide x 10 tall, y=10.5..20.5, facing -Z)
    b.box(-13.0, 13.0, 10.5, 20.5, -1.3, -0.5, "SignBoard")
    b.box(-13.3, 13.3, 10.2, 10.6, -1.5, -0.4, "DarkSteel")
    b.box(-13.3, 13.3, 20.4, 20.8, -1.5, -0.4, "DarkSteel")
    b.box(-13.3, -12.9, 10.2, 20.8, -1.5, -0.4, "DarkSteel")
    b.box( 12.9,  13.3, 10.2, 20.8, -1.5, -0.4, "DarkSteel")
    # Maintenance catwalk deck + yellow safety railing in front of board (-Z)
    b.box(-12.6, 12.6, 9.8, 10.2, -3.4, -1.2, "BareMetal")
    b.box(-12.6, 12.6, 12.2, 12.45, -3.4, -3.15, "HazardYellow")
    for rx in (-12.4, -6.2, 0.0, 6.2, 12.4):
        b.box(rx - 0.12, rx + 0.12, 10.2, 12.4, -3.4, -3.15, "HazardYellow")
    # 3 overhead floodlight arms & warm glow lamps
    for lx in (-8.0, 0.0, 8.0):
        b.box(lx - 0.16, lx + 0.16, 20.5, 20.9, -4.4, -0.8, "DarkSteel")
        b.box(lx - 1.1, lx + 1.1, 20.1, 20.6, -4.6, -3.4, "DarkSteel")
        b.box(lx - 0.9, lx + 0.9, 19.95, 20.15, -4.4, -3.6, "WarmLamp")
    obj = b.build(col)

    cb = EnvBuilder("MT_Gemini_RoadsideBillboard_Col")
    for sx in (-8.5, 8.5):
        cb.box(sx - 1.4, sx + 1.4, 0.0, 10.5, -1.6, 1.6, "DarkSteel")
    cb.box(-13.3, 13.3, 10.0, 20.9, -3.5, 0.8, "DarkSteel")
    return obj, cb.build(col)


def build_scrap_car_stack(col):
    """3-high crushed flattened car stack for scrapyards and Ironworks."""
    b = EnvBuilder("MT_Gemini_ScrapCarStack")
    layers = [
        (0.0,  "RustRed",        0.0,  0.0),
        (2.45, "FadedBlue",      0.35, -0.25),
        (4.90, "WeatheredOlive", -0.30, 0.20),
    ]
    for y0, body_mat, ox, oz in layers:
        # Crushed dark chassis frame & bent bumpers
        b.box(-4.2 + ox, 4.2 + ox, y0, y0 + 0.55, -6.2 + oz, 6.2 + oz, "DarkSteel")
        b.box(-4.4 + ox, 4.4 + ox, y0 + 0.15, y0 + 0.75, -6.6 + oz, -6.1 + oz, "BareMetal")
        b.box(-4.4 + ox, 4.4 + ox, y0 + 0.15, y0 + 0.75,  6.1 + oz,  6.6 + oz, "BareMetal")
        # Flattened lower body pan
        b.box(-4.5 + ox, 4.5 + ox, y0 + 0.55, y0 + 1.65, -6.1 + oz, 6.1 + oz, body_mat)
        # Pancaked cabin roof & shattered dark window strip
        b.box(-3.9 + ox, 3.9 + ox, y0 + 1.65, y0 + 2.05, -2.8 + oz, 3.0 + oz, "DarkSteel")
        b.box(-4.1 + ox, 4.1 + ox, y0 + 2.05, y0 + 2.45, -2.5 + oz, 2.7 + oz, body_mat)
        # Crushed protruding rubber tires
        for wx in (-4.45 + ox, 4.45 + ox):
            for wz in (-4.0 + oz, 4.0 + oz):
                b.box(wx - 0.35, wx + 0.35, y0 + 0.15, y0 + 1.15, wz - 0.9, wz + 0.9, "DarkRubber")
    obj = b.build(col)

    cb = EnvBuilder("MT_Gemini_ScrapCarStack_Col")
    cb.box(-4.9, 4.9, 0.0, 7.4, -6.7, 6.7, "DarkSteel")
    return obj, cb.build(col)


def build_oil_drum_pallet(col):
    b = EnvBuilder("MT_Gemini_OilDrumPallet")
    # Slatted timber shipping pallet (5.2 x 0.55 x 5.2)
    for sx in (-2.2, 0.0, 2.2):
        b.box(sx - 0.28, sx + 0.28, 0.0, 0.38, -2.5, 2.5, "PalletWood")
    for sz in (-2.1, -1.05, 0.0, 1.05, 2.1):
        b.box(-2.55, 2.55, 0.38, 0.55, sz - 0.38, sz + 0.38, "PalletWood")
    # 4 ribbed 55-gallon steel drums
    drums = [
        (-1.18, -1.18, "SafetyOrange"),
        ( 1.18, -1.18, "DumpsterTeal"),
        (-1.18,  1.18, "RustRed"),
        ( 1.18,  1.18, "DarkSteel"),
    ]
    for dx, dz, mat in drums:
        b.cyl((dx, 2.45, dz), (0, 1, 0), 1.02, 1.02, 3.8, 12, mat)
        for ry in (1.45, 2.45, 3.45):
            b.cyl((dx, ry, dz), (0, 1, 0), 1.08, 1.08, 0.14, 12, "DarkSteel")
        # Top lip & twin bung caps
        b.cyl((dx, 4.38, dz), (0, 1, 0), 1.06, 1.06, 0.08, 12, "BareMetal")
        b.cyl((dx - 0.42, 4.44, dz - 0.25), (0, 1, 0), 0.14, 0.14, 0.12, 8, "BareMetal")
        b.cyl((dx + 0.38, 4.44, dz + 0.30), (0, 1, 0), 0.10, 0.10, 0.12, 8, "BareMetal")
    # Yellow nylon retention strap wrapping all 4 drums
    b.box(-2.30, 2.30, 2.75, 2.95, -2.30, -2.20, "HazardYellow")
    b.box(-2.30, 2.30, 2.75, 2.95,  2.20,  2.30, "HazardYellow")
    b.box(-2.30, -2.20, 2.75, 2.95, -2.20, 2.20, "HazardYellow")
    b.box( 2.20,  2.30, 2.75, 2.95, -2.20, 2.20, "HazardYellow")
    obj = b.build(col)

    cb = EnvBuilder("MT_Gemini_OilDrumPallet_Col")
    cb.box(-2.55, 2.55, 0.0, 4.45, -2.55, 2.55, "DarkSteel")
    return obj, cb.build(col)


def build_tire_stack(col):
    b = EnvBuilder("MT_Gemini_TireStack")
    # 4 stacked chunky off-road tires with slight natural offsets & steel hubs
    offsets = [(0.0, 0.0), (0.12, -0.08), (-0.10, 0.12), (0.06, 0.04)]
    for idx, (ox, oz) in enumerate(offsets):
        y_mid = 0.52 + idx * 1.04
        b.cyl((ox, y_mid, oz), (0, 1, 0), 1.48, 1.48, 0.98, 14, "DarkRubber")
        b.cyl((ox, y_mid, oz), (0, 1, 0), 0.78, 0.78, 1.02, 10, "DarkSteel")
        b.cyl((ox, y_mid, oz), (0, 1, 0), 0.45, 0.45, 1.06, 8, "BareMetal")
    # Leaning spare tire against the +X side
    b.cyl((1.95, 1.38, -0.45), (0.94, 0.34, 0.0), 1.42, 1.42, 0.94, 14, "DarkRubber")
    b.cyl((1.95, 1.38, -0.45), (0.94, 0.34, 0.0), 0.72, 0.72, 0.98, 10, "BareMetal")
    obj = b.build(col)

    cb = EnvBuilder("MT_Gemini_TireStack_Col")
    cb.box(-1.6, 2.5, 0.0, 4.2, -1.9, 1.6, "DarkSteel")
    return obj, cb.build(col)


def build_dumpster(col):
    b = EnvBuilder("MT_Gemini_Dumpster")
    W, D, H = 3.8, 2.7, 4.6
    # Bottom steel runners
    for sx in (-2.9, 0.0, 2.9):
        b.box(sx - 0.35, sx + 0.35, 0.0, 0.35, -D + 0.1, D - 0.1, "DarkSteel")
    # Main heavy steel bin body
    b.box(-W, W, 0.35, H, -D, D, "DumpsterTeal")
    # Vertical structural corner & side reinforcement ribs
    for rx in (-W, -1.4, 1.4, W - 0.25):
        b.box(rx - 0.08, rx + 0.32, 0.35, H + 0.1, -D - 0.14, -D, "DumpsterTeal")
        b.box(rx - 0.08, rx + 0.32, 0.35, H + 0.1,  D, D + 0.14, "DumpsterTeal")
    # Side forklift tine pockets (both X sides)
    for sx in (-W - 0.45, W):
        b.box(sx, sx + 0.45, 1.5, 2.7, -2.0, 2.0, "DarkSteel")
        b.box(sx - 0.04, sx + 0.49, 1.4, 1.55, -2.05, 2.05, "HazardYellow")
    # Top rolled steel rim & front caution stripe
    b.box(-W - 0.18, W + 0.18, H, H + 0.3, -D - 0.18, D + 0.18, "DarkSteel")
    b.box(-W + 0.2, W - 0.2, 0.85, 1.35, -D - 0.16, -D, "HazardYellow")
    # Sloped twin black plastic lids on top
    b.sloped_z(-W + 0.15, -0.08, H + 0.45, H + 1.05, 0.28, -D - 0.05, D + 0.05, "DarkRubber")
    b.sloped_z( 0.08,  W - 0.15, H + 0.45, H + 1.05, 0.28, -D - 0.05, D + 0.05, "DarkRubber")
    # Rear lid hinge bar
    b.cyl((0.0, H + 1.0, D + 0.12), (1, 0, 0), 0.14, 0.14, W * 1.95, 8, "BareMetal")
    obj = b.build(col)

    cb = EnvBuilder("MT_Gemini_Dumpster_Col")
    cb.box(-W - 0.45, W + 0.45, 0.0, H + 1.05, -D - 0.18, D + 0.18, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_Environment"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_Environment_Batch9")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_street_lamp(col),
        build_roadside_billboard(col),
        build_scrap_car_stack(col),
        build_oil_drum_pallet(col),
        build_tire_stack(col),
        build_dumpster(col),
    ]

    print("\n=== MT_Gemini_Environment_Batch9_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_Environment_Batch9.blend"))


if __name__ == "__main__":
    main()
