"""Prints the Luau GEOMETRY table for Config/CarMeshes and audits vehicle bounds, ground clearance, and lite parity.
A Roblox MeshPart pivots at its bounding-box centre, so the game places each part at chassis.CFrame * CFrame.new(centre).
Usage:
  python tools/art/mesh_bounds.py [assets/meshes/cars] [--check]
  python tools/art/mesh_bounds.py --audit-clearance [folder ...]
  python tools/art/mesh_bounds.py --audit-wrecks
  python tools/art/mesh_bounds.py --compare-lite
  python tools/art/mesh_bounds.py --audit-geometry [folder ...]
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
DEFAULT_GEOMETRY_FOLDERS = DEFAULT_VEHICLE_FOLDERS + (
    "assets/meshes/work",
    "assets/meshes/parts",
    "assets/meshes/props",
    "assets/meshes/wrecks",
)
EXPECTED_PART_NAMES = ("Brake", "Door", "Engine", "GlassPane", "Hood", "PassRigTire", "Rim", "Seat", "Tyre")
PROP_GROUND_MIN_Y_TOL = -0.02
DEFAULT_DUP_VERT_TOL = 1e-4
DEFAULT_DEGEN_AREA_EPS = 1e-8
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

WRECK_REQUIRED_PARTS = ("Body", "Interior", "Lite", "Trim")
WRECK_BODY_MIN_Y_RANGE = {
    "base": (-1.65, -1.25),
    "D1": (-1.50, -1.25),
    "D2": (-1.65, -1.25),
    "D3": (-1.90, -1.25),
}
WRECK_TRIM_MIN_Y_RANGE = (-1.55, -1.20)
WRECK_INTERIOR_MIN_Y_RANGE = (-0.35, -0.25)
WRECK_LITE_MIN_Y_TOL = 0.10
WRECK_LITE_CENTER_TOL = 0.05
WRECK_CENTER_X_TOL = 0.15
WRECK_CENTER_Z_RANGE = (-0.25, 1.00)
WRECK_LOD_TOL = 0.02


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


def _wreck_variant(kit_name):
    m = re.search(r"(D[123])$", kit_name)
    return m.group(1) if m else "base"


def _combine_part_bounds(parts_dict, part_names):
    selected = [parts_dict[p] for p in part_names if p in parts_dict]
    mn = [min(p["min"][i] for p in selected) for i in range(3)]
    mx = [max(p["max"][i] for p in selected) for i in range(3)]
    return mn, mx, [b - a for a, b in zip(mn, mx)], [(a + b) / 2 for a, b in zip(mn, mx)]


def audit_wrecks(wrecks_dir="assets/meshes/wrecks", lod_dir="assets/meshes/lod"):
    abs_wrecks = wrecks_dir if os.path.isabs(wrecks_dir) else os.path.join(REPO_ROOT, wrecks_dir)
    abs_lod = lod_dir if os.path.isabs(lod_dir) else os.path.join(REPO_ROOT, lod_dir)
    kits = inspect_folder(abs_wrecks)
    lod_kits = inspect_folder(abs_lod) if os.path.isdir(abs_lod) else {}

    errors = []
    tier_stats = collections.defaultdict(list)
    lod_checked = 0
    max_lod_dy = 0.0
    max_lite_dy = 0.0

    print("=== Wreck & Damaged-Variant Grounding & Bounds Audit ===")
    print(f"Folder: {os.path.relpath(abs_wrecks, REPO_ROOT)} ({len(kits)} kits, {sum(len(p) for p in kits.values())} OBJs)")
    print(
        f"  {'Kit':18s} {'Tier':4s} {'BodyMinY':>9s} {'TrimMinY':>9s} {'IntMinY':>8s} "
        f"{'LiteMinY':>9s} {'dLiteY':>7s} {'CtrX':>7s} {'CtrZ':>7s} {'LOD_dY':>8s}"
    )

    for kit, parts in sorted(kits.items()):
        tier = _wreck_variant(kit)
        missing_parts = [p for p in WRECK_REQUIRED_PARTS if p not in parts]
        if missing_parts:
            errors.append(f"{kit}: missing required part(s): {missing_parts}")
            continue

        body = parts["Body"]
        trim = parts["Trim"]
        intr = parts["Interior"]
        lite = parts["Lite"]

        b_miny = body["min"][1]
        t_miny = trim["min"][1]
        i_miny = intr["min"][1]
        l_miny = lite["min"][1]
        d_lite_y = l_miny - b_miny
        d_lite_cx = lite["center"][0] - body["center"][0]
        d_lite_cz = lite["center"][2] - body["center"][2]
        ctr_x, ctr_z = body["center"][0], body["center"][2]

        max_lite_dy = max(max_lite_dy, abs(d_lite_y))
        tier_stats[tier].append((kit, body, trim, intr, lite))

        lo_b, hi_b = WRECK_BODY_MIN_Y_RANGE[tier]
        if not (lo_b <= b_miny <= hi_b):
            errors.append(f"{kit} ({tier}): Body min_y={b_miny:+.3f} outside [{lo_b:+.2f}, {hi_b:+.2f}]")
        if not (WRECK_TRIM_MIN_Y_RANGE[0] <= t_miny <= WRECK_TRIM_MIN_Y_RANGE[1]):
            errors.append(f"{kit}: Trim min_y={t_miny:+.3f} outside {WRECK_TRIM_MIN_Y_RANGE}")
        if not (WRECK_INTERIOR_MIN_Y_RANGE[0] <= i_miny <= WRECK_INTERIOR_MIN_Y_RANGE[1]):
            errors.append(f"{kit}: Interior min_y={i_miny:+.3f} outside {WRECK_INTERIOR_MIN_Y_RANGE}")
        if abs(d_lite_y) > WRECK_LITE_MIN_Y_TOL:
            errors.append(f"{kit}: Lite min_y drift vs Body dMinY={d_lite_y:+.4f} (> {WRECK_LITE_MIN_Y_TOL:.2f})")
        if abs(d_lite_cx) > WRECK_LITE_CENTER_TOL or abs(d_lite_cz) > WRECK_LITE_CENTER_TOL:
            errors.append(f"{kit}: Lite center drift vs Body dCtr=({d_lite_cx:+.4f}, {d_lite_cz:+.4f})")
        if abs(ctr_x) > WRECK_CENTER_X_TOL:
            errors.append(f"{kit}: Body center_x={ctr_x:+.3f} exceeds |{WRECK_CENTER_X_TOL:.2f}|")
        if abs(trim["center"][0]) > WRECK_CENTER_X_TOL or abs(intr["center"][0]) > WRECK_CENTER_X_TOL:
            errors.append(f"{kit}: Trim/Interior center_x drift ({trim['center'][0]:+.3f}, {intr['center'][0]:+.3f})")
        if not (WRECK_CENTER_Z_RANGE[0] <= ctr_z <= WRECK_CENTER_Z_RANGE[1]):
            errors.append(f"{kit}: Body center_z={ctr_z:+.3f} outside {WRECK_CENTER_Z_RANGE}")

        lod_str = "N/A"
        if tier == "base":
            for suffix in ("D1", "D2", "D3"):
                if f"{kit}{suffix}" not in kits:
                    errors.append(f"{kit}: missing damage variant {kit}{suffix}")
            if all(f"{kit}{s}" in kits and "Body" in kits[f"{kit}{s}"] for s in ("D1", "D2", "D3")):
                z1 = kits[f"{kit}D1"]["Body"]["size"][2]
                z2 = kits[f"{kit}D2"]["Body"]["size"][2]
                z3 = kits[f"{kit}D3"]["Body"]["size"][2]
                if not (z1 >= z2 >= z3):
                    errors.append(f"{kit}: non-monotonic crush length D1={z1:.2f}, D2={z2:.2f}, D3={z3:.2f}")

            lod_entry = lod_kits.get(kit, {}).get("LOD")
            if not lod_entry:
                errors.append(f"{kit}: missing {kit}_LOD.obj in {os.path.relpath(abs_lod, REPO_ROOT)}")
                lod_str = "MISS"
            else:
                lod_checked += 1
                orig_mn, _, _, orig_ctr = _combine_part_bounds(parts, ("Body", "Interior", "Trim"))
                lod_dy = lod_entry["min"][1] - orig_mn[1]
                lod_dx = lod_entry["center"][0] - orig_ctr[0]
                lod_dz = lod_entry["center"][2] - orig_ctr[2]
                max_lod_dy = max(max_lod_dy, abs(lod_dy))
                lod_str = f"{lod_dy:+.5f}"
                if abs(lod_dy) > WRECK_LOD_TOL or abs(lod_dx) > WRECK_LOD_TOL or abs(lod_dz) > WRECK_LOD_TOL:
                    errors.append(
                        f"{kit}_LOD: drift vs kit dMinY={lod_dy:+.5f}, dCtr=({lod_dx:+.5f}, {lod_dz:+.5f})"
                    )

        print(
            f"  {kit:18s} {tier:4s} {b_miny:+9.3f} {t_miny:+9.3f} {i_miny:+8.3f} "
            f"{l_miny:+9.3f} {d_lite_y:+7.4f} {ctr_x:+7.3f} {ctr_z:+7.3f} {lod_str:>8s}"
        )

    print("\n  Per-tier summary:")
    for tier in ("D1", "base", "D2", "D3"):
        rows = tier_stats.get(tier, [])
        if not rows:
            continue
        b_ys = [b["min"][1] for _, b, _, _, _ in rows]
        t_ys = [t["min"][1] for _, _, t, _, _ in rows]
        l_ys = [l["min"][1] for _, _, _, _, l in rows]
        c_xs = [b["center"][0] for _, b, _, _, _ in rows]
        c_zs = [b["center"][2] for _, b, _, _, _ in rows]
        print(
            f"    {tier:4s} ({len(rows):2d} kits): Body min_y=[{min(b_ys):+.3f}, {max(b_ys):+.3f}], "
            f"Trim=[{min(t_ys):+.3f}, {max(t_ys):+.3f}], Lite=[{min(l_ys):+.3f}, {max(l_ys):+.3f}], "
            f"CtrX=[{min(c_xs):+.3f}, {max(c_xs):+.3f}], CtrZ=[{min(c_zs):+.3f}, {max(c_zs):+.3f}]"
        )
    print(f"  LODs verified: {lod_checked} | Max |Lite - Body min_y|: {max_lite_dy:.4f} | Max |LOD - Kit min_y|: {max_lod_dy:.5f}")
    print(f"\nWreck audit result: {'OK (0 errors)' if not errors else f'FAILED ({len(errors)} error(s))'}")
    for err in errors:
        print(f"  ERROR: {err}")
    return errors


def audit_obj_geometry(path, dup_tol=DEFAULT_DUP_VERT_TOL, area_eps=DEFAULT_DEGEN_AREA_EPS):
    """Inspect a single OBJ for duplicate vertices within dup_tol, degenerate faces (< area_eps), and zero normals."""
    verts = []
    normals = []
    faces = []
    with open(path, "r", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("v "):
                parts = line.split()[1:4]
                if len(parts) != 3:
                    raise ValueError(f"Malformed vertex in {path}: {line.strip()}")
                coords = tuple(map(float, parts))
                if not all(math.isfinite(c) for c in coords):
                    raise ValueError(f"Non-finite vertex in {path}: {line.strip()}")
                verts.append(coords)
            elif line.startswith("vn "):
                parts = line.split()[1:4]
                if len(parts) == 3:
                    normals.append(tuple(map(float, parts)))
            elif line.startswith("f "):
                tokens = line.split()[1:]
                idx = []
                for tok in tokens:
                    vi = int(tok.split("/")[0])
                    idx.append(vi - 1 if vi > 0 else len(verts) + vi)
                faces.append(idx)
    if not verts:
        raise ValueError(f"Empty mesh (no vertices): {path}")

    cell = max(dup_tol, 1e-9)
    tol_sq = dup_tol * dup_tol
    grid = collections.defaultdict(list)
    dup_verts = 0
    for i, (x, y, z) in enumerate(verts):
        gx, gy, gz = round(x / cell), round(y / cell), round(z / cell)
        found = False
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    for j in grid.get((gx + dx, gy + dy, gz + dz), ()):
                        vx, vy, vz = verts[j]
                        if (x - vx) ** 2 + (y - vy) ** 2 + (z - vz) ** 2 <= tol_sq:
                            found = True
                            break
                    if found:
                        break
                if found:
                    break
            if found:
                break
        if found:
            dup_verts += 1
        else:
            grid[(gx, gy, gz)].append(i)

    degen_faces = 0
    for face in faces:
        if len(set(face)) < 3:
            degen_faces += 1
            continue
        ax, ay, az = verts[face[0]]
        area = 0.0
        for k in range(1, len(face) - 1):
            bx, by, bz = verts[face[k]]
            cx, cy, cz = verts[face[k + 1]]
            ux, uy, uz = bx - ax, by - ay, bz - az
            vx, vy, vz = cx - ax, cy - ay, cz - az
            cxp = uy * vz - uz * vy
            cyp = uz * vx - ux * vz
            czp = ux * vy - uy * vx
            area += 0.5 * math.sqrt(cxp * cxp + cyp * cyp + czp * czp)
        if area < area_eps:
            degen_faces += 1

    zero_normals = sum(1 for nx, ny, nz in normals if nx * nx + ny * ny + nz * nz < 1e-12)
    return {
        "path": path,
        "verts": len(verts),
        "dup_verts": dup_verts,
        "faces": len(faces),
        "degen_faces": degen_faces,
        "zero_normals": zero_normals,
    }


def audit_geometry(folders, dup_tol=DEFAULT_DUP_VERT_TOL, area_eps=DEFAULT_DEGEN_AREA_EPS):
    """Audit OBJ folders for duplicate vertices, degenerate zero-area faces, and zero normals."""
    errors = []
    print("=== Mesh Geometry Cleanup Audit (Duplicate Verts & Degenerate Faces) ===")
    print(f"Thresholds: dup_tol <= {dup_tol:.1e}, min_face_area >= {area_eps:.1e}")
    print(f"  {'Folder':20s} {'OBJs':>5s} {'Verts':>8s} {'DupV':>6s} {'Faces':>8s} {'DegenF':>7s} {'ZeroVn':>7s} {'Affected':>8s}")

    for folder in folders:
        abs_folder = folder if os.path.isabs(folder) else os.path.join(REPO_ROOT, folder)
        if not os.path.isdir(abs_folder):
            errors.append(f"Mesh folder not found: {abs_folder}")
            continue
        files = sorted(glob.glob(os.path.join(abs_folder, "*.obj")))
        folder_name = os.path.basename(os.path.normpath(abs_folder))
        tot_v = tot_dv = tot_f = tot_df = tot_zn = affected = 0
        for fpath in files:
            stats = audit_obj_geometry(fpath, dup_tol=dup_tol, area_eps=area_eps)
            tot_v += stats["verts"]
            tot_dv += stats["dup_verts"]
            tot_f += stats["faces"]
            tot_df += stats["degen_faces"]
            tot_zn += stats["zero_normals"]
            if stats["dup_verts"] or stats["degen_faces"] or stats["zero_normals"]:
                affected += 1
                errors.append(
                    f"{folder_name}/{os.path.basename(fpath)}: dup_verts={stats['dup_verts']}, "
                    f"degen_faces={stats['degen_faces']}, zero_normals={stats['zero_normals']}"
                )
        print(
            f"  {folder_name:20s} {len(files):5d} {tot_v:8d} {tot_dv:6d} {tot_f:8d} {tot_df:7d} {tot_zn:7d} {affected:8d}"
        )

    print(f"\nGeometry audit result: {'OK (0 errors)' if not errors else f'FAILED ({len(errors)} file(s))'}")
    for err in errors[:30]:
        print(f"  ERROR: {err}")
    if len(errors) > 30:
        print(f"  ... ({len(errors) - 30} more)")
    return errors


def audit_parts_props(
    parts_dir="assets/meshes/parts",
    props_dir="assets/meshes/props",
    wrecks_dir="assets/meshes/wrecks",
):
    """Audit assets/meshes/parts and assets/meshes/props inventory, ground pivots, geometry, and Wreck parity."""
    errors = []
    abs_parts = parts_dir if os.path.isabs(parts_dir) else os.path.join(REPO_ROOT, parts_dir)
    abs_props = props_dir if os.path.isabs(props_dir) else os.path.join(REPO_ROOT, props_dir)
    abs_wrecks = wrecks_dir if os.path.isabs(wrecks_dir) else os.path.join(REPO_ROOT, wrecks_dir)

    print("=== Parts & Props Mesh Parity Audit ===")
    if not os.path.isdir(abs_parts):
        errors.append(f"Parts folder not found: {abs_parts}")
    else:
        part_kits = inspect_folder(abs_parts)
        actual_parts = sorted(part_kits.get("part", {}).keys())
        expected_parts = sorted(EXPECTED_PART_NAMES)
        if actual_parts != expected_parts:
            missing = sorted(set(expected_parts) - set(actual_parts))
            extra = sorted(set(actual_parts) - set(expected_parts))
            errors.append(f"parts inventory mismatch: missing={missing}, extra={extra}")
        print(f"  Parts: {len(actual_parts)} OBJs ({', '.join(actual_parts)})")

    if not os.path.isdir(abs_props):
        errors.append(f"Props folder not found: {abs_props}")
    else:
        prop_files = sorted(glob.glob(os.path.join(abs_props, "prop_*.obj")))
        prop_groups = collections.defaultdict(dict)
        for fpath in prop_files:
            stem = os.path.basename(fpath)[:-4]
            parts_tok = stem.split("_", 2)
            if len(parts_tok) != 3:
                errors.append(f"Malformed prop filename: {os.path.basename(fpath)}")
                continue
            _, prop_name, sub_name = parts_tok
            verts = _read_obj_vertices(fpath)
            mn = [min(c) for c in zip(*verts)]
            mx = [max(c) for c in zip(*verts)]
            prop_groups[prop_name][sub_name] = {"min": mn, "max": mx, "size": [b - a for a, b in zip(mn, mx)]}
        ground_fails = 0
        for prop_name, sub_map in sorted(prop_groups.items()):
            min_y = min(info["min"][1] for info in sub_map.values())
            if min_y < PROP_GROUND_MIN_Y_TOL or min_y > 0.25:
                ground_fails += 1
                errors.append(f"prop_{prop_name}: min_y={min_y:.4f} outside ground-pivot band [{PROP_GROUND_MIN_Y_TOL}, 0.25]")
        wreck_lite_path = os.path.join(abs_wrecks, "Wreck_Sedan_Lite.obj")
        if os.path.isfile(wreck_lite_path) and "Shell" in prop_groups.get("Wreck", {}):
            wl_verts = _read_obj_vertices(wreck_lite_path)
            wl_mn = [min(c) for c in zip(*wl_verts)]
            wl_mx = [max(c) for c in zip(*wl_verts)]
            wl_sz = [b - a for a, b in zip(wl_mn, wl_mx)]
            pr_sz = prop_groups["Wreck"]["Shell"]["size"]
            for axis, label in ((0, "X"), (2, "Z")):
                diff = abs(wl_sz[axis] - pr_sz[axis])
                if diff > 0.15:
                    errors.append(
                        f"prop_Wreck_Shell size_{label}={pr_sz[axis]:.3f} differs from Wreck_Sedan_Lite size_{label}={wl_sz[axis]:.3f} (diff={diff:.3f})"
                    )
        print(f"  Props: {len(prop_files)} OBJs across {len(prop_groups)} sets | ground_pivot_fails={ground_fails}")

    errors.extend(audit_geometry([parts_dir, props_dir]))
    print(f"\nParts & Props parity result: {'OK (0 errors)' if not errors else f'FAILED ({len(errors)} error(s))'}")
    for err in errors:
        print(f"  ERROR: {err}")
    return errors


def audit_uv_bounds(path):
    """Parse vt entries in an OBJ file and count total vs non-finite or out-of-[0, 1] UVs."""
    uvs = 0
    bad_uvs = 0
    with open(path, "r", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("vt "):
                parts = line.split()[1:3]
                if len(parts) != 2:
                    bad_uvs += 1
                else:
                    u, v = float(parts[0]), float(parts[1])
                    if (
                        not (math.isfinite(u) and math.isfinite(v))
                        or u < -1e-5
                        or u > 1.0 + 1e-5
                        or v < -1e-5
                        or v > 1.0 + 1e-5
                    ):
                        bad_uvs += 1
                uvs += 1
    return {"path": path, "uvs": uvs, "bad_uvs": bad_uvs}


def audit_lod_uvs(lod_dir="assets/meshes/lod"):
    """Verify every exported *_LOD.obj contains finite [0, 1] vt UV coordinates."""
    abs_lod = lod_dir if os.path.isabs(lod_dir) else os.path.join(REPO_ROOT, lod_dir)
    if not os.path.isdir(abs_lod):
        return [f"LOD folder not found: {abs_lod}"]
    files = sorted(glob.glob(os.path.join(abs_lod, "*_LOD.obj")))
    errors = []
    if not files:
        errors.append(f"No *_LOD.obj exports found in {abs_lod}")
    tot_uvs = 0
    for fpath in files:
        uv_info = audit_uv_bounds(fpath)
        tot_uvs += uv_info["uvs"]
        if uv_info["uvs"] < 1:
            errors.append(f"lod/{os.path.basename(fpath)}: missing vt UV coordinates")
        elif uv_info["bad_uvs"] > 0:
            errors.append(f"lod/{os.path.basename(fpath)}: {uv_info['bad_uvs']} UV(s) outside [0, 1]")
    print(f"=== LOD [0, 1] UV Export Audit ({len(files)} OBJs, {tot_uvs} total vt entries) ===")
    print(f"LOD UV status: {'OK (0 errors)' if not errors else f'FAILED ({len(errors)} error(s))'}")
    for err in errors[:30]:
        print(f"  ERROR: {err}")
    return errors


def main(argv=None):
    parser = argparse.ArgumentParser(description="Measure CarMeshes bounds and audit vehicle clearance / lite parity.")
    parser.add_argument("paths", nargs="*", help="Optional mesh folder(s) (defaults to assets/meshes/cars)")
    parser.add_argument("--check", action="store_true", help="Verify non-empty, finite vertices and bounds")
    parser.add_argument("--audit-clearance", action="store_true", help="Audit ground clearance, wheel arches, and CarMeshes.luau parity")
    parser.add_argument("--audit-wrecks", action="store_true", help="Audit wreck kits, D1/D2/D3 variants, Lite shells, and Wreck_*_LOD bounds")
    parser.add_argument("--compare-lite", action="store_true", help="Compare full vs lite vehicle kits for vertical/bounds drift")
    parser.add_argument("--audit-geometry", action="store_true", help="Audit OBJs for duplicate vertices, degenerate faces, and zero normals")
    parser.add_argument("--audit-parts-props", action="store_true", help="Audit assets/meshes/{parts,props} inventory, ground pivots, and Wreck parity")
    parser.add_argument("--audit-lod-uvs", action="store_true", help="Audit [0, 1] vt UV bounds across all assets/meshes/lod/*_LOD.obj exports")
    parser.add_argument("--dup-tol", type=float, default=DEFAULT_DUP_VERT_TOL, help="Duplicate vertex distance threshold (default: 1e-4)")
    parser.add_argument("--area-eps", type=float, default=DEFAULT_DEGEN_AREA_EPS, help="Minimum valid face area threshold (default: 1e-8)")
    args = parser.parse_args(argv)

    if args.audit_clearance or args.audit_wrecks or args.compare_lite or args.audit_geometry or args.audit_parts_props or args.audit_lod_uvs:
        errors = []
        if args.audit_clearance:
            folders = args.paths if args.paths else list(DEFAULT_VEHICLE_FOLDERS)
            luau_path = os.path.join(REPO_ROOT, "src", "shared", "Config", "CarMeshes.luau")
            errors.extend(audit_clearance(folders, luau_path=luau_path))
        if args.audit_wrecks:
            errors.extend(audit_wrecks())
        if args.compare_lite:
            errors.extend(compare_lite())
        if args.audit_geometry:
            folders = args.paths if args.paths else list(DEFAULT_GEOMETRY_FOLDERS)
            errors.extend(audit_geometry(folders, dup_tol=args.dup_tol, area_eps=args.area_eps))
        if args.audit_parts_props:
            errors.extend(audit_parts_props())
        if args.audit_lod_uvs:
            errors.extend(audit_lod_uvs())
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
