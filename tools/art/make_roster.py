"""Showroom render of the whole narrow car roster in two rows, three-quarter view, to judge the cars side by side.
Usage (crop the result to the cars, they sit in the upper middle): NARROW=1 python3 tools/art/make_roster.py OUT.png [yaw]   (about 6 to 10 minutes on CPU)"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402
import scene_kit as sk  # noqa: E402
import bpy  # noqa: E402

ROW1 = ["Hatchback", "Sedan", "Coupe", "Muscle", "Cruiser", "Supercar", "Roadster"]
ROW2 = ["Wagon", "Van", "Pickup", "CrewCab", "Trail", "Crawler", "BoxTruck"]
ROW3 = ["HotRod", "DuneBuggy", "UTV", "RallyWagon", "Lowrider"]


def main(out, yaw=235.0, cars=None, samples=48, width=2000, height=1200):
    ck.reset()
    sk.sky(top=(0.55, 0.65, 0.8), mid=(0.8, 0.8, 0.82), horizon=(0.95, 0.9, 0.82))
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0))
    bpy.context.object.data.materials.append(ck.material("floor", (0.55, 0.55, 0.56), 0.5))
    rows = ([cars[i : i + 7] for i in range(0, len(cars), 7)] if cars else [ROW1, ROW2, ROW3])
    for row, names in enumerate(rows):
        for i, n in enumerate(names):
            sk.car(n, (-44 + i * 15.5, 24 - row * 22, 0), yaw)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (0.9, 0.3, 0.6)
    bpy.context.scene.collection.objects.link(sun)
    sk.render(out, width, height, (0, -118, 50), (0, 0, 3), lens=34, samples=samples)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    parser = argparse.ArgumentParser(description="Render showroom narrow car roster.")
    parser.add_argument("out", nargs="?", default="roster.png")
    parser.add_argument("yaw", nargs="?", type=float, default=235.0)
    parser.add_argument("--cars", default="", help="Optional comma-separated car subset")
    parser.add_argument("--samples", type=int, default=48)
    parser.add_argument("--width", type=int, default=2000)
    parser.add_argument("--height", type=int, default=1200)
    parsed = parser.parse_args(args)
    subset = [c.strip() for c in parsed.cars.split(",") if c.strip()] or None
    main(parsed.out, yaw=parsed.yaw, cars=subset, samples=parsed.samples, width=parsed.width, height=parsed.height)
