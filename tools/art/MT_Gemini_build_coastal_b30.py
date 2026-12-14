#!/usr/bin/env python3
"""Motor Tycoon — Batch 30 (Coastal, Dock & Marina Salvage Pack, Blender 5.3).

Builds 6 release-ready low-poly Lake Rust & Bogwater shoreline salvage models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_SunkenBoatHull      (Weathered red/white fiberglass hull tilted on shoreline w/ rusted outboard motor)
  2. MT_Gemini_BoatLaunchRamp      (Sloped concrete boat launch ramp flanked by twin timber dock fingers & bollards)
  3. MT_Gemini_RustyBuoyChannel    (Anchored red/white channel navigation buoy w/ steel lattice & solar amber beacon)
  4. MT_Gemini_BaitTackleShack     (Enterable weathered-wood lakeside bait & salvage shack w/ open doorway, awning & counter)
  5. MT_Gemini_DocksideWinchHoist  (Heavy steel lakeside boat-lifting davit crane w/ hand winch drum & hanging sling)
  6. MT_Gemini_DriftwoodSalvagePile (Tangled bleached driftwood logs, rusted ship anchor & washed-up shipping crate)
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
    "HullRed":        (0.74, 0.20, 0.18, 0.50, 0.16),
    "HullWhite":      (0.90, 0.89, 0.85, 0.54, 0.05),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.54, 0.58),
    "GalvSteel":      (0.64, 0.67, 0.71, 0.34, 0.84),
    "ChromeMetal":    (0.86, 0.88, 0.92, 0.16, 0.95),
    "RustMetal":      (0.54, 0.28, 0.16, 0.78, 0.38),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "TimberWood":     (0.50, 0.34, 0.20, 0.82, 0.00),
    "WeatheredWood":  (0.38, 0.33, 0.26, 0.86, 0.00),
    "DriftWood":      (0.62, 0.56, 0.46, 0.88, 0.00),
    "ShackBlue":      (0.24, 0.44, 0.58, 0.64, 0.10),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "WindowGlass":    (0.48, 0.72, 0.84, 0.14, 0.12),
    "AmberGlow":      (0.98, 0.76, 0.16, 0.14, 0.00),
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


class CoastalBuilder:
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


def build_sunken_boat_hull(col):
    b = CoastalBuilder("MT_Gemini_SunkenBoatHull")
    # Classic red-bottom / white-top runabout hull (7.6W x 15L) resting on shoreline
    b.box(-3.4, 3.4, 0.0, 1.35, -5.2, 6.2, "HullRed")
    b.box(-3.7, 3.7, 1.35, 2.75, -5.2, 6.2, "HullWhite")
    # Tapered bow nose (-Z)
    b.box(-2.4, 2.4, 0.15, 2.75, -7.2, -5.2, "HullWhite")
    b.box(-1.3, 1.3, 0.30, 2.65, -8.5, -7.2, "HullRed")
    # Open cockpit interior floor, weathered timber bench & cracked wrap windshield
    b.box(-2.9, 2.9, 1.35, 1.65, -2.5, 5.4, "WeatheredWood")
    b.box(-2.8, 2.8, 1.65, 2.35,  1.2, 2.6, "TimberWood")
    b.box(-3.2, 3.2, 2.75, 4.15, -3.2, -2.2, "WindowGlass")
    b.box(-3.3, 3.3, 4.05, 4.28, -3.25, -2.15, "ChromeMetal")
    # Rusted outboard motor bolted to transom (+Z)
    b.box(-0.75, 0.75, 1.85, 3.95, 6.1, 7.2, "RustMetal")
    b.box(-0.45, 0.45, 0.45, 1.95, 6.4, 7.0, "DarkSteel")
    obj = b.build(col)

    cb = CoastalBuilder("MT_Gemini_SunkenBoatHull_Col")
    cb.box(-3.7, 3.7, 0.0, 4.25, -8.5, 7.2, "DarkSteel")
    return obj, cb.build(col)


def build_boat_launch_ramp(col):
    b = CoastalBuilder("MT_Gemini_BoatLaunchRamp")
    # Sloped concrete launch ramp (14W x 20L, rises from y=0.1 at -Z water to y=2.6 at +Z road)
    b.wedge_z(-7.0, 7.0, 0.0, 0.15, 2.60, -10.0, 10.0, "ConcreteBase")
    # Textured traction grooves across ramp surface
    for rz in (-7.0, -3.5, 0.0, 3.5, 7.0):
        t = (rz + 10.0) / 20.0
        ry = 0.15 + t * 2.45
        b.box(-6.6, 6.6, ry, ry + 0.08, rz - 0.18, rz + 0.18, "DarkSteel")
    # Twin weathered timber dock fingers flanking the ramp (x=+-8.8)
    for sx in (-8.8, 8.8):
        b.box(sx - 1.8, sx + 1.8, 2.25, 2.65, -9.5, 9.5, "TimberWood")
        for pz in (-8.5, -2.8, 2.8, 8.5):
            b.cyl((sx, 1.65, pz), (0, 1, 0), 0.48, 0.46, 3.6, 8, "WeatheredWood")
            b.cyl((sx, 3.50, pz), (0, 1, 0), 0.50, 0.50, 0.18, 8, "RustMetal")
    obj = b.build(col)

    cb = CoastalBuilder("MT_Gemini_BoatLaunchRamp_Col")
    cb.wedge_z(-7.0, 7.0, 0.0, 0.15, 2.65, -10.0, 10.0, "DarkSteel")
    cb.box(-10.6, -7.0, 0.0, 2.65, -9.5, 9.5, "DarkSteel")
    cb.box(  7.0, 10.6, 0.0, 2.65, -9.5, 9.5, "DarkSteel")
    return obj, cb.build(col)


def build_rusty_buoy_channel(col):
    b = CoastalBuilder("MT_Gemini_RustyBuoyChannel")
    # Buoyant red/white steel float drum + rusted waterline band
    b.cyl((0.0, 1.25, 0.0), (0, 1, 0), 2.35, 2.25, 2.5, 14, "HullRed")
    b.cyl((0.0, 0.45, 0.0), (0, 1, 0), 2.42, 2.42, 0.75, 14, "RustMetal")
    b.cyl((0.0, 2.65, 0.0), (0, 1, 0), 2.15, 1.65, 0.45, 14, "HullWhite")
    # Steel lattice tower rising to y=8.5 + top solar amber navigation beacon
    for i in range(4):
        ang = math.radians(i * 90 + 45)
        lx, lz = math.cos(ang) * 1.15, math.sin(ang) * 1.15
        b.cyl((lx * 0.75, 5.4, lz * 0.75), (-lx * 0.12, 1.0, -lz * 0.12), 0.14, 0.10, 5.8, 6, "HullRed")
    b.cyl((0.0, 8.2, 0.0), (0, 1, 0), 1.15, 1.15, 0.32, 10, "DarkSteel")
    b.cyl((0.0, 8.8, 0.0), (0, 1, 0), 0.45, 0.40, 0.92, 10, "AmberGlow")
    obj = b.build(col)

    cb = CoastalBuilder("MT_Gemini_RustyBuoyChannel_Col")
    cb.box(-2.4, 2.4, 0.0, 9.3, -2.4, 2.4, "DarkSteel")
    return obj, cb.build(col)


def build_bait_tackle_shack(col):
    """Enterable rustic weathered-wood lakeside bait & salvage shack (18W x 13.5H x 16L) w/ open doorway & counter."""
    b = CoastalBuilder("MT_Gemini_BaitTackleShack")
    W, D, H, T, y_fl = 8.5, 7.2, 9.8, 0.8, 0.65
    # Raised timber pier deck & front porch
    b.box(-W - 0.8, W + 0.8, 0.0, y_fl, -D - 3.2, D + 0.6, "WeatheredWood")
    # Hollow weathered blue/wood walls
    b.box(-W, W, y_fl, H, D - T, D, "ShackBlue")
    b.box(-W, -W + T, y_fl, H, -D, D - T, "ShackBlue")
    b.box( W - T, W,  y_fl, H, -D, D - T, "ShackBlue")
    # Front wall (-D) with OPEN 5.2x8.2 doorway (x=-2.6..2.6) & tackle display window
    b.box(-W, W, 8.8, H, -D, -D + T, "ShackBlue")
    b.box(-W, -2.6, y_fl, 3.6, -D, -D + T, "ShackBlue")
    b.box( 2.6,  W, y_fl, 3.6, -D, -D + T, "ShackBlue")
    b.box(-W, -7.2, 3.6, 8.8, -D, -D + T, "ShackBlue")
    b.box( 7.2,  W, 3.6, 8.8, -D, -D + T, "ShackBlue")
    b.box(-3.4, -2.6, 3.6, 8.8, -D, -D + T, "ShackBlue")
    b.box( 2.6,  3.4, 3.6, 8.8, -D, -D + T, "ShackBlue")
    for wx0, wx1 in ((-7.2, -3.4), (3.4, 7.2)):
        b.box(wx0, wx1, 3.6, 8.2, -D + 0.25, -D + 0.55, "WindowGlass")
    # Pitched rusted corrugated metal roof + front porch awning & warm lantern
    b.sloped_x(-W - 0.8, 0.0, H - 0.2, H + 3.6, 0.55, -D - 3.4, D + 0.8, "RustMetal")
    b.sloped_x( 0.0, W + 0.8, H + 3.6, H - 0.2, 0.55, -D - 3.4, D + 0.8, "RustMetal")
    for px in (-W + 0.4, W - 0.4):
        b.box(px - 0.24, px + 0.24, y_fl, H - 0.4, -D - 3.0, -D - 2.5, "TimberWood")
    b.box(-1.6, 1.6, 8.6, 9.2, -D - 0.7, -D, "WarmLamp")
    # Interior bait counter & hanging lamp
    b.box(-5.5, 5.5, y_fl, 3.6, 2.4, 4.4, "TimberWood")
    b.box(-2.2, 2.2, H - 0.4, H, -1.0, 1.0, "WarmLamp")
    obj = b.build(col)

    # Hollow walkable collision proxy
    cb = CoastalBuilder("MT_Gemini_BaitTackleShack_Col")
    cb.box(-W - 0.8, W + 0.8, 0.0, y_fl, -D - 3.2, D + 0.6, "DarkSteel")
    cb.box(-W, W, y_fl, H, D - T, D, "DarkSteel")
    cb.box(-W, -W + T, y_fl, H, -D, D - T, "DarkSteel")
    cb.box( W - T, W,  y_fl, H, -D, D - T, "DarkSteel")
    cb.box(-W, -2.6, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box( 2.6,  W, y_fl, H, -D, -D + T, "DarkSteel")
    cb.box(-2.6, 2.6, 8.8, H, -D, -D + T, "DarkSteel")
    cb.box(-W - 0.8, W + 0.8, H - 0.2, H + 3.6, -D - 3.4, D + 0.8, "DarkSteel")
    cb.box(-5.5, 5.5, y_fl, 3.6, 2.4, 4.4, "DarkSteel")
    return obj, cb.build(col)


def build_dockside_winch_hoist(col):
    b = CoastalBuilder("MT_Gemini_DocksideWinchHoist")
    # Heavy bolted steel base plate & curved galvanized boat-davit crane mast
    b.box(-1.6, 1.6, 0.0, 0.45, -1.6, 1.6, "ConcreteBase")
    b.cyl((0.0, 4.6, 0.0), (0, 1, 0), 0.52, 0.44, 8.4, 10, "GalvSteel")
    # Angled overhead davit boom extending out over water (-Z)
    b.cyl((0.0, 9.6, -2.6), (0, 0.48, -0.88), 0.36, 0.28, 6.2, 8, "GalvSteel")
    # Side-mounted yellow hand winch drum & crank
    b.box(-1.1, 1.1, 3.2, 4.6, 0.3, 1.5, "HazardYellow")
    b.cyl((0.0, 3.9, 1.1), (1, 0, 0), 0.55, 0.55, 1.4, 10, "DarkSteel")
    # Hanging hoist cable & heavy red lifting hook
    b.cyl((0.0, 7.6, -5.2), (0, 1, 0), 0.09, 0.09, 6.4, 8, "DarkSteel")
    b.box(-0.35, 0.35, 4.0, 4.6, -5.55, -4.85, "HullRed")
    obj = b.build(col)

    cb = CoastalBuilder("MT_Gemini_DocksideWinchHoist_Col")
    cb.box(-1.6, 1.6, 0.0, 11.2, -5.6, 1.6, "DarkSteel")
    return obj, cb.build(col)


def build_driftwood_salvage_pile(col):
    b = CoastalBuilder("MT_Gemini_DriftwoodSalvagePile")
    # Tangled bleached driftwood logs on shoreline
    b.cyl((0.0, 0.62, 0.0), (0.94, 0.0, 0.34), 0.62, 0.45, 9.4, 8, "DriftWood")
    b.cyl((-1.2, 1.25, 0.8), (0.72, 0.22, -0.66), 0.48, 0.32, 7.2, 8, "DriftWood")
    b.cyl(( 1.6, 0.55, -1.1), (-0.65, 0.0, 0.76), 0.44, 0.35, 6.4, 8, "WeatheredWood")
    # Washed-up wooden shipping crate & rusted ship anchor
    b.box(1.4, 4.0, 0.0, 2.4, 0.4, 2.8, "TimberWood")
    b.box(1.3, 4.1, 0.1, 0.35, 0.3, 2.9, "WeatheredWood")
    b.box(1.3, 4.1, 2.1, 2.45, 0.3, 2.9, "WeatheredWood")
    b.cyl((-2.6, 1.4, -1.6), (0.35, 0.90, -0.25), 0.18, 0.16, 3.2, 8, "RustMetal")
    b.box(-3.6, -1.6, 0.2, 0.65, -2.0, -1.4, "RustMetal")
    obj = b.build(col)

    cb = CoastalBuilder("MT_Gemini_DriftwoodSalvagePile_Col")
    cb.box(-4.6, 4.6, 0.0, 2.6, -3.2, 3.2, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_CoastalMarina"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_CoastalMarina_Batch30")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_sunken_boat_hull(col),
        build_boat_launch_ramp(col),
        build_rusty_buoy_channel(col),
        build_bait_tackle_shack(col),
        build_dockside_winch_hoist(col),
        build_driftwood_salvage_pile(col),
    ]

    print("\n=== MT_Gemini_CoastalMarina_Batch30_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_CoastalMarina_Batch30.blend"))


if __name__ == "__main__":
    main()
