"""Wrecked versions of the road cars, built from car_kit: crumpled nose, sagging roof, dented panels, no glass or lamps, rust paint.
Usage:
  NARROW=1 python3 tools/art/wreck_kit.py OUTDIR [Car ...]   -> Wreck_<Car>_<Part>.obj + wrecks_sheet.png
  blender --background --python tools/art/wreck_kit.py -- --sheet OUT.png [--cars Coupe,Pickup,Cruiser]
Wrecks keep the car's wheel arches, so the game's wheels (or none, on blocks) still fit."""
import argparse
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402
import scene_kit as sk  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

RUST = [(0.38, 0.17, 0.1), (0.3, 0.3, 0.32), (0.45, 0.4, 0.3), (0.28, 0.14, 0.1)]

# Three damage tiers per wreck (G23): light fender bend, medium crush, heavy totalled collapse.
DAMAGE_TIERS = (
    ("D1", 0.28, 0.18, 0.68, 0.14, 0.045),
    ("D2", 0.55, 0.35, 0.55, 0.35, 0.09),
    ("D3", 0.88, 0.60, 0.38, 0.55, 0.14),
)


def deform(obj, seed, level, crush_start=0.55, sag=0.35, jitter=0.09):
    rnd = random.Random(seed)
    me = obj.data
    zs = [v.co.y for v in me.vertices]  # blender y is game -z (front is negative game z, so blender +y)
    ymax = max(zs)
    ymin = min(zs)
    dx, dy = rnd.uniform(-0.6, 0.6), rnd.uniform(0, 6.28)
    span = max(0.05, 1.0 - crush_start)
    for v in me.vertices:
        t = (v.co.y - ymin) / (ymax - ymin + 1e-6)  # 0 at the tail, 1 at the nose
        crush = max(0.0, t - crush_start) / span
        v.co.y -= crush * level * 1.6  # nose pushed back
        v.co.z -= crush * level * 0.55 * (0.5 + 0.5 * math.sin(v.co.x * 1.3 + dy))  # nose sags unevenly
        v.co.x += crush * dx * level * 0.5
        # roof sag over the cabin, tail dent
        if v.co.z > 1.2:
            v.co.z -= level * sag * (1 - abs(t - 0.45) * 2.0 if abs(t - 0.45) < 0.5 else 0)
        n = jitter * level
        v.co += Vector((rnd.uniform(-n, n), rnd.uniform(-n, n), rnd.uniform(-n, n)))


def _ensure_uv_and_materials(obj, mat=None, label=None):
    """Recompute box-projected [0, 1] UVs after deformation/decimation and keep non-null material slots."""
    while obj.data.uv_layers:
        obj.data.uv_layers.remove(obj.data.uv_layers[0])
    meta = ck.ensure_uv_and_materials(obj, mat)
    return ck.verify_uv_bounds(obj, label or obj.name) if meta else meta


def build(name, car, seed, out, variant=None):
    suffix, body_lvl, trim_lvl, crush_start, sag, jitter = variant if variant else ("", 0.55, 0.35, 0.55, 0.35, 0.09)
    export_name = f"{name}{suffix}"
    objs = ck.build_car(export_name, car, clear=False)
    keep = {}
    for key in ("Body", "Trim", "Interior"):
        if key in objs:
            keep[key] = objs[key]
    for key, obj in list(objs.items()):
        if key not in keep:
            bpy.data.objects.remove(obj, do_unlink=True)
    deform(keep["Body"], seed, body_lvl, crush_start, sag, jitter)
    ck.clean_mesh(keep["Body"], smooth=True)
    if "Trim" in keep:
        deform(keep["Trim"], seed + 1, trim_lvl, crush_start, sag * 0.75, jitter * 0.75)
        ck.clean_mesh(keep["Trim"], smooth=True)
        _ensure_uv_and_materials(keep["Trim"], label=f"Wreck_{export_name}_Trim")
    if "Interior" in keep:
        ck.clean_mesh(keep["Interior"])
        _ensure_uv_and_materials(keep["Interior"], label=f"Wreck_{export_name}_Interior")
    rust_mat = ck.material("rust", RUST[seed % len(RUST)], 0.9, 0.2)
    keep["Body"].data.materials.clear()
    keep["Body"].data.materials.append(rust_mat)
    _ensure_uv_and_materials(keep["Body"], rust_mat, label=f"Wreck_{export_name}_Body")
    tri = ck.export({f"{export_name}_{k}": o for k, o in keep.items()}, out, "Wreck")
    # a cheap background version: body only, decimated to about a third
    lite = keep["Body"].copy()
    lite.data = keep["Body"].data.copy()
    lite.name = f"{export_name}_Lite"
    bpy.context.scene.collection.objects.link(lite)
    mod = lite.modifiers.new("d", "DECIMATE")
    mod.ratio = 0.3
    bpy.context.view_layer.objects.active = lite
    bpy.ops.object.modifier_apply(modifier="d")
    ck.clean_mesh(lite, smooth=True)
    _ensure_uv_and_materials(lite, rust_mat, label=f"Wreck_{export_name}_Lite")
    tri += ck.export({f"{export_name}_Lite": lite}, out, "Wreck")
    bpy.data.objects.remove(lite, do_unlink=True)
    return keep, tri


def main(out, names):
    os.makedirs(out, exist_ok=True)
    cars = {n: ck.CARS[n] for n in names}
    placed = []
    ck.reset()
    for i, (n, car) in enumerate(cars.items()):
        keep, tri = build(n, car, i + 2, out)
        print(n, "wreck triangles", tri)
        placed.append(keep)
        if os.environ.get("WRECK_VARIANTS", "1") == "1":
            for v_idx, tier in enumerate(DAMAGE_TIERS):
                v_keep, v_tri = build(n, car, i + 11 + v_idx * 7, out, variant=tier)
                print(f"{n}{tier[0]}", "wreck triangles", v_tri)
                if os.environ.get("NOPREVIEW") == "1":
                    for o in v_keep.values():
                        bpy.data.objects.remove(o, do_unlink=True)
    # sheet: line the wrecks up on blocks
    if os.environ.get("NOPREVIEW") == "1":
        return
    for i, keep in enumerate(placed):
        for o in keep.values():
            o.location = Vector(ck.B(-28 + i * 14, 0.0, 0.0))
            o.rotation_euler[2] = math.radians(20 - i * 15)
    world = bpy.data.worlds.new("w")
    if getattr(world, "node_tree", None) is None:
        world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.72, 0.76, 0.82, 1)
    bpy.context.scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (0.9, 0.3, 0.6)
    bpy.context.scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=300, location=ck.B(0, -1.8, 0))
    bpy.context.object.data.materials.append(ck.material("dirt", (0.45, 0.36, 0.28), 0.95))
    sk.render(os.path.join(out, "wrecks_sheet.png"), 1800, 700, ck.B(10, 12, -46), ck.B(0, 0.5, 0), lens=34, samples=48)


def render_sheet(sheet_path, cars=None, samples=24, wrecks_dir=None, lod_dir=None):
    """Render a side-by-side contact sheet of representative wrecks (D1, base, D2, D3, Lite, LOD) from exported OBJs."""
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    wrecks_dir = wrecks_dir or os.path.join(repo_root, "assets", "meshes", "wrecks")
    lod_dir = lod_dir or os.path.join(repo_root, "assets", "meshes", "lod")
    car_names = cars or ["Coupe", "Pickup", "Cruiser"]

    ck.reset()
    rust_mat = ck.material("wreck_rust", (0.46, 0.22, 0.14), 0.85, 0.18)
    trim_mat = ck.material("wreck_trim", (0.14, 0.14, 0.16), 0.78, 0.1)
    int_mat = ck.material("wreck_int", (0.10, 0.09, 0.09), 0.9, 0.0)
    lite_mat = ck.material("wreck_lite", (0.52, 0.34, 0.22), 0.82, 0.18)
    lod_mat = ck.material("wreck_lod", (0.58, 0.44, 0.32), 0.78, 0.2)
    mat_by_part = {"Body": rust_mat, "Trim": trim_mat, "Interior": int_mat, "Lite": lite_mat, "LOD": lod_mat}

    columns = [
        ("D1", ("Body", "Trim", "Interior"), wrecks_dir),
        ("", ("Body", "Trim", "Interior"), wrecks_dir),
        ("D2", ("Body", "Trim", "Interior"), wrecks_dir),
        ("D3", ("Body", "Trim", "Interior"), wrecks_dir),
        ("Lite", ("Lite",), wrecks_dir),
        ("LOD", ("LOD",), lod_dir),
    ]
    spacing_x = 12.5
    spacing_z = 26.0
    cols = len(columns)
    rows = len(car_names)
    min_y_seen = -1.25

    for r_idx, car_name in enumerate(car_names):
        z_off = (r_idx - (rows - 1) * 0.5) * spacing_z
        for c_idx, (col_tag, parts, src_dir) in enumerate(columns):
            x_off = (c_idx - (cols - 1) * 0.5) * spacing_x
            kit_suffix = "" if col_tag in ("", "Lite", "LOD") else col_tag
            kit_prefix = f"Wreck_{car_name}{kit_suffix}"
            for part in parts:
                obj_path = os.path.join(src_dir, f"{kit_prefix}_{part}.obj")
                if not os.path.isfile(obj_path):
                    raise FileNotFoundError(f"Missing wreck OBJ for sheet: {obj_path}")
                bpy.ops.wm.obj_import(filepath=obj_path, forward_axis="NEGATIVE_Z", up_axis="Y")
                for o in bpy.context.selected_objects:
                    bpy.context.view_layer.objects.active = o
                    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
                    if o.data.vertices:
                        min_y_seen = min(min_y_seen, min(v.co.z for v in o.data.vertices))
                    o.location = Vector(ck.B(x_off, 0.0, z_off))
                    o.rotation_euler[2] = math.radians(-18)
                    o.data.materials.clear()
                    o.data.materials.append(mat_by_part[part])
                    _ensure_uv_and_materials(o, mat_by_part[part])

    world = bpy.data.worlds.new("w")
    if getattr(world, "node_tree", None) is None:
        world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.74, 0.78, 0.84, 1)
    bpy.context.scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.4
    sun.rotation_euler = (0.85, 0.25, 0.65)
    bpy.context.scene.collection.objects.link(sun)

    ground_y = min_y_seen - 0.02
    bpy.ops.mesh.primitive_plane_add(size=360, location=ck.B(0, ground_y, 0))
    bpy.context.object.data.materials.append(ck.material("dirt", (0.42, 0.36, 0.30), 0.95))

    os.makedirs(os.path.dirname(os.path.abspath(sheet_path)), exist_ok=True)
    sk.render(sheet_path, 1920, 1080, ck.B(-12, 36, -96), ck.B(0, 0.0, 2), lens=34, samples=samples)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    if "--sheet" in args:
        parser = argparse.ArgumentParser(description="Render wreck variant & LOD contact sheet.")
        parser.add_argument("--sheet", required=True, help="Output PNG path")
        parser.add_argument("--cars", default="Coupe,Pickup,Cruiser", help="Comma-separated car classes")
        parser.add_argument("--samples", type=int, default=24)
        parsed = parser.parse_args(args)
        cars = [c.strip() for c in parsed.cars.split(",") if c.strip()]
        render_sheet(parsed.sheet, cars=cars, samples=parsed.samples)
    else:
        main(args[0] if args else "wrecks_out", args[1:] or ["Hatchback", "Sedan", "Coupe", "Wagon", "Muscle", "Pickup", "Van", "Trail", "Cruiser"])
