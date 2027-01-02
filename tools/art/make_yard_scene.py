"""Junkyard scene render: the car meshes, wrecks and props together, to judge them as one set.
Usage: python3 tools/art/make_yard_scene.py OUT.png   (about 3 to 5 minutes on CPU)"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402
import prop_kit as pk  # noqa: E402
import scene_kit as sk  # noqa: E402
import bpy  # noqa: E402


def prop(name, x, y, yaw=0.0, scale=1.0):
    objs = list(pk.PROPS[name]().values())
    sk.move(objs, (x, y, 0), yaw, (scale, scale, scale))


def main(out, width=1800, height=1000, samples=48):
    ck.reset()
    rng = random.Random(11)
    sk.sky(strength=1.0)
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0))
    bpy.context.object.data.materials.append(ck.material("dirt", (0.42, 0.33, 0.24), 0.95))
    # back row: container wall, shack, crane
    for i in range(4):
        prop("Container", -30 + i * 20, 34, 90)
    prop("Shack", 34, 30, 180)
    prop("Crane", -46, 22, 40)
    prop("WaterTank", 52, 40)
    prop("Billboard", 0, 52, 180)
    # fence along the right
    for i in range(6):
        prop("FenceSection", -42 + i * 17, 46, 0)
    # cars: a few drivable ones in the front lot, wrecks heaped beyond
    names = ["Hatchback", "Sedan", "Muscle", "Pickup", "Wagon"]
    for i, n in enumerate(names):
        sk.car(n, (-26 + i * 13, -8, 0), 200 + rng.uniform(-18, 18), color=None)
    for i in range(5):
        prop("Wreck", -28 + i * 14, 12 + rng.uniform(-2, 2), rng.uniform(0, 360))
    prop("ScrapHeap", -8, 24, 20, 1.4)
    prop("CrushedCube", 12, 22, 30, 1.2)
    prop("CrushedCube", 15, 22, 10, 1.2)
    # work area
    prop("WorkBench", 30, 8, 90)
    prop("ToolChest", 36, 10, 90)
    prop("EngineHoist", 26, 0, 160)
    prop("FuelPump", 44, 4, 270)
    prop("StreetLamp", -36, 4, 0)
    prop("StreetLamp", 40, -6, 180)
    prop("JerseyBarrier", -14, -22, 0)
    prop("JerseyBarrier", 2, -22, 0)
    prop("JerseyBarrier", 18, -22, 0)
    for i in range(6):
        prop("Cone", -8 + i * 4, -18)
    prop("TyrePile", -40, 14)
    prop("TyreStack", -37, 18)
    prop("Barrel", 46, -2)
    prop("Barrel", 48, 0)
    prop("PipeStack", 54, 14, 90)
    prop("CableDrum", 56, 24, 30)
    prop("Pallet", 22, 22)
    prop("Crate", 24, 22)
    prop("JerryCan", 28, 20)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.4
    sun.rotation_euler = (1.0, 0.2, 0.9)
    bpy.context.scene.collection.objects.link(sun)
    sk.render(out, width, height, (0, -78, 34), (0, 16, 5), lens=32, samples=samples)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    positional = []
    width, height, samples = 1800, 1000, 48
    idx = 0
    while idx < len(args):
        a = args[idx]
        if a == "--samples" and idx + 1 < len(args):
            samples = int(args[idx + 1])
            idx += 2
        elif a == "--width" and idx + 1 < len(args):
            width = int(args[idx + 1])
            idx += 2
        elif a == "--height" and idx + 1 < len(args):
            height = int(args[idx + 1])
            idx += 2
        else:
            positional.append(a)
            idx += 1
    main(positional[0] if positional else "yard_scene.png", width=width, height=height, samples=samples)
