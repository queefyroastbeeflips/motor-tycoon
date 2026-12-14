#!/usr/bin/env python3
"""Motor Tycoon — Batch 11 (Salvageable Scrap & Collectible Car Parts Pack, Blender 5.3).

Builds 6 release-ready low-poly haulable/restorable salvage parts (1 unit = 1 stud, +Y up, -Z forward, pivot at ground center):
  1. MT_Gemini_V8EngineBlock   (V8 cast-iron block, angled twin valve covers, intake manifold, chrome air cleaner & belt pulleys)
  2. MT_Gemini_TransmissionBox (Aluminum bellhousing, ribbed gearbox case, shifter turret & rear driveshaft yoke)
  3. MT_Gemini_SalvageCarDoor  (Weathered-red car door with recessed window frame, tinted glass, side mirror & chrome handle)
  4. MT_Gemini_CarHoodPanel    (Sculpted classic muscle hood with raised cowl scoop, chrome vents & underside bracing)
  5. MT_Gemini_ExhaustMuffler  (Dual-pipe rusted exhaust assembly with oval muffler canister, catalytic box & twin chrome tips)
  6. MT_Gemini_CopperWireSpool (Heavy timber cable reel wound with gleaming copper wire & steel hub flange)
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
    "CastIron":       (0.22, 0.24, 0.28, 0.62, 0.65),
    "ValveRed":       (0.72, 0.16, 0.14, 0.44, 0.22),
    "AluminumAlloy":  (0.68, 0.71, 0.75, 0.34, 0.85),
    "ChromeMetal":    (0.84, 0.86, 0.90, 0.18, 0.95),
    "DarkSteel":      (0.14, 0.15, 0.19, 0.56, 0.58),
    "RustMetal":      (0.54, 0.28, 0.16, 0.78, 0.38),
    "BodyBlue":       (0.24, 0.42, 0.64, 0.46, 0.22),
    "WindowGlass":    (0.46, 0.66, 0.76, 0.16, 0.12),
    "CopperWire":     (0.82, 0.44, 0.20, 0.32, 0.88),
    "SpoolWood":      (0.58, 0.42, 0.24, 0.80, 0.00),
    "DarkRubber":     (0.09, 0.09, 0.10, 0.88, 0.00),
    "BrassAccent":    (0.82, 0.66, 0.22, 0.34, 0.82),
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


class PartBuilder:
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


def build_v8_engine_block(col):
    b = PartBuilder("MT_Gemini_V8EngineBlock")
    # Oil pan sump + cast-iron V8 lower block
    b.box(-0.95, 0.95, 0.0, 0.55, -1.55, 1.45, "DarkSteel")
    b.box(-1.15, 1.15, 0.55, 1.45, -1.65, 1.65, "CastIron")
    # Angled twin V8 cylinder banks & bright red valve covers
    b.sloped_x(-1.85, -0.45, 2.05, 1.45, 0.65, -1.55, 1.55, "CastIron")
    b.sloped_x( 0.45,  1.85, 1.45, 2.05, 0.65, -1.55, 1.55, "CastIron")
    b.sloped_x(-1.92, -0.78, 2.42, 1.98, 0.34, -1.48, 1.48, "ValveRed")
    b.sloped_x( 0.78,  1.92, 1.98, 2.42, 0.34, -1.48, 1.48, "ValveRed")
    # Exhaust header manifolds along both sides
    for sx in (-1.95, 1.95):
        b.cyl((sx, 1.25, 0.0), (0, 0, 1), 0.16, 0.16, 2.9, 8, "RustMetal")
        for pz in (-1.05, -0.35, 0.35, 1.05):
            b.box(sx - 0.18, sx + 0.18, 1.25, 1.72, pz - 0.12, pz + 0.12, "RustMetal")
    # Aluminum intake manifold + carburetor + round chrome air cleaner
    b.box(-0.75, 0.75, 1.55, 2.15, -1.35, 1.35, "AluminumAlloy")
    b.box(-0.45, 0.45, 2.15, 2.55, -0.45, 0.45, "BrassAccent")
    b.cyl((0.0, 2.82, 0.0), (0, 1, 0), 0.88, 0.88, 0.46, 14, "ChromeMetal")
    b.cyl((0.0, 3.08, 0.0), (0, 1, 0), 0.14, 0.10, 0.12, 8, "BrassAccent")
    # Front crank & water-pump pulleys + rubber drive belt (-Z front)
    b.cyl((0.0, 0.85, -1.82), (0, 0, 1), 0.42, 0.42, 0.28, 10, "DarkSteel")
    b.cyl((0.0, 1.65, -1.80), (0, 0, 1), 0.30, 0.30, 0.24, 10, "ChromeMetal")
    b.cyl((0.88, 1.48, -1.78), (0, 0, 1), 0.22, 0.22, 0.22, 8, "AluminumAlloy")
    b.box(-0.34, 0.34, 0.78, 1.72, -1.88, -1.76, "DarkRubber")
    # Rear flywheel disc (+Z)
    b.cyl((0.0, 0.95, 1.78), (0, 0, 1), 0.82, 0.82, 0.22, 12, "DarkSteel")
    obj = b.build(col)

    cb = PartBuilder("MT_Gemini_V8EngineBlock_Col")
    cb.box(-2.05, 2.05, 0.0, 3.12, -1.96, 1.90, "DarkSteel")
    return obj, cb.build(col)


def build_transmission_box(col):
    b = PartBuilder("MT_Gemini_TransmissionBox")
    # Bellhousing cone at front (-Z)
    b.cyl((0.0, 1.05, -1.45), (0, 0, 1), 0.98, 0.62, 1.15, 12, "AluminumAlloy")
    b.cyl((0.0, 1.05, -2.02), (0, 0, 1), 1.05, 1.05, 0.14, 12, "DarkSteel")  # mount flange
    # Main ribbed aluminum gearbox case
    b.box(-0.68, 0.68, 0.38, 1.68, -0.88, 0.92, "AluminumAlloy")
    for gz in (-0.55, -0.10, 0.35, 0.75):
        b.box(-0.76, 0.76, 0.44, 1.62, gz - 0.07, gz + 0.07, "CastIron")
    # Bottom sump pan & drain bolt
    b.box(-0.62, 0.62, 0.0, 0.38, -0.82, 0.86, "DarkSteel")
    # Tailshaft housing + rear driveshaft output yoke (+Z)
    b.cyl((0.0, 0.98, 1.65), (0, 0, 1), 0.48, 0.32, 1.48, 10, "AluminumAlloy")
    b.cyl((0.0, 0.98, 2.55), (0, 0, 1), 0.22, 0.22, 0.45, 8, "ChromeMetal")
    b.box(-0.28, 0.28, 0.74, 1.22, 2.68, 2.95, "DarkSteel")
    # Top shifter turret + lever + rubber knob
    b.box(-0.34, 0.34, 1.68, 2.05, 0.25, 0.95, "CastIron")
    b.cyl((0.0, 2.55, 0.65), (0, 0.94, 0.34), 0.08, 0.07, 1.15, 8, "ChromeMetal")
    b.cyl((0.0, 3.12, 0.85), (0, 1, 0), 0.18, 0.18, 0.28, 10, "DarkRubber")
    obj = b.build(col)

    cb = PartBuilder("MT_Gemini_TransmissionBox_Col")
    cb.box(-1.05, 1.05, 0.0, 3.26, -2.10, 2.95, "DarkSteel")
    return obj, cb.build(col)


def build_salvage_car_door(col):
    b = PartBuilder("MT_Gemini_SalvageCarDoor")
    # Standing upright on lower rocker edge (y=0..3.6, length along Z -2.2..2.2, thickness along X)
    b.box(-0.22, 0.22, 0.0, 2.05, -2.25, 2.15, "ValveRed")
    # Side body molding strip & lower rust scuff patch
    b.box(-0.28, 0.26, 0.92, 1.12, -2.22, 2.12, "ChromeMetal")
    b.box(-0.25, 0.24, 0.0, 0.36, -1.85, 1.65, "RustMetal")
    # Upper window frame pillars (A-pillar front sloped, B-pillar rear vertical, top rail)
    b.box(-0.16, 0.16, 2.05, 3.55, 1.88, 2.15, "ValveRed")                  # rear B-pillar
    b.box(-0.16, 0.16, 3.35, 3.58, -1.15, 2.15, "ValveRed")                 # top roof rail
    b.box(-0.16, 0.16, 2.05, 3.55, -1.45, -1.10, "ValveRed")                # front vent pillar
    # Half-rolled tinted window glass
    b.box(-0.05, 0.05, 2.05, 3.05, -1.10, 1.88, "WindowGlass")
    # Exterior chrome pull handle & keyhole (-X outer face)
    b.box(-0.36, -0.22, 1.56, 1.74, 1.10, 1.72, "ChromeMetal")
    # Side-view wing mirror on front corner
    b.box(-0.48, -0.18, 2.08, 2.24, -1.65, -1.35, "DarkSteel")
    b.box(-0.88, -0.44, 2.05, 2.52, -1.78, -1.28, "ValveRed")
    b.box(-0.84, -0.48, 2.10, 2.46, -1.28, -1.22, "ChromeMetal")
    # Interior dark vinyl armrest & door card (+X inner face)
    b.box(0.22, 0.34, 0.35, 1.82, -1.95, 1.85, "DarkSteel")
    b.box(0.34, 0.52, 1.05, 1.28, -0.65, 1.15, "DarkRubber")
    obj = b.build(col)

    cb = PartBuilder("MT_Gemini_SalvageCarDoor_Col")
    cb.box(-0.88, 0.52, 0.0, 3.58, -2.25, 2.15, "DarkSteel")
    return obj, cb.build(col)


def build_car_hood_panel(col):
    b = PartBuilder("MT_Gemini_CarHoodPanel")
    # Flat-lying classic muscle hood (5.2 wide x 5.0 long, slight crown)
    b.box(-2.60, 2.60, 0.18, 0.44, -2.50, 2.50, "BodyBlue")
    # Underside dark structural X-bracing frame
    b.box(-2.45, 2.45, 0.0, 0.18, -2.35, -2.05, "DarkSteel")
    b.box(-2.45, 2.45, 0.0, 0.18,  2.05,  2.35, "DarkSteel")
    b.box(-2.45, -2.15, 0.0, 0.18, -2.05, 2.05, "DarkSteel")
    b.box( 2.15,  2.45, 0.0, 0.18, -2.05, 2.05, "DarkSteel")
    b.box(-0.22,  0.22, 0.0, 0.18, -2.05, 2.05, "DarkSteel")
    # Sculpted raised cowl-induction hood scoop in center
    b.box(-1.05, 1.05, 0.44, 0.86, -1.45, 2.15, "BodyBlue")
    b.box(-0.92, 0.92, 0.48, 0.78, -1.58, -1.42, "DarkSteel")               # front intake grille
    b.box(-0.85, 0.85, 0.86, 0.92, -1.30, 2.05, "ChromeMetal")              # center chrome spear
    # Twin hood latch pins & side louver vents
    for sx in (-1.95, 1.95):
        b.cyl((sx, 0.48, -2.10), (0, 1, 0), 0.14, 0.14, 0.10, 8, "ChromeMetal")
        b.box(sx - 0.35, sx + 0.35, 0.44, 0.54, 0.35, 1.45, "DarkSteel")
    obj = b.build(col)

    cb = PartBuilder("MT_Gemini_CarHoodPanel_Col")
    cb.box(-2.60, 2.60, 0.0, 0.92, -2.50, 2.50, "DarkSteel")
    return obj, cb.build(col)


def build_exhaust_muffler(col):
    b = PartBuilder("MT_Gemini_ExhaustMuffler")
    # Front twin exhaust downpipes + catalytic converter box (-Z)
    for px in (-0.55, 0.55):
        b.cyl((px, 0.48, -2.10), (0, 0, 1), 0.15, 0.15, 1.85, 8, "RustMetal")
        b.cyl((px, 0.48, -3.05), (0, 0, 1), 0.24, 0.24, 0.12, 8, "DarkSteel")  # mount flange
    b.box(-0.92, 0.92, 0.22, 0.76, -1.25, -0.35, "RustMetal")               # catalytic box
    # Mid resonator pipe + large ribbed oval muffler canister
    b.cyl((0.0, 0.48, -0.05), (0, 0, 1), 0.18, 0.18, 0.75, 8, "RustMetal")
    b.box(-1.15, 1.15, 0.08, 0.92, 0.25, 2.15, "AluminumAlloy")
    for mz in (0.55, 1.20, 1.85):
        b.box(-1.20, 1.20, 0.04, 0.96, mz - 0.08, mz + 0.08, "RustMetal")
    # Twin polished chrome tailpipe tips (+Z)
    for tx in (-0.62, 0.62):
        b.cyl((tx, 0.48, 2.75), (0, 0, 1), 0.18, 0.20, 1.25, 10, "ChromeMetal")
        b.cyl((tx, 0.48, 3.38), (0, 0, 1), 0.14, 0.14, 0.06, 10, "DarkSteel")
    obj = b.build(col)

    cb = PartBuilder("MT_Gemini_ExhaustMuffler_Col")
    cb.box(-1.20, 1.20, 0.0, 0.96, -3.12, 3.42, "DarkSteel")
    return obj, cb.build(col)


def build_copper_wire_spool(col):
    b = PartBuilder("MT_Gemini_CopperWireSpool")
    # Upright heavy industrial wooden cable reel (radius 1.75, width 2.2 along X)
    # Left & right timber flange discs
    for sx in (-1.02, 1.02):
        b.cyl((sx, 1.75, 0.0), (1, 0, 0), 1.75, 1.75, 0.28, 16, "SpoolWood")
        b.cyl((sx, 1.75, 0.0), (1, 0, 0), 0.55, 0.55, 0.34, 10, "DarkSteel")  # hub plate
        b.cyl((sx, 1.75, 0.0), (1, 0, 0), 0.26, 0.26, 0.38, 8, "ChromeMetal") # axle bore
    # Thick gleaming wound copper wire coil drum with ribbed wraps
    b.cyl((0.0, 1.75, 0.0), (1, 0, 0), 1.38, 1.38, 1.76, 16, "CopperWire")
    for wx in (-0.68, -0.34, 0.0, 0.34, 0.68):
        b.cyl((wx, 1.75, 0.0), (1, 0, 0), 1.44, 1.44, 0.12, 16, "BrassAccent")
    # Loose trailing copper wire end clamped to rim
    b.cyl((0.92, 0.72, -1.25), (0, 0.45, -0.9), 0.09, 0.09, 0.95, 8, "CopperWire")
    # Anti-roll wooden chock wedges under reel so it sits cleanly on the ground
    for cz in (-0.85, 0.85):
        b.box(-1.12, 1.12, 0.0, 0.26, cz - 0.24, cz + 0.24, "DarkSteel")
    obj = b.build(col)

    cb = PartBuilder("MT_Gemini_CopperWireSpool_Col")
    cb.box(-1.20, 1.20, 0.0, 3.50, -1.75, 1.75, "DarkSteel")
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
    outdir = argv[0] if argv else "MT_Gemini_SalvageParts"
    parts_dir = os.path.join(outdir, "parts_by_material")
    os.makedirs(parts_dir, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = bpy.data.collections.new("MT_Gemini_SalvageParts_Batch11")
    bpy.context.scene.collection.children.link(col)

    builders = [
        build_v8_engine_block(col),
        build_transmission_box(col),
        build_salvage_car_door(col),
        build_car_hood_panel(col),
        build_exhaust_muffler(col),
        build_copper_wire_spool(col),
    ]

    print("\n=== MT_Gemini_SalvageParts_Batch11_Report ===")
    for obj, c_obj in builders:
        c_obj.hide_render = True
        export_obj(c_obj, os.path.join(outdir, f"{c_obj.name}.obj"))
        export_obj(obj, os.path.join(outdir, f"{obj.name}.obj"))
        export_material_parts(obj, parts_dir)
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        print(f"{obj.name}: {tris} tris | dims(X,Y,Z)=({d.x:.2f}, {d.z:.2f}, {d.y:.2f}) studs")

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(outdir, "MT_Gemini_SalvageParts_Batch11.blend"))


if __name__ == "__main__":
    main()
