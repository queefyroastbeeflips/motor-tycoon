"""Rewrites the GEOMETRY table in src/shared/Config/CarMeshes.luau from assets/meshes/cars (via mesh_bounds.py).
Usage: python3 tools/art/update_car_meshes.py   (keeps line endings; leaves IDS, SET_OF and LOOK alone)"""
import os
import re
import subprocess
import sys

root = os.path.join(os.path.dirname(__file__), "..", "..")
path = os.path.join(root, "src", "shared", "Config", "CarMeshes.luau")
raw = open(path, newline="").read()
crlf = "\r\n" in raw
src = raw.replace("\r\n", "\n")
geom = subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), "mesh_bounds.py"), os.path.join(root, "assets", "meshes", "cars")], capture_output=True, text=True, check=True, cwd=root).stdout.replace("\r\n", "\n")
geom = re.sub(r"Vector3\.new\(([^)]*)\)", r"{ \1 }", geom).strip("\n")
lines = geom.split("\n")
end = max(i for i, l in enumerate(lines) if l == "}")
geom = "\n".join(lines[: end + 1]).replace("local GEOMETRY = {", "CarMeshes.GEOMETRY = {", 1)
a = src.index("CarMeshes.GEOMETRY = {")
b = src.index("} :: { [string]: { [string]: { size")
src = src[:a] + geom + src[b + 1 :]
open(path, "w", newline="").write(src.replace("\n", "\r\n") if crlf else src)
print("GEOMETRY updated")
