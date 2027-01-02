"""Rewrites the GEOMETRY and SEAT tables in src/shared/Config/CarMeshes.luau from assets/meshes/cars, work, cars_lite, cars_narrow_lite and cars_game_lite (via mesh_bounds.py and car_kit.py).
Lite sets get the suffix Lite (or GameLite for cars_game_lite) on the set name (TowTruckLite, SedanLite, PickupGameLite, ...), so SET_OF can point a vehicle at any of them.
Usage: python3 tools/art/update_car_meshes.py [--dry-run]   (keeps line endings; leaves IDS, SET_OF and LOOK alone)"""
import difflib
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import car_kit as ck  # noqa: E402
import mesh_bounds  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
dry_run = "--dry-run" in argv

root = os.path.join(os.path.dirname(__file__), "..", "..")
path = os.path.join(root, "src", "shared", "Config", "CarMeshes.luau")
with open(path, newline="") as fh:
    raw = fh.read()
crlf = "\r\n" in raw
src = raw.replace("\r\n", "\n")
SETS = [("cars", ""), ("work", ""), ("cars_lite", "Lite"), ("cars_narrow_lite", "Lite"), ("cars_game_lite", "GameLite")]  # folder under assets/meshes, suffix on the set name


def one_set(folder, suffix):
    out = mesh_bounds.format_geometry(os.path.join(root, "assets", "meshes", folder)).replace("\r\n", "\n")
    lines = out.strip("\n").split("\n")[1:-1]  # drop "local GEOMETRY = {" and the closing brace
    if suffix:
        lines = [re.sub(r"^\t(\w+) = \{$", lambda m: "\t" + m.group(1) + suffix + " = {", l) for l in lines]
    return lines


all_lines = []
for folder, suffix in SETS:
    if os.path.isdir(os.path.join(root, "assets", "meshes", folder)):
        all_lines += one_set(folder, suffix)
geom = "\n".join(["local GEOMETRY = {"] + all_lines + ["}"])
geom = re.sub(r"Vector3\.new\(([^)]*)\)", r"{ \1 }", geom).strip("\n")
lines = geom.split("\n")
end = max(i for i, l in enumerate(lines) if l == "}")
geom = "\n".join(lines[: end + 1]).replace("local GEOMETRY = {", "CarMeshes.GEOMETRY = {", 1)
a = src.index("CarMeshes.GEOMETRY = {")
b = src.index("} :: { [string]: { [string]: { size")
src = src[:a] + geom + src[b + 1 :]

# Seat table from the car specs (pure-Python specs in car_kit).
os.environ["NARROW"] = "1"

rows = []
for name, spec in ck.CARS.items():
    z = ck.seat_z(name, spec)
    rows.append("\t%s = { y = -0.7, z = %s }," % (name, z))
    rows.append("\t%sLite = { y = -0.7, z = %s }," % (name, z))
    rows.append("\t%sGameLite = { y = -0.7, z = %s }," % (name, z))
rows.append("\tForklift = { y = 0.3, z = 0.6 }, -- open frame with a cage: seat on the frame, head under the cage roof")
seat = "CarMeshes.SEAT = {\n" + "\n".join(rows) + "\n} :: { [string]: { y: number, z: number } }\n"
sa = src.index("CarMeshes.SEAT = {")
sb = src.index("-- SEAT end")
src = src[:sa] + seat + src[sb:]
if dry_run:
    orig = raw.replace("\r\n", "\n")
    changed = src != orig
    print(f"DRY RUN: {len(all_lines)} geometry lines, {len(rows)} seat entries, changed={changed}")
    if changed:
        for line in difflib.unified_diff(orig.splitlines(), src.splitlines(), fromfile="checked-in", tofile="generated", lineterm=""):
            print(line)
else:
    with open(path, "w", newline="") as fh:
        fh.write(src.replace("\n", "\r\n") if crlf else src)
    print("GEOMETRY and SEAT updated")
