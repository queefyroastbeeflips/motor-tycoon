"""Wrecked versions of the road cars, built from car_kit: crumpled nose, sagging roof, dented panels, no glass or lamps, rust paint.
Usage: NARROW=1 python3 tools/art/wreck_kit.py OUTDIR [Car ...]   -> Wreck_<Car>_<Part>.obj + wrecks_sheet.png
Wrecks keep the car's wheel arches, so the game's wheels (or none, on blocks) still fit."""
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
    if "Trim" in keep:
        deform(keep["Trim"], seed + 1, trim_lvl, crush_start, sag * 0.75, jitter * 0.75)
    keep["Body"].data.materials.clear()
    keep["Body"].data.materials.append(ck.material("rust", RUST[seed % len(RUST)], 0.9, 0.2))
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


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    main(args[0] if args else "wrecks_out", args[1:] or ["Hatchback", "Sedan", "Coupe", "Wagon", "Muscle", "Pickup", "Van", "Trail", "Cruiser"])
