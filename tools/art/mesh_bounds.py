"""Prints the Luau GEOMETRY table for Config/CarMeshes and audits vehicle bounds, ground clearance, and lite parity.
A Roblox MeshPart pivots at its bounding-box centre, so the game places each part at chassis.CFrame * CFrame.new(centre).
Usage:
  python tools/art/mesh_bounds.py [assets/meshes/cars] [--check]
  python tools/art/mesh_bounds.py --audit-clearance [folder ...]
  python tools/art/mesh_bounds.py --compare-lite
"""
import argparse
import collections
import glob
import math
import os
import re
import sys

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DEFAULT_VEHICLE_FOLDERS = (
    "assets/meshes/cars",
    "assets/meshes/cars_lite",
    "assets/meshes/cars_game_lite",
    "assets/meshes/cars_narrow",
    "assets/meshes/cars_narrow_lite",
)
LUAU_SUFFIX_BY_FOLDER = {
    "cars": "",
    "work": "",
    "cars_lite": "Lite",
    "cars_narrow_lite": "Lite",
    "cars_game_lite": "GameLite",
}

EXPECTED_BELLY_Y = -1.25
WHEEL_Y = -1.0
WHEEL_R = 1.5
TYRE_BOTTOM_Y = WHEEL_Y - WHEEL_R
EXPECTED_CLEARANCE = EXPECTED_BELLY_Y - TYRE_BOTTOM_Y
AXLE_ZS = (-4.0, 4.0)
MIN_Y_TOL = 0.02
MAX_ABS_COORD = 100.0
LUAU_TOL = 0.02


def _read_obj_vertices(path):
    verts = []
    with open(path, "r", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("v "):
                parts = line.split()[1:4]
                if len(parts) != 3:
                    raise ValueError(f"Malformed vertex in {path}: {line.strip()}")
                coords = tuple(map(float, parts))
                if not all(math.isfinite(c) for c in coords):
                    raise ValueError(f"Non-finite vertex in {path}: {line.strip()}")
                if max(abs(c) for c in coords) > MAX_ABS_COORD:
                    raise ValueError(f"Extreme vertex coordinate (> {MAX_ABS_COORD}) in {path}: {coords}")
                verts.append(coords)
    if not verts:
        raise ValueError(f"Empty mesh (no vertices): {path}")
    return verts


def inspect_folder(root):
    if not os.path.isdir(root):
        raise FileNotFoundError(f"Mesh folder not found: {root}")
    kits = collections.defaultdict(dict)
    files = sorted(glob.glob(os.path.join(root, "*_*.obj")))
    for f in files:
        kit, part = os.path.basename(f)[:-4].rsplit("_", 1)
        verts = _read_obj_vertices(f)
        mn = [min(c) for c in zip(*verts)]
        mx = [max(c) for c in zip(*verts)]
        kits[kit][part] = {
            "path": f,
            "verts": verts,
            "min": mn,
            "max": mx,
            "size": [b - a for a, b in zip(mn, mx)],
            "center": [(a + b) / 2 for a, b in zip(mn, mx)],
        }
    return kits


def measure_folder(root):
    raw = inspect_folder(root)
    return {kit: {part: (info["size"], info["center"]) for part, info in parts.items()} for kit, parts in raw.items()}


def format_geometry(root):
    kits = measure_folder(root)
    lines = ["local GEOMETRY = {"]
    for kit, parts in kits.items():
        lines.append(f"\t{kit} = {{")
        for part, (s, c) in parts.items():
            lines.append(
                f"\t\t{part} = {{ size = Vector3.new({s[0]:.2f}, {s[1]:.2f}, {s[2]:.2f}), "
                f"center = Vector3.new({c[0]:.2f}, {c[1]:.2f}, {c[2]:.2f}) }},"
            )
        lines.append("\t},")
    lines.append("}")
    return "\n".join(lines)


def load_car_meshes_geometry(luau_path):
    with open(luau_path, "r", encoding="utf-8") as fh:
        src = fh.read()
    a = src.index("CarMeshes.GEOMETRY = {")
    b = src.index("} :: { [string]: { [string]: { size")
    block = src[a : b + 1]
    geom = {}
    cur_kit = None
    for line in block.splitlines():
        m_kit = re.match(r"^\t(\w+)\s*=\s*\{", line)
        if m_kit:
            cur_kit = m_kit.group(1)
            geom[cur_kit] = {}
            continue
        m_part = re.match(
            r"^\t\t(\w+)\s*=\s*\{\s*size\s*=\s*\{\s*([^}]+)\s*\},\s*center\s*=\s*\{\s*([^}]+)\s*\}",
            line,
        )
        if m_part and cur_kit:
            sz = [float(x.strip()) for x in m_part.group(2).split(",")]
            ct = [float(x.strip()) for x in m_part.group(3).split(",")]
            geom[cur_kit][m_part.group(1)] = (sz, ct)
    return geom


def measure_body_arch_clearance(body_info):
    verts = body_info["verts"]
    est_track = max(abs(v[0]) for v in verts) - 0.2
    tyre_inner_x = est_track - 0.5
    min_r = math.inf
    intrusions = 0
    for x, y, z in verts:
        if abs(x) > tyre_inner_x + 0.05 and y <= 0.6:
            for zc in AXLE_ZS:
                if abs(z - zc) <= 1.8:
                    r = math.hypot(z - zc, y - WHEEL_Y)
                    if r < min_r:
                        min_r = r
                    if r < WHEEL_R:
                        intrusions += 1
    return est_track, min_r, intrusions


def audit_clearance(folders, luau_path=None):
    luau_geom = load_car_meshes_geometry(luau_path) if luau_path and os.path.isfile(luau_path) else {}
    errors = []
    print("=== Vehicle Ground & Wheel-Arch Clearance Audit ===")
    print(f"Expected belly min_y={EXPECTED_BELLY_Y:+.2f} (tyre bottom={TYRE_BOTTOM_Y:+.2f}, clearance={EXPECTED_CLEARANCE:.2f} studs, wheel_r={WHEEL_R:.2f})")

    for folder in folders:
        abs_folder = folder if os.path.isabs(folder) else os.path.join(REPO_ROOT, folder)
        kits = inspect_folder(abs_folder)
        folder_name = os.path.basename(os.path.normpath(abs_folder))
        luau_suffix = LUAU_SUFFIX_BY_FOLDER.get(folder_name)
        print(f"\n[{folder_name}] ({len(kits)} kits, {sum(len(p) for p in kits.values())} OBJs)")
        print(f"  {'Kit':16s} {'Track':>6s} {'BodyMinY':>9s} {'KitMinY':>8s} {'Clearance':>9s} {'ArchMinR':>9s} {'BodyIntr':>8s} {'Luau':>6s}")
        for kit, parts in sorted(kits.items()):
            kit_min_y = min(p["min"][1] for p in parts.values())
            body = parts.get("Body")
            if not body:
                errors.append(f"{folder_name}/{kit}: missing Body part")
                continue
            body_min_y = body["min"][1]
            clearance = body_min_y - TYRE_BOTTOM_Y
            est_track, arch_min_r, intrusions = measure_body_arch_clearance(body)

            if abs(body_min_y - EXPECTED_BELLY_Y) > MIN_Y_TOL:
                errors.append(f"{folder_name}/{kit}: Body min_y={body_min_y:.3f} != {EXPECTED_BELLY_Y:.2f}")
            if abs(kit_min_y - EXPECTED_BELLY_Y) > MIN_Y_TOL:
                errors.append(f"{folder_name}/{kit}: kit min_y={kit_min_y:.3f} != {EXPECTED_BELLY_Y:.2f}")
            if intrusions > 0 or arch_min_r < WHEEL_R:
                errors.append(f"{folder_name}/{kit}: Body intrudes wheel arch (min_r={arch_min_r:.3f}, verts={intrusions})")

            luau_status = "N/A"
            if luau_suffix is not None and luau_geom:
                luau_key = kit + luau_suffix
                if luau_key not in luau_geom:
                    luau_status = "MISS"
                    errors.append(f"{folder_name}/{kit}: missing {luau_key} in CarMeshes.luau")
                else:
                    luau_parts = luau_geom[luau_key]
                    bad = False
                    for pname, pinfo in parts.items():
                        if pname not in luau_parts:
                            bad = True
                            errors.append(f"{folder_name}/{kit}.{pname}: missing in CarMeshes.luau[{luau_key}]")
                            continue
                        ls, lc = luau_parts[pname]
                        ds = max(abs(a - round(b, 2)) for a, b in zip(ls, pinfo["size"]))
                        dc = max(abs(a - round(b, 2)) for a, b in zip(lc, pinfo["center"]))
                        if ds > LUAU_TOL or dc > LUAU_TOL:
                            bad = True
                            errors.append(f"{folder_name}/{kit}.{pname}: Luau bounds mismatch (dS={ds:.3f}, dC={dc:.3f})")
                    luau_status = "FAIL" if bad else "OK"

            print(
                f"  {kit:16s} {est_track:6.2f} {body_min_y:+9.3f} {kit_min_y:+8.3f} "
                f"{clearance:9.3f} {arch_min_r:9.3f} {intrusions:8d} {luau_status:>6s}"
            )

    print(f"\nAudit result: {'OK (0 errors)' if not errors else f'FAILED ({len(errors)} error(s))'}")
    for err in errors:
        print(f"  ERROR: {err}")
    return errors


def _compare_pair(label, full_folder, lite_folder, check_x=True, check_z=True, body_tol=0.02, part_tol=0.05):
    full_kits = inspect_folder(os.path.join(REPO_ROOT, full_folder))
    lite_kits = inspect_folder(os.path.join(REPO_ROOT, lite_folder))
    errors = []
    notes = []
    shared_kits = sorted(set(full_kits) & set(lite_kits))
    print(f"\n=== Lite Parity: {full_folder} vs {lite_folder} ({len(shared_kits)} shared kits) ===")

    max_body_dminy = 0.0
    max_body_dsy = 0.0
    max_body_dcy = 0.0
    for kit in shared_kits:
        fp = full_kits[kit]
        lp = lite_kits[kit]
        missing_in_lite = sorted(set(fp) - set(lp))
        extra_in_lite = sorted(set(lp) - set(fp))
        if missing_in_lite:
            non_opt = [p for p in missing_in_lite if p != "Interior"]
            if non_opt:
                errors.append(f"{label}/{kit}: missing non-Interior parts in lite: {non_opt}")
            else:
                notes.append(f"{kit}: Interior stripped in lite")
        if extra_in_lite:
            notes.append(f"{kit}: extra parts in lite: {extra_in_lite}")

        for part in sorted(set(fp) & set(lp)):
            a, b = fp[part], lp[part]
            dminy = b["min"][1] - a["min"][1]
            ds = [abs(x - y) for x, y in zip(b["size"], a["size"])]
            dc = [abs(x - y) for x, y in zip(b["center"], a["center"])]
            if part == "Body":
                max_body_dminy = max(max_body_dminy, abs(dminy))
                max_body_dsy = max(max_body_dsy, ds[1])
                max_body_dcy = max(max_body_dcy, dc[1])
                if abs(dminy) > MIN_Y_TOL or ds[1] > body_tol or dc[1] > body_tol:
                    errors.append(f"{label}/{kit}_Body: vertical drift dMinY={dminy:+.4f}, dSizeY={ds[1]:.4f}, dCtrY={dc[1]:.4f}")
                if check_x and (ds[0] > body_tol or dc[0] > body_tol):
                    errors.append(f"{label}/{kit}_Body: X drift dSizeX={ds[0]:.4f}, dCtrX={dc[0]:.4f}")
                if check_z and (ds[2] > body_tol or dc[2] > body_tol):
                    errors.append(f"{label}/{kit}_Body: Z drift dSizeZ={ds[2]:.4f}, dCtrZ={dc[2]:.4f}")
            else:
                if abs(dminy) > MIN_Y_TOL and part == "Trim":
                    errors.append(f"{label}/{kit}_Trim: vertical floor drift dMinY={dminy:+.4f}")
                axes = ([0] if check_x else []) + [1] + ([2] if check_z else [])
                if any(ds[i] > part_tol or dc[i] > part_tol for i in axes):
                    notes.append(
                        f"{kit}_{part}: dMinY={dminy:+.3f}, dSize=({ds[0]:.3f},{ds[1]:.3f},{ds[2]:.3f}), "
                        f"dCtr=({dc[0]:.3f},{dc[1]:.3f},{dc[2]:.3f})"
                    )

    print(
        f"  Body max |dMinY|={max_body_dminy:.4f}, max |dSizeY|={max_body_dsy:.4f}, "
        f"max |dCenterY|={max_body_dcy:.4f}"
    )
    if notes:
        print(f"  Expected LOD/part notes ({len(notes)}):")
        for n in notes:
            if not n.endswith("Interior stripped in lite"):
                print(f"    - {n}")
        stripped = sum(1 for n in notes if n.endswith("Interior stripped in lite"))
        if stripped:
            print(f"    - {stripped} kit(s) omit Interior in lite (expected)")
    return errors


def compare_lite():
    errors = []
    errors += _compare_pair("cars_vs_lite", "assets/meshes/cars", "assets/meshes/cars_lite", check_x=True, check_z=True, body_tol=0.02, part_tol=0.02)
    errors += _compare_pair("narrow_vs_lite", "assets/meshes/cars_narrow", "assets/meshes/cars_narrow_lite", check_x=True, check_z=True, body_tol=0.02, part_tol=0.05)
    errors += _compare_pair("game_lite_vs_narrow_lite", "assets/meshes/cars_narrow_lite", "assets/meshes/cars_game_lite", check_x=False, check_z=True, body_tol=0.02, part_tol=0.05)
    print(f"\nLite comparison result: {'OK (0 unexpected drifts)' if not errors else f'FAILED ({len(errors)} error(s))'}")
    for err in errors:
        print(f"  ERROR: {err}")
    return errors


def main(argv=None):
    parser = argparse.ArgumentParser(description="Measure CarMeshes bounds and audit vehicle clearance / lite parity.")
    parser.add_argument("paths", nargs="*", help="Optional mesh folder(s) (defaults to assets/meshes/cars)")
    parser.add_argument("--check", action="store_true", help="Verify non-empty, finite vertices and bounds")
    parser.add_argument("--audit-clearance", action="store_true", help="Audit ground clearance, wheel arches, and CarMeshes.luau parity")
    parser.add_argument("--compare-lite", action="store_true", help="Compare full vs lite vehicle kits for vertical/bounds drift")
    args = parser.parse_args(argv)

    if args.audit_clearance or args.compare_lite:
        errors = []
        if args.audit_clearance:
            folders = args.paths if args.paths else list(DEFAULT_VEHICLE_FOLDERS)
            luau_path = os.path.join(REPO_ROOT, "src", "shared", "Config", "CarMeshes.luau")
            errors.extend(audit_clearance(folders, luau_path=luau_path))
        if args.compare_lite:
            errors.extend(compare_lite())
        if errors:
            sys.exit(1)
        return

    root = args.paths[0] if args.paths else "assets/meshes/cars"
    print(format_geometry(root))
    if args.check:
        kits = measure_folder(root)
        total = sum(len(p) for p in kits.values())
        print(f"-- OK: {len(kits)} kits, {total} OBJs verified (non-empty, finite bounds)")


if __name__ == "__main__":
    cli = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    main(cli)
