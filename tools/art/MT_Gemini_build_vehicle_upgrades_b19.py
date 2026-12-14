#!/usr/bin/env python3
"""Motor Tycoon — Batch 19 (Custom Vehicle Accessories & Upgrades Pack, Blender 5.3).

Builds 6 modular low-poly truck & off-road upgrade accessories (1 unit = 1 stud, +Y up, -Z forward, pivot at mount center):
  1. MT_Gemini_HeavyBullBar        (Steel push bumper w/ vertical grille guards, red tow shackles & dual LED fog lamps)
  2. MT_Gemini_RoofLightBar        (Low-profile steel roof bar w/ 6 bright LED flood pods & twin amber corner strobes)
  3. MT_Gemini_WinchBumper         (Reinforced off-road steel front bumper w/ recessed roller fairlead, D-rings & skid plate)
  4. MT_Gemini_ChromeExhaustStacks (Twin vertical chrome pickup/semi exhaust stacks w/ perforated heat shields & miter tips)
  5. MT_Gemini_HeadacheTowRack     (Heavy steel cab-protector rack w/ louvered screen, amber beacon & rear work lights)
  6. MT_Gemini_SpareTireCarrier    (Angled bed-mount off-road spare tire carrier w/ red jerry can & recovery jack)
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
    "DarkSteel":      (0.14, 0.15, 0.19, 0.52, 0.62),
    "BareMetal":      (0.66, 0.69, 0.73, 0.30, 0.86),
    "ChromeMetal":    (0.88, 0.90, 0.94, 0.14, 0.96),
    "ShackleRed":     (0.80, 0.16, 0.14, 0.42, 0.24),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.44, 0.14),
    "LedWhite":       (0.96, 0.98, 1.00, 0.12, 0.00),
    "AmberGlow":      (0.98, 0.72, 0.14, 0.14, 0.00),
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


class UpgradeBuilder:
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


def build_heavy_bull_bar(col):
    b = UpgradeBuilder("MT_Gemini_HeavyBullBar")
    # Main horizontal push beam (6.4 wide) + lower bash plate
    b.box(-3.2, 3.2, 0.35, 1.05, -0.45, 0.45, "DarkSteel")
    b.box(-2.4, 2.4, 0.0, 0.42, -0.35, 0.55, "BareMetal")
    # Twin vertical heavy push uprights + center horizontal guard tubes
    for ux in (-1.35, 1.35):
        b.box(ux - 0.18, ux + 0.18, 0.35, 2.65, -0.62, 0.38, "DarkSteel")
        b.box(ux - 0.22, ux + 0.22, 0.55, 2.45, -0.70, -0.58, "DarkRubber")  # rubber push pads
    for ty in (1.55, 2.35):
        b.cyl((0.0, ty, -0.35), (1, 0, 0), 0.12, 0.12, 6.2, 8, "DarkSteel")
    for ex in (-3.05, 3.05):
        b.cyl((ex, 1.70, -0.35), (0, 1, 0), 0.12, 0.12, 1.35, 8, "DarkSteel")
    # Red forged tow shackles + dual round LED fog lamps
    for sx in (-2.05, 2.05):
        b.box(sx - 0.22, sx + 0.22, 0.45, 0.92, -0.82, -0.42, "ShackleRed")
    for lx in (-0.68, 0.68):
        b.cyl((lx, 1.38, -0.48), (0, 0, 1), 0.32, 0.32, 0.32, 10, "DarkSteel")
        b.cyl((lx, 1.38, -0.66), (0, 0, 1), 0.26, 0.26, 0.08, 10, "LedWhite")
    obj = b.build(col)

    cb = UpgradeBuilder("MT_Gemini_HeavyBullBar_Col")
    cb.box(-3.2, 3.2, 0.0, 2.65, -0.82, 0.55, "DarkSteel")
    return obj, cb.build(col)


def build_roof_light_bar(col):
    b = UpgradeBuilder("MT_Gemini_RoofLightBar")
    # Roof clamp feet + sleek aluminum crossbar (6.0 wide)
    for fx in (-2.85, 2.85):
        b.box(fx - 0.24, fx + 0.24, 0.0, 0.52, -0.45, 0.45, "DarkSteel")
    b.box(-3.0, 3.0, 0.42, 0.72, -0.32, 0.32, "DarkSteel")
    # 4 center bright LED flood pods + 2 outer amber strobe pods
    for idx, px in enumerate((-2.25, -1.35, -0.45, 0.45, 1.35, 2.25)):
        is_amber = (idx == 0 or idx == 5)
        b.box(px - 0.36, px + 0.36, 0.72, 1.28, -0.38, 0.28, "DarkSteel")
        b.box(px - 0.28, px + 0.28, 0.80, 1.20, -0.44, -0.34, "AmberGlow" if is_amber else "LedWhite")
    # Top aerodynamic stone guard rail
    b.box(-2.95, 2.95, 1.32, 1.44, -0.22, 0.22, "BareMetal")
    obj = b.build(col)

    cb = UpgradeBuilder("MT_Gemini_RoofLightBar_Col")
    cb.box(-3.1, 3.1, 0.0, 1.44, -0.45, 0.45, "DarkSteel")
    return obj, cb.build(col)


def build_winch_bumper(col):
    b = UpgradeBuilder("MT_Gemini_WinchBumper")
    # Heavy angular steel off-road bumper (7.0 wide) + front bash skid plate
    b.box(-3.5, 3.5, 0.55, 1.55, -0.65, 0.55, "DarkSteel")
    b.box(-2.2, 2.2, 0.0, 0.62, -0.45, 0.85, "BareMetal")
    # Recessed winch spool & yellow roller fairlead in center
    b.cyl((0.0, 1.05, -0.15), (1, 0, 0), 0.36, 0.36, 1.45, 10, "BareMetal")
    b.box(-0.75, 0.75, 0.78, 1.32, -0.82, -0.60, "HazardYellow")
    # Red recovery D-ring mounts + stinger hoop + corner LED cubes
    for dx in (-1.55, 1.55):
        b.box(dx - 0.18, dx + 0.18, 0.75, 1.32, -1.02, -0.60, "ShackleRed")
    for cx in (-2.75, 2.75):
        b.box(cx - 0.32, cx + 0.32, 0.82, 1.28, -0.74, -0.58, "LedWhite")
    b.cyl((0.0, 2.15, -0.45), (1, 0, 0), 0.12, 0.12, 2.6, 8, "DarkSteel")
    for hx in (-1.25, 1.25):
        b.cyl((hx, 1.85, -0.45), (0, 1, 0), 0.12, 0.12, 0.65, 8, "DarkSteel")
    obj = b.build(col)

    cb = UpgradeBuilder("MT_Gemini_WinchBumper_Col")
    cb.box(-3.5, 3.5, 0.0, 2.28, -1.02, 0.85, "DarkSteel")
    return obj, cb.build(col)


def build_chrome_exhaust_stacks(col):
    b = UpgradeBuilder("MT_Gemini_ChromeExhaustStacks")
    # Horizontal Y-collector cross-pipe + twin vertical chrome stacks (x=+-2.65, height 6.6)
    b.cyl((0.0, 0.35, 0.0), (1, 0, 0), 0.24, 0.24, 5.4, 10, "DarkSteel")
    for sx in (-2.65, 2.65):
        b.cyl((sx, 3.45, 0.0), (0, 1, 0), 0.30, 0.30, 6.2, 12, "ChromeMetal")
        b.cyl((sx, 6.62, 0.0), (0, 1, 0), 0.32, 0.26, 0.35, 12, "ChromeMetal")
        b.cyl((sx, 6.80, 0.0), (0, 1, 0), 0.22, 0.22, 0.08, 10, "DarkSteel")  # exhaust bore
        # Perforated outer heat shield sleeve + mounting clamps
        b.cyl((sx, 2.65, 0.0), (0, 1, 0), 0.42, 0.42, 3.4, 10, "BareMetal")
        for cy in (1.05, 4.25):
            b.cyl((sx, cy, 0.0), (0, 1, 0), 0.45, 0.45, 0.18, 10, "DarkSteel")
    obj = b.build(col)

    cb = UpgradeBuilder("MT_Gemini_ChromeExhaustStacks_Col")
    cb.box(-3.1, 3.1, 0.0, 6.85, -0.45, 0.45, "DarkSteel")
    return obj, cb.build(col)


def build_headache_tow_rack(col):
    b = UpgradeBuilder("MT_Gemini_HeadacheTowRack")
    # Heavy steel bed-mount side rails & cab protector frame (6.6 wide x 4.2 tall)
    b.box(-3.3, 3.3, 0.0, 0.28, -0.35, 0.35, "DarkSteel")
    for sx in (-3.15, 3.15):
        b.box(sx - 0.18, sx + 0.18, 0.28, 3.95, -0.24, 0.24, "DarkSteel")
    b.box(-3.35, 3.35, 3.75, 4.15, -0.28, 0.28, "DarkSteel")
    # Protective cab window louver bars
    for ly in (1.05, 1.70, 2.35, 3.00):
        b.box(-3.0, 3.0, ly - 0.08, ly + 0.08, -0.14, 0.14, "BareMetal")
    # Center roof amber warning strobe beacon + twin rear LED work lights (+Z)
    b.box(-0.75, 0.75, 4.15, 4.42, -0.32, 0.32, "DarkSteel")
    b.box(-0.62, 0.62, 4.42, 4.82, -0.26, 0.26, "AmberGlow")
    for lx in (-2.25, 2.25):
        b.box(lx - 0.36, lx + 0.36, 4.15, 4.62, -0.15, 0.38, "DarkSteel")
        b.box(lx - 0.28, lx + 0.28, 4.22, 4.55, 0.36, 0.44, "LedWhite")
    obj = b.build(col)

    cb = UpgradeBuilder("MT_Gemini_HeadacheTowRack_Col")
    cb.box(-3.35, 3.35, 0.0, 4.82, -0.38, 0.44, "DarkSteel")
    return obj, cb.build(col)


def build_spare_tire_carrier(col):
    b = UpgradeBuilder("MT_Gemini_SpareTireCarrier")
    # Steel bed-mount tubular carrier frame
    b.box(-2.4, 2.4, 0.0, 0.25, -1.6, 1.6, "DarkSteel")
    for fx in (-1.4, 1.4):
        b.box(fx - 0.14, fx + 0.14, 0.25, 2.45, -1.2, 0.8, "DarkSteel")
    # Chunky angled off-road spare tire mounted in center
    b.cyl((-0.55, 1.65, 0.0), (0.0, 0.55, -0.84), 1.52, 1.52, 1.05, 14, "DarkRubber")
    b.cyl((-0.55, 1.65, 0.0), (0.0, 0.55, -0.84), 0.78, 0.78, 1.12, 10, "DarkSteel")
    b.cyl((-0.55, 1.65, 0.0), (0.0, 0.55, -0.84), 0.35, 0.35, 1.18, 8, "ChromeMetal")
    # Mounted red steel jerry can on +X side + yellow hi-lift recovery jack along back
    b.box(1.15, 2.25, 0.25, 2.25, -0.75, 0.65, "ShackleRed")
    b.box(1.45, 1.95, 2.25, 2.52, -0.45, 0.35, "ShackleRed")
    b.box(-2.25, 2.25, 0.45, 0.82, 1.25, 1.55, "HazardYellow")
    obj = b.build(col)

    cb = UpgradeBuilder("MT_Gemini_SpareTireCarrier_Col")
    cb.box(-2.4, 2.4, 0.0, 3.05, -1.6, 1.6, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_VehicleUpgrades"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_VehicleUpgrades_Batch19")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_heavy_bull_bar(col),
        build_roof_light_bar(col),
        build_winch_bumper(col),
        build_chrome_exhaust_stacks(col),
        build_headache_tow_rack(col),
        build_spare_tire_carrier(col),
    ]

    print("\n=== MT_Gemini_VehicleUpgrades_Batch19_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_VehicleUpgrades_Batch19.blend"))


if __name__ == "__main__":
    main()
