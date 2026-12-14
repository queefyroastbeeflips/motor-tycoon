#!/usr/bin/env python3
"""Motor Tycoon — Batch 27 (Auction House, Showroom & Dealership Display Pack, Blender 5.3).

Builds 6 sleek low-poly dealership, auction & player showroom models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_CarShowroomTurntable  (18-stud illuminated circular showroom vehicle turntable w/ chrome rim & amber LED ring)
  2. MT_Gemini_AuctioneerPodium      (Walnut & brass auctioneer block w/ gavel, microphone, glowing bid screen & desk lamp)
  3. MT_Gemini_DealershipFlagCluster (3 tall windswept dealership feather flags in amber, red & blue on weighted bases)
  4. MT_Gemini_VelvetRopeStanchions  (Polished chrome showroom stanchion posts w/ draped crimson velvet barrier ropes)
  5. MT_Gemini_VehicleSpecEasel      (Angled chrome & dark-steel dealership spec stand w/ glowing stat plaque)
  6. MT_Gemini_ShowroomTrophyCase    (Glass-fronted walnut & steel collector cabinet holding golden cups & awards)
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
    "DarkSteel":      (0.14, 0.15, 0.19, 0.48, 0.62),
    "ShowroomFloor":  (0.20, 0.22, 0.26, 0.28, 0.18),
    "ChromeMetal":    (0.88, 0.90, 0.94, 0.14, 0.96),
    "CollectorGold":  (0.95, 0.76, 0.20, 0.22, 0.90),
    "WalnutWood":     (0.36, 0.22, 0.13, 0.72, 0.00),
    "VelvetRed":      (0.68, 0.12, 0.14, 0.84, 0.00),
    "FlagAmber":      (0.95, 0.72, 0.14, 0.78, 0.00),
    "FlagBlue":       (0.18, 0.44, 0.76, 0.78, 0.00),
    "WindowGlass":    (0.52, 0.74, 0.86, 0.12, 0.12),
    "AmberGlow":      (0.98, 0.76, 0.16, 0.14, 0.00),
    "CyanGlow":       (0.18, 0.88, 0.96, 0.14, 0.00),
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


class ShowroomBuilder:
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


def build_car_showroom_turntable(col):
    b = ShowroomBuilder("MT_Gemini_CarShowroomTurntable")
    # 18-stud diameter low-profile beveled showroom car turntable with chrome & glowing amber LED ring
    b.cyl((0.0, 0.25, 0.0), (0, 1, 0), 9.4, 8.8, 0.50, 20, "DarkSteel")
    b.cyl((0.0, 0.58, 0.0), (0, 1, 0), 8.6, 8.6, 0.22, 20, "AmberGlow")     # illuminated perimeter LED ring
    b.cyl((0.0, 0.72, 0.0), (0, 1, 0), 8.35, 8.35, 0.14, 20, "ShowroomFloor")
    b.cyl((0.0, 0.79, 0.0), (0, 1, 0), 3.6, 3.6, 0.06, 16, "ChromeMetal")   # center emblem disc
    # 4 recessed floor accent uplight pods around outer bezel
    for i in range(4):
        ang = math.radians(i * 90 + 45)
        lx, lz = math.cos(ang) * 8.95, math.sin(ang) * 8.95
        b.cyl((lx, 0.65, lz), (0, 1, 0), 0.42, 0.36, 0.35, 8, "DarkSteel")
        b.cyl((lx, 0.85, lz), (0, 1, 0), 0.28, 0.28, 0.08, 8, "WarmLamp")
    obj = b.build(col)

    cb = ShowroomBuilder("MT_Gemini_CarShowroomTurntable_Col")
    cb.box(-9.0, 9.0, 0.0, 0.80, -9.0, 9.0, "DarkSteel")
    return obj, cb.build(col)


def build_auctioneer_podium(col):
    b = ShowroomBuilder("MT_Gemini_AuctioneerPodium")
    # Stepped dark-steel & walnut auctioneer lectern (4.2W x 4.8H x 3.0D)
    b.box(-2.1, 2.1, 0.0, 0.38, -1.5, 1.5, "DarkSteel")
    b.box(-1.85, 1.85, 0.38, 4.15, -1.15, 1.15, "WalnutWood")
    b.box(-1.95, 1.95, 3.85, 4.15, -1.25, 1.25, "CollectorGold")            # brass trim band
    b.sloped_z(-2.05, 2.05, 4.55, 4.15, 0.30, -1.35, 1.35, "WalnutWood")    # angled lectern desk
    # Front illuminated auction bid-ticker plaque (-Z)
    b.box(-1.45, 1.45, 1.65, 3.25, -1.26, -1.12, "DarkSteel")
    b.box(-1.25, 1.25, 1.85, 3.05, -1.32, -1.22, "AmberGlow")
    # Brass gooseneck microphone + wooden auctioneer gavel on desktop
    b.cyl((0.0, 4.95, -0.55), (0, 1, 0), 0.06, 0.06, 0.95, 8, "ChromeMetal")
    b.cyl((0.0, 5.45, -0.35), (0, 0, 1), 0.14, 0.12, 0.38, 8, "DarkSteel")
    b.cyl((1.15, 4.55, 0.15), (0, 0, 1), 0.10, 0.10, 0.95, 8, "WalnutWood")
    b.cyl((1.15, 4.65, -0.32), (1, 0, 0), 0.22, 0.22, 0.65, 8, "CollectorGold")
    obj = b.build(col)

    cb = ShowroomBuilder("MT_Gemini_AuctioneerPodium_Col")
    cb.box(-2.1, 2.1, 0.0, 5.5, -1.5, 1.5, "DarkSteel")
    return obj, cb.build(col)


def build_dealership_flag_cluster(col):
    b = ShowroomBuilder("MT_Gemini_DealershipFlagCluster")
    # 3 tall windswept dealership feather flags (Amber, Red, Blue) on heavy steel cross-bases
    specs = [
        (-3.4, 0.0, "FlagAmber", 13.5),
        ( 0.0, 0.4, "VelvetRed", 15.0),
        ( 3.4, 0.0, "FlagBlue",  13.5),
    ]
    for fx, fz, mk, fh in specs:
        b.box(fx - 0.85, fx + 0.85, 0.0, 0.28, fz - 0.85, fz + 0.85, "DarkSteel")
        b.cyl((fx, fh * 0.5, fz), (0, 1, 0), 0.10, 0.07, fh, 8, "ChromeMetal")
        b.box(fx + 0.06, fx + 2.15, 3.2, fh - 0.6, fz - 0.06, fz + 0.06, mk)
        b.box(fx + 0.06, fx + 1.55, fh - 0.6, fh + 0.2, fz - 0.06, fz + 0.06, mk)
    obj = b.build(col)

    cb = ShowroomBuilder("MT_Gemini_DealershipFlagCluster_Col")
    cb.box(-4.3, 5.6, 0.0, 15.2, -0.9, 1.3, "DarkSteel")
    return obj, cb.build(col)


def build_velvet_rope_stanchions(col):
    b = ShowroomBuilder("MT_Gemini_VelvetRopeStanchions")
    # 3 polished chrome/gold showroom stanchion posts connected by draped crimson velvet ropes (10W)
    for px in (-4.8, 0.0, 4.8):
        b.cyl((px, 0.16, 0.0), (0, 1, 0), 0.72, 0.58, 0.32, 12, "ChromeMetal")
        b.cyl((px, 1.85, 0.0), (0, 1, 0), 0.14, 0.14, 3.25, 10, "ChromeMetal")
        b.cyl((px, 3.65, 0.0), (0, 1, 0), 0.28, 0.28, 0.38, 10, "CollectorGold")
    # Draped velvet barrier ropes between posts (catenary-style 3-segment dips)
    for x0 in (-4.8, 0.0):
        b.cyl((x0 + 0.9, 2.95, 0.0), (0.92, -0.39, 0.0), 0.11, 0.11, 1.85, 8, "VelvetRed")
        b.cyl((x0 + 2.4, 2.62, 0.0), (1.00,  0.00, 0.0), 0.11, 0.11, 1.45, 8, "VelvetRed")
        b.cyl((x0 + 3.9, 2.95, 0.0), (0.92,  0.39, 0.0), 0.11, 0.11, 1.85, 8, "VelvetRed")
    obj = b.build(col)

    cb = ShowroomBuilder("MT_Gemini_VelvetRopeStanchions_Col")
    cb.box(-5.5, 5.5, 0.0, 3.85, -0.75, 0.75, "DarkSteel")
    return obj, cb.build(col)


def build_vehicle_spec_easel(col):
    b = ShowroomBuilder("MT_Gemini_VehicleSpecEasel")
    # Sleek dealership spec stand (2.8W x 4.6H x 2.0D) with glowing stat screen
    b.box(-1.1, 1.1, 0.0, 0.24, -0.85, 0.85, "DarkSteel")
    b.cyl((0.0, 1.95, 0.0), (0, 1, 0), 0.14, 0.12, 3.6, 8, "ChromeMetal")
    b.sloped_z(-1.45, 1.45, 4.45, 3.45, 0.24, -0.85, 0.85, "DarkSteel")
    b.sloped_z(-1.25, 1.25, 4.40, 3.55, 0.08, -0.72, 0.72, "CyanGlow")
    b.box(-1.50, 1.50, 4.38, 4.55, -0.92, -0.78, "CollectorGold")
    obj = b.build(col)

    cb = ShowroomBuilder("MT_Gemini_VehicleSpecEasel_Col")
    cb.box(-1.5, 1.5, 0.0, 4.55, -0.95, 0.95, "DarkSteel")
    return obj, cb.build(col)


def build_showroom_trophy_case(col):
    b = ShowroomBuilder("MT_Gemini_ShowroomTrophyCase")
    # Glass-fronted walnut & steel collector trophy cabinet (6.4W x 7.8H x 2.4D)
    W, D, H = 3.2, 1.2, 7.8
    b.box(-W, W, 0.0, 1.65, -D, D, "WalnutWood")                            # lower cabinet base
    b.box(-W, W, H - 0.55, H, -D, D, "WalnutWood")                          # top crown
    b.box(-W, W, 1.65, H - 0.55, D - 0.22, D, "WalnutWood")                 # back panel
    for cx in (-W, W - 0.24):
        for cz in (-D, D - 0.24):
            b.box(cx, cx + 0.24, 1.65, H - 0.55, cz, cz + 0.24, "DarkSteel")
    # Glass display doors & interior shelves
    b.box(-W + 0.24, W - 0.24, 1.75, H - 0.65, -D + 0.05, -D + 0.18, "WindowGlass")
    b.box(-W + 0.24, W - 0.24, 3.55, 3.70, -D + 0.20, D - 0.22, "WindowGlass")
    b.box(-W + 0.24, W - 0.24, 5.45, 5.60, -D + 0.20, D - 0.22, "WindowGlass")
    # Miniature golden trophies & collector cups inside
    for ty in (1.65, 3.70, 5.60):
        for tx in (-1.8, 0.0, 1.8):
            b.box(tx - 0.35, tx + 0.35, ty, ty + 0.32, -0.35, 0.35, "DarkSteel")
            b.cyl((tx, ty + 0.85, 0.0), (0, 1, 0), 0.18, 0.42, 0.95, 10, "CollectorGold")
    b.box(-2.4, 2.4, H - 0.72, H - 0.55, -0.4, 0.4, "WarmLamp")             # interior showcase downlight
    obj = b.build(col)

    cb = ShowroomBuilder("MT_Gemini_ShowroomTrophyCase_Col")
    cb.box(-W, W, 0.0, H, -D, D, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_ShowroomAuction"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_ShowroomAuction_Batch27")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_car_showroom_turntable(col),
        build_auctioneer_podium(col),
        build_dealership_flag_cluster(col),
        build_velvet_rope_stanchions(col),
        build_vehicle_spec_easel(col),
        build_showroom_trophy_case(col),
    ]

    print("\n=== MT_Gemini_ShowroomAuction_Batch27_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_ShowroomAuction_Batch27.blend"))


if __name__ == "__main__":
    main()
