"""Prints the Luau GEOMETRY table for Config/CarMeshes: per car part, OBJ bounding-box size and centre in studs.
A Roblox MeshPart pivots at its bounding-box centre, so the game places each part at chassis.CFrame * CFrame.new(centre).
Usage: python3 tools/art/mesh_bounds.py [assets/meshes/cars]"""
import collections
import glob
import os
import sys


def measure_folder(root):
    cars = collections.defaultdict(dict)
    for f in sorted(glob.glob(os.path.join(root, "*_*.obj"))):
        car, part = os.path.basename(f)[:-4].split("_", 1)
        with open(f) as fh:
            v = [tuple(map(float, l.split()[1:4])) for l in fh if l.startswith("v ")]
        if not v:
            continue
        mn = [min(c) for c in zip(*v)]
        mx = [max(c) for c in zip(*v)]
        cars[car][part] = ([b - a for a, b in zip(mn, mx)], [(a + b) / 2 for a, b in zip(mn, mx)])
    return cars


def format_geometry(root):
    cars = measure_folder(root)
    lines = ["local GEOMETRY = {"]
    for car, parts in cars.items():
        lines.append(f"\t{car} = {{")
        for part, (s, c) in parts.items():
            lines.append(f"\t\t{part} = {{ size = Vector3.new({s[0]:.2f}, {s[1]:.2f}, {s[2]:.2f}), center = Vector3.new({c[0]:.2f}, {c[1]:.2f}, {c[2]:.2f}) }},")
        lines.append("\t},")
    lines.append("}")
    return "\n".join(lines)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    root = argv[0] if argv else "assets/meshes/cars"
    print(format_geometry(root))
