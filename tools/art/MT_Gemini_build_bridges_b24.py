#!/usr/bin/env python3
"""Motor Tycoon — Batch 24 (Bridges, Crossings & Highway Structures Pack, Blender 5.3).

Builds 6 drivable/functional road & crossing landmark structures (1 unit = 1 stud, +Y up, -Z forward):
  1. MT_Gemini_SteelTrussBridge     (22W x 15H x 28L | 18W x 12.5H open drive-through riveted steel truss bridge span!)
  2. MT_Gemini_TimberCreekBridge    (18W x 5.2H x 24L | Heavy rural timber plank creek bridge w/ guardrails & abutments)
  3. MT_Gemini_RailroadCrossingGate (Cantilevered railroad crossing mast w/ white X crossbuck, twin red flashers & gate)
  4. MT_Gemini_HighwayTollBooth     (Walk-in concrete/steel toll booth w/ protective bollards, green sign & raised barrier)
  5. MT_Gemini_ConcreteCulvertPipe  (Precast concrete roadside drainage culvert headwall w/ recessed pipe & steel grate)
  6. MT_Gemini_CanyonOverlookDeck   (Scenic timber/steel canyon overlook platform w/ railing, viewer & info plaque)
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
    "TrussRed":       (0.62, 0.22, 0.18, 0.58, 0.38),
    "GalvSteel":      (0.64, 0.67, 0.71, 0.34, 0.84),
    "ConcreteBase":   (0.58, 0.58, 0.56, 0.84, 0.00),
    "AsphaltDark":    (0.18, 0.19, 0.22, 0.86, 0.00),
    "TimberWood":     (0.50, 0.34, 0.20, 0.82, 0.00),
    "WeatheredWood":  (0.38, 0.32, 0.25, 0.86, 0.00),
    "HazardYellow":   (0.94, 0.74, 0.14, 0.46, 0.12),
    "SignWhite":      (0.92, 0.92, 0.90, 0.50, 0.00),
    "SignalRed":      (0.84, 0.18, 0.16, 0.42, 0.16),
    "WindowGlass":    (0.48, 0.72, 0.84, 0.14, 0.12),
    "RedGlow":        (0.96, 0.20, 0.16, 0.14, 0.00),
    "GreenGlow":      (0.20, 0.90, 0.48, 0.14, 0.00),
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


class BridgeBuilder:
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


def build_steel_truss_bridge(col):
    """22W x 15H x 28L open drive-through riveted steel truss bridge span (18W x 12.5H clear lane!)."""
    b = BridgeBuilder("MT_Gemini_SteelTrussBridge")
    # Heavy asphalt road deck (y=0..1.1) + yellow double center dashed line + side curbs
    b.box(-10.8, 10.8, 0.0, 1.0, -14.0, 14.0, "DarkSteel")
    b.box(-9.2, 9.2, 1.0, 1.15, -14.0, 14.0, "AsphaltDark")
    for dz in (-10.0, -3.5, 3.5, 10.0):
        b.box(-0.22, 0.22, 1.15, 1.20, dz - 1.8, dz + 1.8, "HazardYellow")
    # Side red-steel truss chords & vertical posts (x=+-10.2 -> 18.8 studs clear inside!)
    for sx in (-10.2, 10.2):
        b.box(sx - 0.55, sx + 0.55, 1.0, 2.2, -14.0, 14.0, "TrussRed")
        b.box(sx - 0.55, sx + 0.55, 13.6, 14.8, -14.0, 14.0, "TrussRed")
        for pz in (-13.2, -6.6, 0.0, 6.6, 13.2):
            b.box(sx - 0.48, sx + 0.48, 2.2, 13.6, pz - 0.48, pz + 0.48, "TrussRed")
        # Diagonal steel cross-bracing bays
        for bz in (-9.9, -3.3, 3.3, 9.9):
            b.cyl((sx, 7.9, bz), (0, 11.4, 6.6), 0.28, 0.28, 12.6, 6, "TrussRed")
            b.cyl((sx, 7.9, bz), (0, 11.4, -6.6), 0.28, 0.28, 12.6, 6, "TrussRed")
    # Overhead steel portal crossbeams (y=13.6..14.8 -> 12.5 studs clear height!) + overhead bridge lights
    for pz in (-13.2, -6.6, 0.0, 6.6, 13.2):
        b.box(-10.8, 10.8, 13.6, 14.8, pz - 0.45, pz + 0.45, "DarkSteel")
    for lz in (-6.6, 6.6):
        b.box(-1.6, 1.6, 13.35, 13.65, lz - 0.4, lz + 0.4, "WarmLamp")
    obj = b.build(col)

    # Hollow drive-through collision proxy
    cb = BridgeBuilder("MT_Gemini_SteelTrussBridge_Col")
    cb.box(-10.8, 10.8, 0.0, 1.15, -14.0, 14.0, "DarkSteel")
    cb.box(-10.8, -9.4, 1.15, 14.8, -14.0, 14.0, "DarkSteel")
    cb.box(  9.4, 10.8, 1.15, 14.8, -14.0, 14.0, "DarkSteel")
    cb.box(-10.8, 10.8, 13.5, 14.8, -14.0, 14.0, "DarkSteel")
    return obj, cb.build(col)


def build_timber_creek_bridge(col):
    """18W x 24L rural timber plank creek bridge with stone abutments & guardrails."""
    b = BridgeBuilder("MT_Gemini_TimberCreekBridge")
    # Twin stone end abutments + longitudinal timber deck beams
    for az in (-11.4, 11.4):
        b.box(-9.2, 9.2, -2.5, 0.85, az - 1.2, az + 1.2, "ConcreteBase")
    for sx in (-7.5, -2.5, 2.5, 7.5):
        b.box(sx - 0.45, sx + 0.45, 0.0, 0.85, -12.0, 12.0, "WeatheredWood")
    # Heavy transverse timber deck planks
    for i in range(16):
        z0 = -11.8 + i * 1.48
        b.box(-8.8, 8.8, 0.85, 1.25, z0, z0 + 1.32, "TimberWood" if i % 2 == 0 else "WeatheredWood")
    # Side timber safety rails & corner amber reflectors (clear lane = 15.8 studs!)
    for sx in (-8.4, 8.4):
        b.box(sx - 0.35, sx + 0.35, 1.25, 1.95, -12.0, 12.0, "WeatheredWood")
        b.box(sx - 0.28, sx + 0.28, 3.65, 4.15, -12.0, 12.0, "TimberWood")
        for pz in (-11.2, -5.6, 0.0, 5.6, 11.2):
            b.box(sx - 0.32, sx + 0.32, 1.25, 4.45, pz - 0.32, pz + 0.32, "TimberWood")
        for pz in (-11.6, 11.6):
            b.box(sx - 0.25, sx + 0.25, 3.2, 3.8, pz - 0.1, pz + 0.1, "HazardYellow")
    obj = b.build(col)

    cb = BridgeBuilder("MT_Gemini_TimberCreekBridge_Col")
    cb.box(-8.8, 8.8, 0.0, 1.25, -12.0, 12.0, "DarkSteel")
    cb.box(-8.8, -8.0, 1.25, 4.45, -12.0, 12.0, "DarkSteel")
    cb.box( 8.0,  8.8, 1.25, 4.45, -12.0, 12.0, "DarkSteel")
    return obj, cb.build(col)


def build_railroad_crossing_gate(col):
    b = BridgeBuilder("MT_Gemini_RailroadCrossingGate")
    # Concrete base, steel signal mast & white X crossbuck sign
    b.box(-1.3, 1.3, 0.0, 1.2, -1.3, 1.3, "ConcreteBase")
    b.cyl((0.0, 6.8, 0.0), (0, 1, 0), 0.30, 0.26, 11.4, 8, "GalvSteel")
    # White X crossbuck blades at y=9.8
    b.cyl((0.0, 9.8, -0.35), (0.76, 0.65, 0.0), 0.28, 0.28, 4.4, 4, "SignWhite")
    b.cyl((0.0, 9.8, -0.38), (0.76, -0.65, 0.0), 0.28, 0.28, 4.4, 4, "SignWhite")
    # Twin flashing red crossing signal lights with black hoods at y=7.6
    b.box(-1.85, 1.85, 7.35, 7.75, -0.30, 0.15, "DarkSteel")
    for lx in (-1.45, 1.45):
        b.cyl((lx, 7.55, -0.35), (0, 0, 1), 0.52, 0.52, 0.35, 10, "DarkSteel")
        b.cyl((lx, 7.55, -0.56), (0, 0, 1), 0.38, 0.38, 0.08, 10, "RedGlow")
    # Side counterweight mechanism box & raised red/white striped barrier arm
    b.box(-1.6, -0.4, 2.8, 4.4, -0.75, 0.75, "DarkSteel")
    b.sloped_x(-6.2, -1.2, 11.8, 3.8, 0.38, -0.18, 0.18, "SignalRed")
    for i in range(3):
        x0 = -5.6 + i * 1.4
        b.sloped_x(x0, x0 + 0.65, 10.8 - i * 2.2, 9.7 - i * 2.2, 0.42, -0.22, 0.22, "SignWhite")
    obj = b.build(col)

    cb = BridgeBuilder("MT_Gemini_RailroadCrossingGate_Col")
    cb.box(-1.6, 1.6, 0.0, 12.2, -1.3, 1.3, "DarkSteel")
    return obj, cb.build(col)


def build_highway_toll_booth(col):
    b = BridgeBuilder("MT_Gemini_HighwayTollBooth")
    # Raised concrete traffic island + protective yellow nose bollards
    b.box(-3.6, 3.6, 0.0, 0.75, -6.5, 6.5, "ConcreteBase")
    for bz in (-5.6, 5.6):
        b.cyl((0.0, 2.25, bz), (0, 1, 0), 0.42, 0.42, 3.0, 8, "HazardYellow")
    # Compact glass-walled toll cabin (5.2W x 8.4L x 9.6H)
    b.box(-2.6, 2.6, 0.75, 3.8, -4.2, 4.2, "GalvSteel")
    b.box(-2.5, 2.5, 3.8, 8.0, -4.1, 4.1, "WindowGlass")
    for cx in (-2.6, 2.3):
        for cz in (-4.2, 3.9):
            b.box(cx, cx + 0.3, 3.8, 8.8, cz, cz + 0.3, "DarkSteel")
    b.box(-3.4, 3.4, 8.2, 9.4, -5.0, 5.0, "DarkSteel")
    b.box(-3.5, 3.5, 8.5, 9.1, -5.1, -4.9, "HazardYellow")
    # Glowing green "OPEN" lane indicator above booth (-Z)
    b.box(-1.4, 1.4, 9.4, 11.2, -4.6, -3.8, "DarkSteel")
    b.box(-1.1, 1.1, 9.65, 10.95, -4.72, -4.55, "GreenGlow")
    # Raised yellow/white toll barrier arm extending over adjacent lane (+X)
    b.box(3.2, 4.2, 0.75, 3.8, -0.6, 0.6, "HazardYellow")
    b.sloped_x(3.7, 9.2, 3.5, 10.8, 0.35, -0.18, 0.18, "HazardYellow")
    obj = b.build(col)

    cb = BridgeBuilder("MT_Gemini_HighwayTollBooth_Col")
    cb.box(-3.6, 4.2, 0.0, 11.2, -6.5, 6.5, "DarkSteel")
    return obj, cb.build(col)


def build_concrete_culvert_pipe(col):
    b = BridgeBuilder("MT_Gemini_ConcreteCulvertPipe")
    # Precast concrete highway drainage headwall & angled wing walls
    b.box(-5.5, 5.5, 0.0, 5.8, -0.6, 1.2, "ConcreteBase")
    b.box(-5.8, 5.8, 5.6, 6.2, -0.8, 1.4, "ConcreteBase")
    for sx in (-5.5, 4.7):
        b.box(sx, sx + 0.8, 0.0, 4.2, -3.6, -0.6, "ConcreteBase")
    # Large corrugated concrete/steel culvert pipe opening (-Z) + protective trash grate bars
    b.cyl((0.0, 2.5, 1.8), (0, 0, 1), 2.35, 2.35, 5.2, 14, "ConcreteBase")
    b.cyl((0.0, 2.5, -0.58), (0, 0, 1), 1.95, 1.95, 0.45, 14, "DarkSteel")
    for gx in (-1.2, -0.4, 0.4, 1.2):
        b.box(gx - 0.08, gx + 0.08, 0.6, 4.4, -0.88, -0.70, "GalvSteel")
    obj = b.build(col)

    cb = BridgeBuilder("MT_Gemini_ConcreteCulvertPipe_Col")
    cb.box(-5.8, 5.8, 0.0, 6.2, -3.6, 4.4, "DarkSteel")
    return obj, cb.build(col)


def build_canyon_overlook_deck(col):
    b = BridgeBuilder("MT_Gemini_CanyonOverlookDeck")
    # Elevated timber scenic overlook platform (16W x 10D) on steel support piers
    for px in (-6.8, 0.0, 6.8):
        for pz in (-4.2, 4.2):
            b.box(px - 0.45, px + 0.45, -2.0, 0.85, pz - 0.45, pz + 0.45, "DarkSteel")
    b.box(-8.0, 8.0, 0.85, 1.35, -5.0, 5.0, "TimberWood")
    # Perimeter timber/steel safety railing (open entry along +Z rear)
    b.box(-8.0, 8.0, 4.15, 4.45, -5.0, -4.6, "TimberWood")
    b.box(-8.0, -7.6, 4.15, 4.45, -5.0, 5.0, "TimberWood")
    b.box( 7.6,  8.0, 4.15, 4.45, -5.0, 5.0, "TimberWood")
    for rx in (-7.8, -3.9, 0.0, 3.9, 7.8):
        b.box(rx - 0.22, rx + 0.22, 1.35, 4.45, -4.95, -4.65, "DarkSteel")
    # Coin-operated scenic binocular tower & rustic canyon map plaque
    b.cyl((-3.2, 3.2, -3.6), (0, 1, 0), 0.16, 0.14, 3.8, 8, "GalvSteel")
    b.box(-3.65, -2.75, 4.95, 5.55, -4.35, -3.15, "GalvSteel")
    b.box(2.2, 5.8, 2.8, 4.4, -4.55, -3.85, "WeatheredWood")
    b.box(2.4, 5.6, 3.0, 4.2, -4.62, -4.48, "SignWhite")
    obj = b.build(col)

    cb = BridgeBuilder("MT_Gemini_CanyonOverlookDeck_Col")
    cb.box(-8.0, 8.0, 0.0, 1.35, -5.0, 5.0, "DarkSteel")
    cb.box(-8.0, 8.0, 1.35, 4.45, -5.0, -4.6, "DarkSteel")
    cb.box(-8.0, -7.6, 1.35, 4.45, -5.0, 5.0, "DarkSteel")
    cb.box( 7.6,  8.0, 1.35, 4.45, -5.0, 5.0, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_BridgesCrossings"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_BridgesCrossings_Batch24")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_steel_truss_bridge(col),
        build_timber_creek_bridge(col),
        build_railroad_crossing_gate(col),
        build_highway_toll_booth(col),
        build_concrete_culvert_pipe(col),
        build_canyon_overlook_deck(col),
    ]

    print("\n=== MT_Gemini_BridgesCrossings_Batch24_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_BridgesCrossings_Batch24.blend"))


if __name__ == "__main__":
    main()
