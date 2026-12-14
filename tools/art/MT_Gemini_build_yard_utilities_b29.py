#!/usr/bin/env python3
"""Motor Tycoon — Batch 29 (Industrial Yard Utilities & Workshop Details Pack, Blender 5.3).

Builds 6 release-ready low-poly industrial yard & garage utility models (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_ScrapBalerMachine     (Heavy industrial hydraulic scrap baling press w/ yellow hopper, ram & control pedestal)
  2. MT_Gemini_OverheadShopHeater    (Suspended ceiling-mount industrial garage space heater w/ louvers & glowing coil)
  3. MT_Gemini_OilWasteTank          (Double-walled steel used-oil recovery tank w/ top funnel grate, gauge & spill bund)
  4. MT_Gemini_AirWaterTower         (Classic gas-station coin-op Air & Water service tower w/ coiled hoses & chrome dial)
  5. MT_Gemini_ToolPegboardWall      (Wall-mount perforated steel mechanic pegboard stocked w/ wrenches, hammers & tools)
  6. MT_Gemini_SecurityFloodlightPole (Tall 18-stud galvanized yard security pole w/ quad LED floodlights & CCTV dome)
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
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.12),
    "ShopRed":        (0.76, 0.18, 0.16, 0.42, 0.22),
    "ShopBlue":       (0.18, 0.42, 0.70, 0.44, 0.26),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "ScreenGlow":     (0.22, 0.88, 0.58, 0.16, 0.00),
    "AmberGlow":      (0.98, 0.76, 0.16, 0.14, 0.00),
    "HeaterGlow":     (0.98, 0.42, 0.14, 0.14, 0.00),
    "LedWhite":       (0.96, 0.98, 1.00, 0.12, 0.00),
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


class UtilityBuilder:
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


def build_scrap_baler_machine(col):
    b = UtilityBuilder("MT_Gemini_ScrapBalerMachine")
    # Heavy industrial hydraulic baling press (9.4W x 9.8H x 6.4D)
    b.box(-4.2, 4.2, 0.0, 0.75, -3.2, 3.2, "DarkSteel")
    b.box(-3.6, 2.2, 0.75, 5.4, -2.6, 2.6, "HazardYellow")                  # main compression chamber
    b.box(-3.2, 1.8, 1.25, 4.6, -2.72, -2.55, "DarkSteel")                  # front bale discharge door
    # Top flared loading hopper & twin vertical chrome hydraulic rams
    b.box(-3.8, 2.4, 5.4, 7.6, -2.8, 2.8, "SafetyOrange")
    for rx in (-2.0, 0.6):
        b.cyl((rx, 8.6, 0.0), (0, 1, 0), 0.42, 0.42, 2.4, 10, "DarkSteel")
        b.cyl((rx, 7.2, 0.0), (0, 1, 0), 0.22, 0.22, 1.6, 8, "ChromeMetal")
    # Side hydraulic power pack & glowing operator control console (+X)
    b.box(2.2, 4.6, 0.75, 4.2, -2.0, 2.0, "DarkSteel")
    b.box(2.8, 4.4, 4.2, 5.4, -1.6, -0.4, "ScreenGlow")
    b.cyl((4.2, 5.8, 1.2), (0, 1, 0), 0.34, 0.30, 0.75, 10, "AmberGlow")
    obj = b.build(col)

    cb = UtilityBuilder("MT_Gemini_ScrapBalerMachine_Col")
    cb.box(-4.2, 4.6, 0.0, 9.8, -3.2, 3.2, "DarkSteel")
    return obj, cb.build(col)


def build_overhead_shop_heater(col):
    b = UtilityBuilder("MT_Gemini_OverheadShopHeater")
    # Ground-referenced ceiling/wall-mount shop space heater (3.6W x 3.2H x 2.6D)
    b.box(-1.8, 1.8, 0.0, 2.4, -1.2, 1.2, "DarkSteel")
    b.box(-1.6, 1.6, 0.25, 2.15, -1.32, -1.15, "HeaterGlow")                # glowing heating element behind louvers
    for ly in (0.45, 0.90, 1.35, 1.80):
        b.box(-1.65, 1.65, ly - 0.06, ly + 0.06, -1.42, -1.22, "GalvSteel") # directional louvers
    # Rear exhaust fan housing (+Z) & twin top steel suspension struts
    b.cyl((0.0, 1.2, 1.35), (0, 0, 1), 0.95, 0.95, 0.45, 12, "GalvSteel")
    for hx in (-1.35, 1.35):
        b.box(hx - 0.12, hx + 0.12, 2.4, 3.35, -0.2, 0.2, "DarkSteel")
    obj = b.build(col)

    cb = UtilityBuilder("MT_Gemini_OverheadShopHeater_Col")
    cb.box(-1.8, 1.8, 0.0, 3.35, -1.42, 1.60, "DarkSteel")
    return obj, cb.build(col)


def build_oil_waste_tank(col):
    b = UtilityBuilder("MT_Gemini_OilWasteTank")
    # Yellow steel secondary spill-containment bund tray (5.6W x 4.4D)
    b.box(-2.8, 2.8, 0.0, 0.85, -2.2, 2.2, "HazardYellow")
    # Double-walled cylindrical dark-steel used-oil tank
    b.cyl((0.0, 3.45, 0.0), (0, 1, 0), 1.85, 1.85, 5.2, 14, "DarkSteel")
    b.cyl((0.0, 6.25, 0.0), (0, 1, 0), 1.92, 1.92, 0.35, 14, "SafetyOrange")
    # Top funnel drain grate, vent pipe & front sight-level gauge
    b.cyl((-0.8, 6.75, 0.0), (0, 1, 0), 0.72, 0.55, 0.65, 10, "GalvSteel")
    b.cyl(( 1.0, 7.25, 0.0), (0, 1, 0), 0.16, 0.16, 1.8, 8, "ChromeMetal")
    b.box(-0.35, 0.35, 2.0, 5.2, -1.98, -1.82, "GalvSteel")
    b.box(-0.18, 0.18, 2.2, 4.2, -2.04, -1.94, "AmberGlow")                 # oil level indicator
    obj = b.build(col)

    cb = UtilityBuilder("MT_Gemini_OilWasteTank_Col")
    cb.box(-2.8, 2.8, 0.0, 8.15, -2.2, 2.2, "DarkSteel")
    return obj, cb.build(col)


def build_air_water_tower(col):
    b = UtilityBuilder("MT_Gemini_AirWaterTower")
    # Concrete base pad & classic blue/chrome gas-station Air & Water service kiosk
    b.box(-1.5, 1.5, 0.0, 0.40, -1.3, 1.3, "ConcreteBase")
    b.box(-1.15, 1.15, 0.40, 5.65, -0.95, 0.95, "ShopBlue")
    b.box(-1.22, 1.22, 5.55, 5.95, -1.02, 1.02, "ChromeMetal")
    # Front pressure dial bezel, coin slot & glowing PSI readout (-Z)
    b.cyl((0.0, 4.45, -1.02), (0, 0, 1), 0.62, 0.62, 0.22, 12, "ChromeMetal")
    b.cyl((0.0, 4.45, -1.14), (0, 0, 1), 0.48, 0.48, 0.06, 12, "ScreenGlow")
    b.box(-0.45, 0.45, 2.45, 3.35, -1.05, -0.92, "DarkSteel")
    # Twin side coiled air (yellow) & water (rubber) hoses
    for hy in (2.2, 2.7, 3.2, 3.7):
        b.cyl((-1.32, hy, 0.0), (1, 0, 0), 0.62, 0.62, 0.16, 12, "HazardYellow")
        b.cyl(( 1.32, hy, 0.0), (1, 0, 0), 0.62, 0.62, 0.16, 12, "DarkRubber")
    obj = b.build(col)

    cb = UtilityBuilder("MT_Gemini_AirWaterTower_Col")
    cb.box(-1.6, 1.6, 0.0, 5.95, -1.3, 1.3, "DarkSteel")
    return obj, cb.build(col)


def build_tool_pegboard_wall(col):
    b = UtilityBuilder("MT_Gemini_ToolPegboardWall")
    # Wall-mount perforated steel pegboard panel (7.6W x 4.6H, bottom at y=0) stocked with shop tools
    b.box(-3.8, 3.8, 0.0, 4.6, -0.15, 0.20, "DarkSteel")
    b.box(-3.6, 3.6, 0.20, 4.4, -0.22, -0.10, "GalvSteel")
    # Row of 5 graduated chrome open-end wrenches (left side)
    for idx, (wx, wh) in enumerate(((-3.0, 2.2), (-2.4, 1.9), (-1.8, 1.6), (-1.2, 1.3), (-0.6, 1.0))):
        b.box(wx - 0.12, wx + 0.12, 2.0, 2.0 + wh, -0.34, -0.20, "ChromeMetal")
        b.cyl((wx, 2.0 + wh, -0.27), (0, 0, 1), 0.24, 0.24, 0.14, 8, "ChromeMetal")
    # Red-handled screwdrivers & rubber mallet (right side)
    for sx in (0.6, 1.3, 2.0, 2.7):
        b.box(sx - 0.12, sx + 0.12, 3.0, 4.0, -0.36, -0.20, "ShopRed")
        b.box(sx - 0.05, sx + 0.05, 1.8, 3.0, -0.32, -0.22, "ChromeMetal")
    # Lower magnetic parts tray along bottom edge
    b.box(-3.4, 3.4, 0.35, 0.85, -0.85, -0.15, "ShopRed")
    obj = b.build(col)

    cb = UtilityBuilder("MT_Gemini_ToolPegboardWall_Col")
    cb.box(-3.8, 3.8, 0.0, 4.6, -0.85, 0.25, "DarkSteel")
    return obj, cb.build(col)


def build_security_floodlight_pole(col):
    b = UtilityBuilder("MT_Gemini_SecurityFloodlightPole")
    # Tall 18-stud galvanized yard security floodlight pole w/ quad LED heads & CCTV dome
    b.cyl((0.0, 0.85, 0.0), (0, 1, 0), 1.05, 0.88, 1.7, 8, "ConcreteBase")
    b.cyl((0.0, 9.6, 0.0), (0, 1, 0), 0.38, 0.24, 16.4, 8, "GalvSteel")
    # Top steel crossbar & 4 high-output LED yard floodlights
    b.box(-3.2, 3.2, 17.5, 17.95, -0.28, 0.28, "DarkSteel")
    for fx in (-2.6, -0.9, 0.9, 2.6):
        b.box(fx - 0.55, fx + 0.55, 17.95, 18.85, -0.55, 0.35, "DarkSteel")
        b.box(fx - 0.45, fx + 0.45, 18.05, 18.75, -0.64, -0.50, "LedWhite")
    # Mid-height CCTV security camera dome & junction box
    b.box(-0.55, 0.55, 12.2, 13.6, -0.55, 0.55, "DarkSteel")
    b.cyl((0.0, 12.6, -0.95), (0, 0, 1), 0.38, 0.38, 0.72, 10, "ChromeMetal")
    b.cyl((0.0, 12.6, -1.32), (0, 0, 1), 0.22, 0.22, 0.08, 8, "AmberGlow")
    obj = b.build(col)

    cb = UtilityBuilder("MT_Gemini_SecurityFloodlightPole_Col")
    cb.box(-1.05, 1.05, 0.0, 18.85, -1.05, 1.05, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_YardUtilities"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_YardUtilities_Batch29")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_scrap_baler_machine(col),
        build_overhead_shop_heater(col),
        build_oil_waste_tank(col),
        build_air_water_tower(col),
        build_tool_pegboard_wall(col),
        build_security_floodlight_pole(col),
    ]

    print("\n=== MT_Gemini_YardUtilities_Batch29_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_YardUtilities_Batch29.blend"))


if __name__ == "__main__":
    main()
