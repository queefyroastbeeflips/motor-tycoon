#!/usr/bin/env python3
"""Motor Tycoon — Batch 23 (Garage Heavy Machinery & Shop Equipment Pack, Blender 5.3).

Builds 6 iconic low-poly garage & yard shop equipment models (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_YardForklift         (Yellow/dark-steel compact industrial yard forklift w/ roll cage, mast & steel forks)
  2. MT_Gemini_TireChangerMachine   (Red/black automotive tire-mounting machine w/ turntable chuck, bead arm & gauge)
  3. MT_Gemini_EngineDynoStand      (Heavy steel chassis/engine dyno rig w/ twin rollers, cooling fan & glowing telemetry)
  4. MT_Gemini_HydraulicFloorJack   (Low-profile red garage floor jack w/ lifting saddle, long chrome handle & casters)
  5. MT_Gemini_TowDollyTrailer      (2-wheel yellow/steel front-wheel car tow dolly w/ ramps, straps & hitch tongue)
  6. MT_Gemini_WheelBalancerMachine (Blue/dark-steel spin wheel balancer w/ safety hood, spindle shaft & LED readout)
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
    "ForkliftYellow": (0.94, 0.72, 0.14, 0.44, 0.20),
    "ShopRed":        (0.76, 0.18, 0.16, 0.42, 0.22),
    "ShopBlue":       (0.18, 0.40, 0.68, 0.44, 0.26),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.14),
    "DarkSteel":      (0.15, 0.16, 0.20, 0.54, 0.58),
    "GalvSteel":      (0.64, 0.67, 0.71, 0.34, 0.84),
    "ChromeMetal":    (0.86, 0.88, 0.92, 0.16, 0.95),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "ScreenGlow":     (0.22, 0.88, 0.58, 0.16, 0.00),
    "AmberGlow":      (0.98, 0.76, 0.16, 0.14, 0.00),
    "LedWhite":       (0.96, 0.98, 1.00, 0.14, 0.00),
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


class GarageBuilder:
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


def build_yard_forklift(col):
    b = GarageBuilder("MT_Gemini_YardForklift")
    # 4 heavy pneumatic industrial tires (bigger front drive tires, smaller rear steer tires)
    for wx in (-2.05, 2.05):
        b.cyl((wx, 1.05, -1.95), (1, 0, 0), 1.05, 1.05, 0.78, 12, "DarkRubber")
        b.cyl((wx, 1.05, -1.95), (1, 0, 0), 0.48, 0.48, 0.84, 8, "GalvSteel")
        b.cyl((wx, 0.78,  2.05), (1, 0, 0), 0.78, 0.78, 0.65, 12, "DarkRubber")
        b.cyl((wx, 0.78,  2.05), (1, 0, 0), 0.35, 0.35, 0.70, 8, "GalvSteel")
    # Heavy yellow chassis body + rear dark-steel counterweight
    b.box(-1.85, 1.85, 0.65, 2.55, -2.6, 2.6, "ForkliftYellow")
    b.box(-1.95, 1.95, 0.85, 2.95,  1.6, 3.2, "DarkSteel")                  # counterweight
    # Operator seat, steering wheel & overhead ROPS safety cage
    b.box(-0.75, 0.75, 2.55, 3.85, 0.35, 1.45, "DarkRubber")
    b.cyl((0.0, 3.35, -1.15), (0, 0.65, 0.76), 0.45, 0.45, 0.14, 10, "DarkSteel")
    for cx in (-1.65, 1.65):
        for cz in (-1.75, 1.75):
            b.box(cx - 0.14, cx + 0.14, 2.55, 6.45, cz - 0.14, cz + 0.14, "DarkSteel")
    b.box(-1.80, 1.80, 6.35, 6.65, -1.95, 1.95, "DarkSteel")
    b.cyl((0.0, 6.95, 1.45), (0, 1, 0), 0.34, 0.30, 0.62, 10, "AmberGlow")  # roof strobe
    # Front twin vertical mast rails (-Z) + carriage + heavy steel forks
    for mx in (-1.15, 1.15):
        b.box(mx - 0.22, mx + 0.22, 0.75, 7.85, -3.15, -2.65, "DarkSteel")
        b.box(mx - 0.26, mx + 0.26, 0.28, 0.52, -6.45, -3.05, "GalvSteel")  # forks
        b.box(mx - 0.26, mx + 0.26, 0.52, 2.65, -3.35, -3.05, "GalvSteel")
    b.box(-1.55, 1.55, 1.05, 2.45, -3.30, -2.95, "DarkSteel")               # fork backrest carriage
    b.cyl((0.0, 4.25, -2.85), (0, 1, 0), 0.22, 0.22, 6.2, 8, "ChromeMetal") # lift cylinder
    for lx in (-1.45, 1.45):
        b.box(lx - 0.22, lx + 0.22, 5.85, 6.25, -2.15, -1.85, "LedWhite")
    obj = b.build(col)

    cb = GarageBuilder("MT_Gemini_YardForklift_Col")
    cb.box(-2.45, 2.45, 0.0, 7.85, -6.45, 3.25, "DarkSteel")
    return obj, cb.build(col)


def build_tire_changer_machine(col):
    b = GarageBuilder("MT_Gemini_TireChangerMachine")
    # Heavy red steel base cabinet (3.2W x 2.8H x 3.4D)
    b.box(-1.6, 1.6, 0.0, 2.65, -1.7, 1.7, "ShopRed")
    b.box(-1.68, 1.68, 0.0, 0.35, -1.78, 1.78, "DarkSteel")
    # Circular steel turntable clamping chuck on top
    b.cyl((0.0, 2.95, -0.15), (0, 1, 0), 1.25, 1.25, 0.38, 14, "DarkSteel")
    for cx in (-0.85, 0.85):
        for cz in (-0.95, 0.65):
            b.box(cx - 0.14, cx + 0.14, 3.12, 3.45, cz - 0.14, cz + 0.14, "ChromeMetal")
    # Tall rear vertical mounting tower (+Z) & horizontal swing-over bead arm
    b.box(-0.38, 0.38, 2.65, 6.35, 1.05, 1.65, "ShopRed")
    b.box(-0.28, 0.28, 5.55, 6.05, -0.65, 1.35, "DarkSteel")
    b.cyl((0.0, 4.65, -0.15), (0, 1, 0), 0.14, 0.14, 2.6, 8, "ChromeMetal")
    # Side pneumatic bead-breaker shovel (+X) & foot pedals (-Z front)
    b.box(1.6, 2.25, 0.85, 2.15, -0.55, 0.65, "DarkSteel")
    b.box(1.85, 2.35, 1.05, 1.95, -1.25, -0.45, "GalvSteel")
    for px in (-0.95, -0.35, 0.25):
        b.box(px - 0.18, px + 0.18, 0.25, 0.45, -2.15, -1.65, "GalvSteel")
    obj = b.build(col)

    cb = GarageBuilder("MT_Gemini_TireChangerMachine_Col")
    cb.box(-1.7, 2.35, 0.0, 6.35, -2.15, 1.78, "DarkSteel")
    return obj, cb.build(col)


def build_engine_dyno_stand(col):
    b = GarageBuilder("MT_Gemini_EngineDynoStand")
    # Heavy chassis dyno base deck (12W x 14L) with twin knurled steel drive rollers
    b.box(-6.0, 6.0, 0.0, 0.85, -7.0, 7.0, "DarkSteel")
    for rx in (-5.8, 5.8):
        b.box(rx - 0.3, rx + 0.3, 0.85, 1.25, -6.8, 6.8, "ForkliftYellow")
    for rz in (-1.2, 1.2):
        b.cyl((0.0, 0.72, rz), (1, 0, 0), 0.62, 0.62, 9.6, 12, "ChromeMetal")
    # Front high-velocity cooling blower fan shroud (-Z)
    b.box(-2.4, 2.4, 0.85, 4.85, -6.8, -5.2, "SafetyOrange")
    b.cyl((0.0, 2.85, -5.15), (0, 0, 1), 1.65, 1.65, 0.35, 12, "DarkSteel")
    # Roadside telemetry diagnostic console (+X) with glowing dyno graph screen
    b.box(6.4, 8.2, 0.0, 5.6, -1.8, 1.8, "DarkSteel")
    b.box(6.2, 6.5, 3.4, 5.2, -1.4, 1.4, "ScreenGlow")
    obj = b.build(col)

    cb = GarageBuilder("MT_Gemini_EngineDynoStand_Col")
    cb.box(-6.0, 6.0, 0.0, 0.85, -7.0, 7.0, "DarkSteel")
    cb.box(-2.4, 2.4, 0.85, 4.85, -6.8, -5.2, "DarkSteel")
    cb.box( 6.2, 8.2, 0.0, 5.6, -1.8, 1.8, "DarkSteel")
    return obj, cb.build(col)


def build_hydraulic_floor_jack(col):
    b = GarageBuilder("MT_Gemini_HydraulicFloorJack")
    # Low-profile red steel side rails & 4 steel caster wheels
    for sx in (-0.85, 0.85):
        b.box(sx - 0.18, sx + 0.18, 0.25, 0.85, -2.05, 1.85, "ShopRed")
        b.cyl((sx, 0.28, -1.65), (1, 0, 0), 0.28, 0.28, 0.26, 10, "DarkSteel")
        b.cyl((sx, 0.22,  1.45), (1, 0, 0), 0.22, 0.22, 0.20, 10, "DarkSteel")
    b.box(-0.85, 0.85, 0.28, 0.65, -1.85, 1.65, "DarkSteel")
    # Lifting hydraulic arm & circular rubber-padded saddle cup
    b.box(-0.42, 0.42, 0.65, 1.25, -1.35, 0.85, "GalvSteel")
    b.cyl((0.0, 1.45, -1.05), (0, 1, 0), 0.45, 0.45, 0.24, 12, "DarkSteel")
    b.cyl((0.0, 1.60, -1.05), (0, 1, 0), 0.42, 0.42, 0.10, 12, "DarkRubber")
    # Long angled chrome pump handle rising from rear (+Z)
    b.cyl((0.0, 2.85, 3.15), (0, 0.78, 0.62), 0.10, 0.10, 4.6, 8, "ChromeMetal")
    b.cyl((0.0, 4.55, 4.50), (1, 0, 0), 0.12, 0.12, 0.95, 8, "DarkRubber")
    obj = b.build(col)

    cb = GarageBuilder("MT_Gemini_HydraulicFloorJack_Col")
    cb.box(-1.05, 1.05, 0.0, 4.65, -2.05, 4.65, "DarkSteel")
    return obj, cb.build(col)


def build_tow_dolly_trailer(col):
    b = GarageBuilder("MT_Gemini_TowDollyTrailer")
    # Heavy yellow tubular axle frame & twin car-wheel pan cradles (9.2W x 8.5L)
    b.box(-4.2, 4.2, 0.85, 1.25, -0.85, 0.85, "ForkliftYellow")
    for px in (-2.8, 2.8):
        b.box(px - 1.15, px + 1.15, 0.75, 1.05, -2.05, 2.05, "DarkSteel")
        b.sloped_z(px - 1.1, px + 1.1, 1.05, 0.18, 0.20, 2.05, 3.85, "GalvSteel")  # rear wheel ramps
        b.box(px - 1.2, px + 1.2, 1.05, 1.35, -2.15, -1.85, "SafetyOrange")        # front wheel stops
    # Twin rubber road tires & fenders on outer sides
    for wx in (-4.45, 4.45):
        b.cyl((wx, 1.05, 0.0), (1, 0, 0), 1.05, 1.05, 0.72, 12, "DarkRubber")
        b.cyl((wx, 1.05, 0.0), (1, 0, 0), 0.50, 0.50, 0.78, 8, "GalvSteel")
        b.box(wx - 0.45, wx + 0.45, 2.12, 2.32, -1.45, 1.45, "ForkliftYellow")
    # A-frame towing hitch tongue extending forward (-Z)
    b.box(-0.28, 0.28, 0.85, 1.20, -4.85, -0.85, "DarkSteel")
    b.cyl((0.0, 0.95, -5.05), (0, 1, 0), 0.28, 0.28, 0.35, 8, "ChromeMetal")
    obj = b.build(col)

    cb = GarageBuilder("MT_Gemini_TowDollyTrailer_Col")
    cb.box(-4.9, 4.9, 0.0, 2.32, -5.2, 3.85, "DarkSteel")
    return obj, cb.build(col)


def build_wheel_balancer_machine(col):
    b = GarageBuilder("MT_Gemini_WheelBalancerMachine")
    # Blue industrial spin wheel-balancer cabinet (3.8W x 3.6H x 2.8D)
    b.box(-1.9, 1.9, 0.0, 3.45, -1.4, 1.4, "ShopBlue")
    b.box(-1.95, 1.95, 0.0, 0.35, -1.45, 1.45, "DarkSteel")
    # Top weight-tray compartments + raised LED diagnostic console
    b.box(-1.75, 1.75, 3.45, 3.72, -1.25, 1.25, "DarkSteel")
    b.box(-1.35, 0.65, 3.72, 5.25, 0.45, 1.25, "DarkSteel")
    b.box(-1.15, 0.45, 4.05, 5.05, 0.35, 0.52, "ScreenGlow")
    # Horizontal chrome wheel-mounting spindle shaft (+X side) & curved safety hood
    b.cyl((2.65, 2.25, 0.0), (1, 0, 0), 0.22, 0.22, 1.65, 10, "ChromeMetal")
    b.box(1.85, 3.45, 3.45, 4.65, -1.35, 1.35, "DarkSteel")                 # raised wheel guard hood
    obj = b.build(col)

    cb = GarageBuilder("MT_Gemini_WheelBalancerMachine_Col")
    cb.box(-1.95, 3.45, 0.0, 5.25, -1.45, 1.45, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_GarageMachinery"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_GarageMachinery_Batch23")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_yard_forklift(col),
        build_tire_changer_machine(col),
        build_engine_dyno_stand(col),
        build_hydraulic_floor_jack(col),
        build_tow_dolly_trailer(col),
        build_wheel_balancer_machine(col),
    ]

    print("\n=== MT_Gemini_GarageMachinery_Batch23_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_GarageMachinery_Batch23.blend"))


if __name__ == "__main__":
    main()
