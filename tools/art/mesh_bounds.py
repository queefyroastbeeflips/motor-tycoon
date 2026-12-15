"""Prints the Luau GEOMETRY table for Config/CarMeshes: per car/kit part, OBJ bounding-box size and centre in studs.
A Roblox MeshPart pivots at its bounding-box centre, so the game places each part at chassis.CFrame * CFrame.new(centre).
Usage: python3 tools/art/mesh_bounds.py [assets/meshes/cars] [--check]"""
import collections
import glob
import math
import os
import sys


def measure_folder(root):
    if not os.path.isdir(root):
        raise FileNotFoundError(f"Mesh folder not found: {root}")
    kits = collections.defaultdict(dict)
    files = sorted(glob.glob(os.path.join(root, "*_*.obj")))
    for f in files:
        kit, part = os.path.basename(f)[:-4].rsplit("_", 1)
        v = []
        with open(f, "r", encoding="utf-8", errors="replace") as fh:
            for line in fh:
                if line.startswith("v "):
                    coords = tuple(map(float, line.split()[1:4]))
                    if len(coords) != 3 or not all(math.isfinite(c) for c in coords):
                        raise ValueError(f"Non-finite vertex in {f}: {line.strip()}")
                    v.append(coords)
        if not v:
            raise ValueError(f"Empty mesh (no vertices): {f}")
        mn = [min(c) for c in zip(*v)]
        mx = [max(c) for c in zip(*v)]
        kits[kit][part] = ([b - a for a, b in zip(mn, mx)], [(a + b) / 2 for a, b in zip(mn, mx)])
    return kits


def format_geometry(root):
    kits = measure_folder(root)
    lines = ["local GEOMETRY = {"]
    for kit, parts in kits.items():
        lines.append(f"\t{kit} = {{")
        for part, (s, c) in parts.items():
            lines.append(f"\t\t{part} = {{ size = Vector3.new({s[0]:.2f}, {s[1]:.2f}, {s[2]:.2f}), center = Vector3.new({c[0]:.2f}, {c[1]:.2f}, {c[2]:.2f}) }},")
        lines.append("\t},")
    lines.append("}")
    return "\n".join(lines)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    check = "--check" in argv
    paths = [a for a in argv if not a.startswith("-")]
    root = paths[0] if paths else "assets/meshes/cars"
    print(format_geometry(root))
    if check:
        kits = measure_folder(root)
        total = sum(len(p) for p in kits.values())
        print(f"-- OK: {len(kits)} kits, {total} OBJs verified (non-empty, finite bounds)")
