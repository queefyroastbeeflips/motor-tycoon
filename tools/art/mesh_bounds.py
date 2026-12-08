"""Prints the Luau GEOMETRY table for Config/CarMeshes: per car part, OBJ bounding-box size and centre in studs.
A Roblox MeshPart pivots at its bounding-box centre, so the game places each part at chassis.CFrame * CFrame.new(centre).
Usage: python3 tools/art/mesh_bounds.py [assets/meshes/cars]"""
import glob, os, sys, collections

root = sys.argv[1] if len(sys.argv) > 1 else "assets/meshes/cars"
cars = collections.defaultdict(dict)
for f in sorted(glob.glob(os.path.join(root, "*_*.obj"))):
    car, part = os.path.basename(f)[:-4].split("_", 1)
    v = [tuple(map(float, l.split()[1:4])) for l in open(f) if l.startswith("v ")]
    mn = [min(c) for c in zip(*v)]
    mx = [max(c) for c in zip(*v)]
    cars[car][part] = ([b - a for a, b in zip(mn, mx)], [(a + b) / 2 for a, b in zip(mn, mx)])
print("local GEOMETRY = {")
for car, parts in cars.items():
    print(f"\t{car} = {{")
    for part, (s, c) in parts.items():
        print(f"\t\t{part} = {{ size = Vector3.new({s[0]:.2f}, {s[1]:.2f}, {s[2]:.2f}), center = Vector3.new({c[0]:.2f}, {c[1]:.2f}, {c[2]:.2f}) }},")
    print("\t},")
print("}")
