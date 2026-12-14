#!/usr/bin/env python3
"""Motor Tycoon — Batch 14 (Speedway & Stunt Park Landmarks Pack, Blender 5.3).

Builds 6 release-ready low-poly racing & stunt park assets (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_SpeedwayStartArch   (32W x 20H x 6L | 26W x 15H open drive-through arch, light tree & timer board)
  2. MT_Gemini_StuntLaunchRamp     (14W x 6.5H x 22L | Heavy steel/timber stunt ramp w/ smooth angled collision wedge)
  3. MT_Gemini_SpectatorBleachers  (24W x 9.6H x 12L | 4-tier aluminum & steel bleachers w/ safety guardrails)
  4. MT_Gemini_PitTireBarrier      (14W x 3.2H x 3.2L | Modular red/white racing tire wall backed by steel barrier)
  5. MT_Gemini_TrophyPodium        (12W x 8.5H x 5.2L | 1st/2nd/3rd winner's podium w/ backdrop & floodlights)
  6. MT_Gemini_LapScoreboardTower  (12W x 22.5H x 5.2L | Tall timing/leaderboard truss tower w/ glowing readout panels)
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
    "BareMetal":      (0.66, 0.69, 0.73, 0.32, 0.84),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "RaceRed":        (0.80, 0.18, 0.16, 0.42, 0.18),
    "RaceWhite":      (0.92, 0.92, 0.90, 0.52, 0.05),
    "RaceBlue":       (0.18, 0.40, 0.72, 0.44, 0.22),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "SafetyOrange":   (0.88, 0.40, 0.12, 0.46, 0.12),
    "SignBoard":      (0.14, 0.16, 0.20, 0.58, 0.20),
    "ScreenGlow":     (0.22, 0.88, 0.58, 0.16, 0.00),
    "RedGlow":        (0.96, 0.22, 0.18, 0.16, 0.00),
    "WarmLamp":       (0.98, 0.90, 0.62, 0.14, 0.00),
    "RampTimber":     (0.56, 0.40, 0.24, 0.80, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "GoldTrim":       (0.94, 0.76, 0.22, 0.28, 0.82),
    "BronzeTrim":     (0.72, 0.44, 0.22, 0.34, 0.78),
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


class SpeedwayBuilder:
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
        """Solid wedge resting on y_bot, rising from y_z0 at z0 to y_z1 at z1."""
        pts = [
            (x0, y_bot, z0), (x1, y_bot, z0), (x1, y_bot, z1), (x0, y_bot, z1),
            (x0, y_z0,  z0), (x1, y_z0,  z0), (x1, y_z1,  z1), (x0, y_z1,  z1),
        ]
        vs = [self.bm.verts.new(to_blender(*p)) for p in pts]
        mi = self._mi(mat_key)
        for q in ((0,3,2,1), (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)):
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


def build_speedway_start_arch(col):
    b = SpeedwayBuilder("MT_Gemini_SpeedwayStartArch")
    for sx in (-14.5, 14.5):
        b.box(sx - 1.6, sx + 1.6, 0.0, 1.8, -2.2, 2.2, "ConcreteBase")
        for pz in (-1.3, 1.3):
            b.box(sx - 0.85, sx + 0.85, 1.8, 17.5, pz - 0.35, pz + 0.35, "DarkSteel")
        for ry in (4.5, 8.5, 12.5, 16.5):
            b.box(sx - 0.95, sx + 0.95, ry - 0.2, ry + 0.2, -1.6, 1.6, "RaceRed")
    # Overhead steel bridge truss & blank signboard (clear height = 15.0, clear width = 26.0!)
    b.box(-16.0, 16.0, 15.2, 16.4, -1.8, 1.8, "DarkSteel")
    b.box(-13.2, 13.2, 16.4, 20.0, -2.0, 1.4, "SignBoard")
    for i in range(13):
        x0 = -13.0 + i * 2.0
        b.box(x0, x0 + 2.0, 20.0, 20.8, -2.1, 1.5, "RaceWhite" if i % 2 == 0 else "RaceRed")
    # Starting light tree suspended under center span
    b.box(-4.2, 4.2, 14.0, 15.2, -2.1, -1.3, "DarkSteel")
    for lx in (-3.0, -1.0, 1.0):
        b.box(lx - 0.45, lx + 0.45, 14.2, 15.0, -2.22, -2.05, "RedGlow")
    b.box(2.55, 3.45, 14.2, 15.0, -2.22, -2.05, "ScreenGlow")
    obj = b.build(col)

    # Hollow drive-through collision proxy (26W x 14H open track!)
    cb = SpeedwayBuilder("MT_Gemini_SpeedwayStartArch_Col")
    for sx in (-14.5, 14.5):
        cb.box(sx - 1.6, sx + 1.6, 0.0, 17.5, -2.2, 2.2, "DarkSteel")
    cb.box(-16.0, 16.0, 14.0, 20.8, -2.1, 1.8, "DarkSteel")
    return obj, cb.build(col)


def build_stunt_launch_ramp(col):
    b = SpeedwayBuilder("MT_Gemini_StuntLaunchRamp")
    b.wedge_z(-6.6, 6.6, 0.0, 0.25, 6.2, -11.0, 11.0, "DarkSteel")
    b.sloped_z(-6.2, 6.2, 0.40, 6.45, 0.25, -11.0, 11.0, "RampTimber")
    b.box(-6.8, 6.8, 5.9, 6.55, 9.6, 11.1, "HazardYellow")
    for sx in (-6.8, 6.8):
        b.sloped_z(sx - 0.3, sx + 0.3, 0.85, 7.15, 0.55, -11.0, 11.0, "SafetyOrange")
    for rx in (-5.5, 0.0, 5.5):
        b.box(rx - 0.45, rx + 0.45, 0.0, 6.2, 9.8, 10.9, "BareMetal")
    obj = b.build(col)

    # Smooth angled wedge collision proxy so trucks launch cleanly!
    cb = SpeedwayBuilder("MT_Gemini_StuntLaunchRamp_Col")
    cb.wedge_z(-6.6, 6.6, 0.0, 0.35, 6.50, -11.0, 11.0, "DarkSteel")
    return obj, cb.build(col)


def build_spectator_bleachers(col):
    b = SpeedwayBuilder("MT_Gemini_SpectatorBleachers")
    b.box(-12.0, 12.0, 0.0, 0.45, -6.0, 6.0, "ConcreteBase")
    for tier in range(4):
        y_walk = 1.4 + tier * 1.9
        z0 = -5.4 + tier * 2.7
        b.box(-11.6, 11.6, y_walk - 0.2, y_walk, z0, z0 + 2.6, "DarkSteel")
        b.box(-11.4, 11.4, y_walk + 0.65, y_walk + 0.95, z0 + 1.0, z0 + 2.3, "BareMetal")
        for sx in (-10.5, -3.5, 3.5, 10.5):
            b.box(sx - 0.25, sx + 0.25, 0.45, y_walk, z0 + 1.3, z0 + 1.8, "DarkSteel")
    b.box(-11.8, 11.8, 7.4, 10.2, 5.2, 5.6, "RaceRed")
    b.box(-11.8, 11.8, 0.45, 1.4, -5.6, -5.3, "RaceRed")
    for sx in (-11.7, 11.7):
        b.sloped_z(sx - 0.16, sx + 0.16, 3.2, 10.2, 0.22, -5.4, 5.6, "HazardYellow")
    obj = b.build(col)

    cb = SpeedwayBuilder("MT_Gemini_SpectatorBleachers_Col")
    cb.wedge_z(-12.0, 12.0, 0.0, 1.6, 9.6, -6.0, 6.0, "DarkSteel")
    return obj, cb.build(col)


def build_pit_tire_barrier(col):
    b = SpeedwayBuilder("MT_Gemini_PitTireBarrier")
    b.box(-7.0, 7.0, 0.6, 2.8, 0.6, 1.3, "BareMetal")
    for px in (-6.4, 0.0, 6.4):
        b.box(px - 0.3, px + 0.3, 0.0, 3.1, 0.8, 1.5, "DarkSteel")
    for idx, tx in enumerate((-5.2, -2.6, 0.0, 2.6, 5.2)):
        col_mat = "RaceRed" if idx % 2 == 0 else "RaceWhite"
        for ty in (0.55, 1.55, 2.55):
            b.cyl((tx, ty, -0.45), (0, 1, 0), 1.18, 1.18, 0.92, 12, col_mat)
            b.cyl((tx, ty, -0.45), (0, 1, 0), 0.55, 0.55, 0.96, 8, "DarkRubber")
    obj = b.build(col)

    cb = SpeedwayBuilder("MT_Gemini_PitTireBarrier_Col")
    cb.box(-7.0, 7.0, 0.0, 3.1, -1.65, 1.5, "DarkSteel")
    return obj, cb.build(col)


def build_trophy_podium(col):
    b = SpeedwayBuilder("MT_Gemini_TrophyPodium")
    b.box(-6.2, 6.2, 0.0, 0.4, -2.6, 2.6, "ConcreteBase")
    b.box(-5.8, -2.0, 0.4, 2.5, -2.0, 1.6, "RaceBlue")
    b.box(-5.9, -1.9, 2.45, 2.65, -2.1, 1.7, "BareMetal")
    b.box(-2.0,  2.0, 0.4, 3.8, -2.0, 1.6, "RaceRed")
    b.box(-2.1,  2.1, 3.75, 4.0, -2.1, 1.7, "GoldTrim")
    b.box( 2.0,  5.8, 0.4, 1.8, -2.0, 1.6, "DarkSteel")
    b.box( 1.9,  5.9, 1.75, 1.95, -2.1, 1.7, "BronzeTrim")
    b.box(-6.0, 6.0, 0.4, 8.2, 1.6, 2.3, "SignBoard")
    for i in range(6):
        x0 = -6.0 + i * 2.0
        b.box(x0, x0 + 2.0, 8.2, 8.8, 1.5, 2.4, "RaceWhite" if i % 2 == 0 else "RaceRed")
    for lx in (-4.0, 4.0):
        b.box(lx - 0.8, lx + 0.8, 8.2, 8.6, 0.4, 1.6, "DarkSteel")
        b.box(lx - 0.65, lx + 0.65, 8.0, 8.25, 0.5, 1.2, "WarmLamp")
    obj = b.build(col)

    cb = SpeedwayBuilder("MT_Gemini_TrophyPodium_Col")
    cb.box(-6.2, 6.2, 0.0, 0.4, -2.6, 2.6, "DarkSteel")
    cb.box(-5.9, -1.9, 0.4, 2.65, -2.1, 1.7, "DarkSteel")
    cb.box(-2.1,  2.1, 0.4, 4.0,  -2.1, 1.7, "DarkSteel")
    cb.box( 1.9,  5.9, 0.4, 1.95, -2.1, 1.7, "DarkSteel")
    cb.box(-6.0,  6.0, 0.4, 8.8,   1.5, 2.4, "DarkSteel")
    return obj, cb.build(col)


def build_lap_scoreboard_tower(col):
    b = SpeedwayBuilder("MT_Gemini_LapScoreboardTower")
    b.box(-4.2, 4.2, 0.0, 1.4, -2.4, 2.4, "ConcreteBase")
    for sx in (-3.2, 3.2):
        b.box(sx - 0.55, sx + 0.55, 1.4, 21.5, -0.55, 0.55, "DarkSteel")
    for gy in (4.5, 8.5, 12.5):
        b.box(-3.2, 3.2, gy - 0.25, gy + 0.25, -0.35, 0.35, "RaceRed")
    b.box(-5.6, 5.6, 9.5, 21.2, -1.6, 1.0, "SignBoard")
    b.box(-5.8, 5.8, 21.2, 22.0, -1.8, 1.2, "RaceRed")
    for sy in (11.0, 13.4, 15.8, 18.2):
        b.box(-4.6, 4.6, sy, sy + 1.4, -1.75, -1.55, "ScreenGlow")
    b.cyl((0.0, 22.5, -0.3), (0, 1, 0), 0.45, 0.38, 1.0, 10, "WarmLamp")
    obj = b.build(col)

    cb = SpeedwayBuilder("MT_Gemini_LapScoreboardTower_Col")
    cb.box(-4.2, 4.2, 0.0, 9.5, -2.4, 2.4, "DarkSteel")
    cb.box(-5.8, 5.8, 9.5, 22.5, -1.8, 1.2, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_SpeedwayStunt"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_SpeedwayStunt_Batch14")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_speedway_start_arch(col),
        build_stunt_launch_ramp(col),
        build_spectator_bleachers(col),
        build_pit_tire_barrier(col),
        build_trophy_podium(col),
        build_lap_scoreboard_tower(col),
    ]

    print("\n=== MT_Gemini_SpeedwayStunt_Batch14_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_SpeedwayStunt_Batch14.blend"))


if __name__ == "__main__":
    main()
