#!/usr/bin/env python3
"""Motor Tycoon — Batch 17 (Interior Furniture & Workshop Detail Pack, Blender 5.3).

Builds 6 release-ready low-poly interior set-dressing props (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_MechanicToolChest   (Rolling red/black multi-drawer mechanic cabinet w/ casters, chrome pulls & top tray)
  2. MT_Gemini_AirCompressor       (Vertical shop air compressor tank w/ electric motor, gauges & coiled yellow hose)
  3. MT_Gemini_WeldingGasCart      (2-wheel steel cylinder dolly w/ green oxygen & red acetylene tanks, regulators & chain)
  4. MT_Gemini_PartsShelvingRack   (Heavy steel workshop shelving stocked w/ oil jugs, car batteries & spare rotors)
  5. MT_Gemini_ShopCheckoutCounter (L-shaped timber/steel retail counter w/ glowing POS terminal & glass display case)
  6. MT_Gemini_WaitingRoomBench    (Steel-framed garage waiting bench w/ dark vinyl cushions & side coffee table)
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
    "ToolRed":        (0.76, 0.16, 0.15, 0.42, 0.22),
    "CompressorBlue": (0.18, 0.42, 0.68, 0.44, 0.28),
    "OxygenGreen":    (0.18, 0.52, 0.30, 0.48, 0.22),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.54, 0.58),
    "BareMetal":      (0.66, 0.69, 0.73, 0.30, 0.86),
    "ChromeMetal":    (0.86, 0.88, 0.92, 0.16, 0.95),
    "BrassAccent":    (0.84, 0.68, 0.22, 0.32, 0.84),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.12),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "VinylCharcoal":  (0.20, 0.22, 0.26, 0.72, 0.00),
    "WarmWood":       (0.52, 0.35, 0.21, 0.78, 0.00),
    "LightWood":      (0.68, 0.52, 0.34, 0.76, 0.00),
    "WindowGlass":    (0.50, 0.72, 0.82, 0.14, 0.12),
    "ScreenGlow":     (0.22, 0.86, 0.60, 0.16, 0.00),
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


class WorkshopBuilder:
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


def build_mechanic_tool_chest(col):
    b = WorkshopBuilder("MT_Gemini_MechanicToolChest")
    # 4 heavy rubber caster wheels
    for cx in (-1.85, 1.85):
        for cz in (-0.95, 0.95):
            b.cyl((cx, 0.30, cz), (1, 0, 0), 0.30, 0.30, 0.24, 10, "DarkRubber")
            b.box(cx - 0.14, cx + 0.14, 0.30, 0.62, cz - 0.14, cz + 0.14, "DarkSteel")
    # Lower rolling cabinet body (4.4W x 3.0H x 2.4D) + rubber top mat
    b.box(-2.2, 2.2, 0.60, 3.65, -1.2, 1.2, "ToolRed")
    b.box(-2.25, 2.25, 3.65, 3.78, -1.25, 1.25, "DarkRubber")
    # 5 front drawers with gleaming chrome pulls (-Z face)
    for dy, dh in ((0.82, 0.62), (1.52, 0.52), (2.12, 0.44), (2.64, 0.40), (3.12, 0.38)):
        b.box(-1.95, 1.95, dy, dy + dh, -1.28, -1.18, "DarkSteel")
        b.box(-1.85, 1.85, dy + dh - 0.14, dy + dh - 0.04, -1.36, -1.26, "ChromeMetal")
    # Upper top chest box (slightly narrower) + hinged lid & side chrome push bar
    b.box(-1.95, 1.95, 3.78, 5.25, -1.05, 1.05, "ToolRed")
    b.box(-2.00, 2.00, 5.15, 5.45, -1.08, 1.08, "DarkSteel")
    for dy in (3.95, 4.42, 4.82):
        b.box(-1.72, 1.72, dy, dy + 0.30, -1.12, -1.04, "DarkSteel")
        b.box(-1.60, 1.60, dy + 0.18, dy + 0.26, -1.18, -1.10, "ChromeMetal")
    b.cyl((-2.52, 3.35, 0.0), (0, 0, 1), 0.10, 0.10, 1.95, 8, "ChromeMetal")
    for pz in (-0.85, 0.85):
        b.box(-2.52, -2.20, 3.25, 3.45, pz - 0.08, pz + 0.08, "DarkSteel")
    obj = b.build(col)

    cb = WorkshopBuilder("MT_Gemini_MechanicToolChest_Col")
    cb.box(-2.55, 2.25, 0.0, 5.45, -1.36, 1.25, "DarkSteel")
    return obj, cb.build(col)


def build_air_compressor(col):
    b = WorkshopBuilder("MT_Gemini_AirCompressor")
    # Heavy tripod steel base plate + rubber anti-vibration feet
    b.box(-1.45, 1.45, 0.0, 0.28, -1.45, 1.45, "DarkSteel")
    for fx in (-1.2, 1.2):
        for fz in (-1.2, 1.2):
            b.cyl((fx, 0.42, fz), (0, 1, 0), 0.22, 0.22, 0.32, 8, "DarkRubber")
    # Vertical cylindrical pressure tank (radius 1.15, height 4.2)
    b.cyl((0.0, 2.55, 0.0), (0, 1, 0), 1.15, 1.15, 4.1, 14, "CompressorBlue")
    b.cyl((0.0, 4.65, 0.0), (0, 1, 0), 1.12, 0.72, 0.36, 14, "CompressorBlue")
    # Top motor mounting saddle + electric motor + twin-V pump head + belt guard
    b.box(-1.25, 1.25, 4.78, 4.98, -0.95, 0.95, "DarkSteel")
    b.cyl((-0.55, 5.55, 0.0), (0, 0, 1), 0.48, 0.48, 1.25, 10, "DarkSteel")
    b.box( 0.25, 1.05, 4.98, 6.05, -0.55, 0.55, "BareMetal")
    b.box(-0.95, 1.05, 5.05, 5.95, 0.62, 0.96, "SafetyOrange")              # belt guard shroud
    # Brass pressure regulator manifold + twin dial gauges (-Z front)
    b.box(-0.55, 0.55, 3.65, 4.15, -1.42, -1.05, "BrassAccent")
    for gx in (-0.32, 0.32):
        b.cyl((gx, 4.28, -1.32), (0, 0, 1), 0.24, 0.24, 0.14, 10, "ChromeMetal")
    # Side coiled yellow air hose hanging on hook (+X)
    for hy in (2.2, 2.6, 3.0, 3.4):
        b.cyl((1.35, hy, 0.0), (1, 0, 0), 0.65, 0.65, 0.16, 12, "HazardYellow")
    obj = b.build(col)

    cb = WorkshopBuilder("MT_Gemini_AirCompressor_Col")
    cb.box(-1.45, 1.65, 0.0, 6.10, -1.45, 1.45, "DarkSteel")
    return obj, cb.build(col)


def build_welding_gas_cart(col):
    b = WorkshopBuilder("MT_Gemini_WeldingGasCart")
    # Steel base tray & rear rubber wheels
    b.box(-1.55, 1.55, 0.18, 0.38, -0.95, 0.95, "DarkSteel")
    b.cyl((0.0, 0.62, 0.95), (1, 0, 0), 0.10, 0.10, 3.6, 8, "BareMetal")
    for wx in (-1.72, 1.72):
        b.cyl((wx, 0.62, 0.95), (1, 0, 0), 0.62, 0.62, 0.28, 12, "DarkRubber")
        b.cyl((wx, 0.62, 0.95), (1, 0, 0), 0.24, 0.24, 0.32, 8, "BareMetal")
    # Rear tubular steel push frame & retention chain
    for fx in (-1.42, 1.42):
        b.box(fx - 0.10, fx + 0.10, 0.38, 4.65, 0.72, 0.92, "DarkSteel")
    b.box(-1.52, 1.52, 4.55, 4.75, 0.72, 1.25, "DarkSteel")
    b.box(-1.55, 1.55, 2.85, 3.05, -0.82, 0.85, "HazardYellow")             # safety retention bar
    # Tall green Oxygen cylinder (left) & shorter red Acetylene cylinder (right)
    b.cyl((-0.68, 2.85, 0.0), (0, 1, 0), 0.56, 0.56, 4.8, 12, "OxygenGreen")
    b.cyl((-0.68, 5.40, 0.0), (0, 1, 0), 0.55, 0.22, 0.45, 12, "OxygenGreen")
    b.cyl((-0.68, 5.75, 0.0), (0, 1, 0), 0.14, 0.14, 0.35, 8, "BrassAccent")
    b.cyl(( 0.68, 2.45, 0.0), (0, 1, 0), 0.60, 0.60, 4.0, 12, "ToolRed")
    b.cyl(( 0.68, 4.60, 0.0), (0, 1, 0), 0.58, 0.24, 0.42, 12, "ToolRed")
    b.cyl(( 0.68, 4.95, 0.0), (0, 1, 0), 0.14, 0.14, 0.35, 8, "BrassAccent")
    # Brass twin dial regulators on top
    b.cyl((-0.68, 5.75, -0.35), (0, 0, 1), 0.20, 0.20, 0.14, 10, "ChromeMetal")
    b.cyl(( 0.68, 4.95, -0.35), (0, 0, 1), 0.20, 0.20, 0.14, 10, "ChromeMetal")
    obj = b.build(col)

    cb = WorkshopBuilder("MT_Gemini_WeldingGasCart_Col")
    cb.box(-1.86, 1.86, 0.0, 5.95, -0.95, 1.25, "DarkSteel")
    return obj, cb.build(col)


def build_parts_shelving_rack(col):
    b = WorkshopBuilder("MT_Gemini_PartsShelvingRack")
    # 8.4W x 7.6H x 2.8D heavy industrial workshop rack with 4 stocked shelves
    W, D, H = 4.2, 1.4, 7.6
    for cx in (-W + 0.15, W - 0.15):
        for cz in (-D + 0.15, D - 0.15):
            b.box(cx - 0.15, cx + 0.15, 0.0, H, cz - 0.15, cz + 0.15, "DarkSteel")
    for sy in (0.65, 2.85, 5.05, 7.25):
        b.box(-W, W, sy - 0.14, sy + 0.14, -D, D, "SafetyOrange")
        b.box(-W + 0.15, W - 0.15, sy + 0.08, sy + 0.22, -D + 0.15, D - 0.15, "LightWood")
    # Bottom shelf: 2 car batteries + stacked brake rotors
    for bx in (-2.8, -1.0):
        b.box(bx - 0.65, bx + 0.65, 0.87, 1.95, -0.55, 0.55, "DarkRubber")
        b.box(bx - 0.55, bx + 0.55, 1.95, 2.08, -0.45, 0.45, "ToolRed")
    for ry in (1.02, 1.32, 1.62):
        b.cyl((2.2, ry, 0.0), (0, 1, 0), 0.72, 0.72, 0.24, 12, "BareMetal")
    # Mid shelf: Row of motor oil jugs (yellow, blue, orange)
    for ix, mk in ((-3.0, "HazardYellow"), (-2.0, "HazardYellow"), (-1.0, "CompressorBlue"),
                   ( 0.0, "CompressorBlue"), ( 1.0, "SafetyOrange"), ( 2.2, "ToolRed"), ( 3.1, "ToolRed")):
        b.box(ix - 0.34, ix + 0.34, 3.07, 4.25, -0.42, 0.42, mk)
        b.cyl((ix, 4.38, 0.0), (0, 1, 0), 0.12, 0.12, 0.22, 8, "DarkRubber")
    # Upper shelf: Parts storage bins
    for bx in (-2.6, 0.0, 2.6):
        b.box(bx - 1.05, bx + 1.05, 5.27, 6.45, -0.95, 0.95, "CompressorBlue")
        b.box(bx - 0.65, bx + 0.65, 5.85, 6.22, -1.02, -0.92, "LightWood")
    obj = b.build(col)

    cb = WorkshopBuilder("MT_Gemini_PartsShelvingRack_Col")
    cb.box(-W, W, 0.0, H, -D, D, "DarkSteel")
    return obj, cb.build(col)


def build_shop_checkout_counter(col):
    b = WorkshopBuilder("MT_Gemini_ShopCheckoutCounter")
    # L-shaped retail shop counter (10.4W x 3.8H x 5.8D) with glass display case & glowing POS terminal
    b.box(-5.2, 5.2, 0.0, 3.55, -1.4, 1.4, "WarmWood")                      # main front counter
    b.box(-5.4, 5.4, 3.55, 3.85, -1.65, 1.55, "LightWood")                  # counter worktop
    b.box(-5.4, 5.4, 0.0, 0.45, -1.52, -1.35, "DarkSteel")                  # kick plate
    # L-return wing on right (+X)
    b.box(2.6, 5.2, 0.0, 3.55, 1.4, 4.4, "WarmWood")
    b.box(2.4, 5.4, 3.55, 3.85, 1.4, 4.6, "LightWood")
    # Front inset glass display case on left half (x=-4.6..-0.6)
    b.box(-4.6, -0.6, 1.85, 3.55, -1.55, -0.85, "WindowGlass")
    b.box(-4.7, -0.5, 1.72, 1.88, -1.60, -0.80, "DarkSteel")
    # Glowing POS terminal & cash register drawer on right half
    b.box(0.6, 2.8, 3.85, 4.35, -0.55, 0.85, "DarkSteel")                   # register drawer
    b.box(0.85, 2.55, 4.35, 5.65, 0.15, 0.55, "DarkSteel")                  # POS monitor bezel
    b.box(1.02, 2.38, 4.52, 5.48, 0.05, 0.22, "ScreenGlow")                 # glowing POS screen
    b.box(3.4, 4.6, 3.85, 4.55, -0.45, 0.45, "SafetyOrange")                # shop catalog box
    obj = b.build(col)

    cb = WorkshopBuilder("MT_Gemini_ShopCheckoutCounter_Col")
    cb.box(-5.4, 5.4, 0.0, 3.85, -1.65, 1.55, "DarkSteel")
    cb.box( 2.4, 5.4, 0.0, 3.85,  1.40, 4.60, "DarkSteel")
    return obj, cb.build(col)


def build_waiting_room_bench(col):
    b = WorkshopBuilder("MT_Gemini_WaitingRoomBench")
    # Steel-framed 3-seat garage waiting bench + side table
    for lx in (-4.4, -0.4, 3.6):
        b.box(lx - 0.16, lx + 0.16, 0.0, 1.65, -1.15, 1.15, "DarkSteel")
    b.box(-4.6, 3.8, 1.45, 1.70, -0.95, 0.95, "DarkSteel")
    # 3 plush dark vinyl seat & backrest cushions
    for sx in (-3.2, -0.4, 2.4):
        b.box(sx - 1.18, sx + 1.18, 1.70, 2.15, -1.05, 0.95, "VinylCharcoal")
        b.box(sx - 1.18, sx + 1.18, 2.15, 3.65,  0.65, 1.15, "VinylCharcoal")
    # Chrome armrests
    for ax in (-4.52, 3.72):
        b.box(ax - 0.12, ax + 0.12, 1.65, 2.65, -0.95, 0.95, "ChromeMetal")
    # Attached timber magazine side table (+X)
    b.box(3.8, 5.8, 1.45, 1.78, -1.05, 1.05, "WarmWood")
    b.box(5.4, 5.72, 0.0, 1.45, -0.95, 0.95, "DarkSteel")
    b.box(4.2, 5.4, 1.78, 1.94, -0.65, 0.45, "HazardYellow")                # auto magazine
    obj = b.build(col)

    cb = WorkshopBuilder("MT_Gemini_WaitingRoomBench_Col")
    cb.box(-4.65, 5.8, 0.0, 3.65, -1.15, 1.15, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_InteriorWorkshop"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_InteriorWorkshop_Batch17")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_mechanic_tool_chest(col),
        build_air_compressor(col),
        build_welding_gas_cart(col),
        build_parts_shelving_rack(col),
        build_shop_checkout_counter(col),
        build_waiting_room_bench(col),
    ]

    print("\n=== MT_Gemini_InteriorWorkshop_Batch17_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_InteriorWorkshop_Batch17.blend"))


if __name__ == "__main__":
    main()
