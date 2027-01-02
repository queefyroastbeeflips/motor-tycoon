"""Measure per-kit mesh budgets against Config/MapBudget.luau and generate ~35% LOD OBJs via Blender DECIMATE.

Usage:
  Blender headless:
    "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools/art/lod_budget.py
  Optional flags (after `--` under Blender):
    --root assets/meshes --lod-dir assets/meshes/lod --ratio 0.35 --only KitA,KitB --report-only --sheet <png_path>
"""
import argparse
import collections
import glob
import math
import os
import re
import sys

KIT_TRI_BUDGET = {
    "props": 1500,
    "wrecks": 3500,
    "cars": 8500,
    "cars_narrow": 8500,
    "cars_lite": 3500,
    "cars_game_lite": 3500,
    "cars_narrow_lite": 3500,
    "work": 2500,
    "parts": 1500,
}

PROP_HEAVY_MIN_TRIS = 800
PART_HEAVY_MIN_TRIS = 1100
MAX_LOD_MINY_DRIFT = 0.02
ALWAYS_INCLUDE_PROPS = ("Billboard", "CrewShed", "HydraulicShear", "PressWreck")
DEFAULT_RATIO = 0.35


def repo_root():
    return os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def load_map_budget(luau_path):
    limits = {}
    if not os.path.isfile(luau_path):
        return limits
    with open(luau_path, "r", encoding="utf-8") as fh:
        for line in fh:
            m = re.match(r"^\s*MapBudget\.([A-Z0-9_]+)\s*=\s*(\d+)", line)
            if m:
                limits[m.group(1)] = int(m.group(2))
    return limits


def inspect_obj(path):
    verts = []
    faces = 0
    tris = 0
    uvs = 0
    bad_uvs = 0
    with open(path, "r", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("v "):
                coords = tuple(map(float, line.split()[1:4]))
                if len(coords) != 3 or not all(math.isfinite(c) for c in coords):
                    raise ValueError(f"Non-finite vertex in {path}: {line.strip()}")
                verts.append(coords)
            elif line.startswith("vt "):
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
            elif line.startswith("f "):
                faces += 1
                tris += max(1, len(line.split()) - 3)
    if not verts:
        raise ValueError(f"Empty OBJ (no vertices): {path}")
    mn = [min(c) for c in zip(*verts)]
    mx = [max(c) for c in zip(*verts)]
    return {
        "path": path,
        "file": os.path.basename(path),
        "faces": faces,
        "tris": tris,
        "verts": len(verts),
        "uvs": uvs,
        "bad_uvs": bad_uvs,
        "min": mn,
        "max": mx,
        "size": [b - a for a, b in zip(mn, mx)],
        "center": [(a + b) / 2 for a, b in zip(mn, mx)],
    }


def classify_kit(group, filename):
    stem = filename[:-4]
    if group == "props":
        parts = stem.split("_")
        kit = parts[1] if len(parts) >= 2 else stem
        part = parts[2] if len(parts) >= 3 else "Mesh"
        return kit, part
    if group == "wrecks":
        parts = stem.split("_")
        kit = "_".join(parts[:2]) if len(parts) >= 2 else stem
        part = parts[2] if len(parts) >= 3 else "Mesh"
        return kit, part
    if group == "parts":
        return stem, "Part"
    if "_" in stem:
        kit, part = stem.rsplit("_", 1)
        return kit, part
    return stem, "Mesh"


def combine_bounds(items):
    mn = [min(it["min"][i] for it in items) for i in range(3)]
    mx = [max(it["max"][i] for it in items) for i in range(3)]
    return mn, mx, [b - a for a, b in zip(mn, mx)], [(a + b) / 2 for a, b in zip(mn, mx)]


def scan_meshes(mesh_root):
    groups = collections.defaultdict(lambda: collections.defaultdict(list))
    pattern = os.path.join(mesh_root, "**", "*.obj")
    for path in sorted(glob.glob(pattern, recursive=True)):
        rel = os.path.relpath(path, mesh_root).replace("\\", "/")
        group = os.path.dirname(rel) or "."
        if group == "lod" or group.startswith("lod/"):
            continue
        info = inspect_obj(path)
        kit, part = classify_kit(group, info["file"])
        info["part"] = part
        groups[group][kit].append(info)

    summary = {}
    for group in sorted(groups):
        kits = {}
        for kit, items in sorted(groups[group].items()):
            # For wrecks, *_Lite.obj is an existing background LOD shell; separate it from full-detail parts.
            full_items = [it for it in items if not (group == "wrecks" and it["part"] == "Lite")]
            if not full_items:
                full_items = items
            mn, mx, sz, ct = combine_bounds(full_items)
            kits[kit] = {
                "group": group,
                "kit": kit,
                "items": items,
                "full_items": full_items,
                "files": len(items),
                "full_parts": len(full_items),
                "faces": sum(it["faces"] for it in full_items),
                "tris": sum(it["tris"] for it in full_items),
                "verts": sum(it["verts"] for it in full_items),
                "all_tris": sum(it["tris"] for it in items),
                "min": mn,
                "max": mx,
                "size": sz,
                "center": ct,
            }
        summary[group] = kits
    return summary


def is_base_wreck(kit_name):
    return not re.search(r"D[123]$", kit_name)


def select_lod_targets(summary):
    targets = []
    prop_kits = summary.get("props", {})
    for kit, data in sorted(prop_kits.items(), key=lambda kv: (-kv[1]["tris"], kv[0])):
        if data["tris"] >= PROP_HEAVY_MIN_TRIS or kit in ALWAYS_INCLUDE_PROPS:
            targets.append(data)

    wreck_kits = summary.get("wrecks", {})
    for kit, data in sorted(wreck_kits.items(), key=lambda kv: (-kv[1]["tris"], kv[0])):
        targets.append(data)

    work_kits = summary.get("work", {})
    for kit, data in sorted(work_kits.items(), key=lambda kv: (-kv[1]["tris"], kv[0])):
        # Prefix work vehicle LODs with Work_ so Work_Forklift never overwrites props/Forklift_LOD.obj.
        targets.append({**data, "kit": f"Work_{kit}"})

    part_kits = summary.get("parts", {})
    for kit, data in sorted(part_kits.items(), key=lambda kv: (-kv[1]["tris"], kv[0])):
        if data["tris"] >= PART_HEAVY_MIN_TRIS:
            # Normalize part_<Name> -> Part_<Name> so LOD filenames follow Part_<Name>_LOD.obj.
            lod_kit = f"Part_{kit[5:]}" if kit.startswith("part_") else f"Part_{kit}"
            targets.append({**data, "kit": lod_kit})
    return targets


def decimate_kit_in_blender(kit_data, out_path, ratio):
    import bpy
    from mathutils import Vector

    def apply_decimate(target_obj, target_ratio, use_symmetry=False):
        bpy.context.view_layer.objects.active = target_obj
        mod = target_obj.modifiers.new("Decimate", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = target_ratio
        mod.use_collapse_triangulate = True
        if use_symmetry:
            mod.use_symmetry = True
            mod.symmetry_axis = "X"
        bpy.ops.object.modifier_apply(modifier="Decimate")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    part_objs = []
    for item in kit_data["full_items"]:
        bpy.ops.wm.obj_import(filepath=item["path"], forward_axis="NEGATIVE_Z", up_axis="Y")
        for o in bpy.context.selected_objects:
            part_objs.append((o, item["part"], item["tris"]))
    if not part_objs:
        raise RuntimeError(f"No objects imported for {kit_data['kit']}")

    bpy.ops.object.select_all(action="DESELECT")
    for o, _, _ in part_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = part_objs[0][0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    pts = [v.co.copy() for o, _, _ in part_objs for v in o.data.vertices]
    if not pts:
        raise RuntimeError(f"Empty geometry before decimate for {kit_data['kit']}")
    omin = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    omax = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))

    if kit_data["group"] == "work" and len(part_objs) > 1:
        # Preserve thin symmetrical Trim beams (mast/forks/drawbar/jack) while letting beveled Body absorb more collapse.
        body_ratio = min(1.0, ratio * 0.86)
        for o, part, _ in part_objs:
            if part == "Trim":
                continue
            apply_decimate(o, body_ratio if part == "Body" else ratio, use_symmetry=True)
        used_tris = sum(
            max(1, len(p.vertices) - 2)
            for o, part, _ in part_objs
            if part != "Trim"
            for p in o.data.polygons
        )
        trim_tris = sum(t for _, part, t in part_objs if part == "Trim")
        if trim_tris > 0:
            target_tris = round(kit_data["tris"] * ratio)
            trim_ratio = min(1.0, max(ratio, (target_tris - used_tris) / trim_tris))
            if trim_tris < 120:
                trim_ratio = min(1.0, max(trim_ratio, 0.70))
            for o, part, _ in part_objs:
                if part == "Trim":
                    apply_decimate(o, trim_ratio, use_symmetry=True)

        bpy.ops.object.select_all(action="DESELECT")
        for o, _, _ in part_objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = part_objs[0][0]
        bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = f"{kit_data['kit']}_LOD"
    else:
        if len(part_objs) > 1:
            bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = f"{kit_data['kit']}_LOD"
        apply_decimate(obj, ratio)

    pts2 = [v.co for v in obj.data.vertices]
    if not pts2 or not obj.data.polygons:
        raise RuntimeError(f"Decimate collapsed {kit_data['kit']} to empty mesh")
    nmin = Vector((min(p.x for p in pts2), min(p.y for p in pts2), min(p.z for p in pts2)))
    nmax = Vector((max(p.x for p in pts2), max(p.y for p in pts2), max(p.z for p in pts2)))

    # Align LOD to original ground base (Blender Z = game Y) and X/Y footprint center (Blender X/Y = game X/-Z).
    oc = (omin + omax) * 0.5
    nc = (nmin + nmax) * 0.5
    shift = Vector((oc.x - nc.x, oc.y - nc.y, omin.z - nmin.z))
    for v in obj.data.vertices:
        v.co += shift

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj

    # Clean collapsed/degenerate faces and zero-length normals produced by Decimate.
    import bmesh

    sys.path.insert(0, os.path.dirname(__file__))
    import car_kit as ck  # noqa: E402

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-4)
    for f in list(bm.faces):
        if f.calc_area() < 1e-8:
            bm.faces.remove(f)
    for v in list(bm.verts):
        if not v.link_faces:
            bm.verts.remove(v)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ck._bm_to_mesh_keep_mats(bm, obj.data)
    bm.free()
    bpy.ops.object.shade_flat()

    pts3 = [v.co for v in obj.data.vertices]
    if not pts3 or not obj.data.polygons:
        raise RuntimeError(f"Cleanup collapsed {kit_data['kit']} to empty mesh")
    fmin = Vector((min(p.x for p in pts3), min(p.y for p in pts3), min(p.z for p in pts3)))
    fmax = Vector((max(p.x for p in pts3), max(p.y for p in pts3), max(p.z for p in pts3)))
    fc = (fmin + fmax) * 0.5
    fshift = Vector((oc.x - fc.x, oc.y - fc.y, omin.z - fmin.z))
    for v in obj.data.vertices:
        v.co += fshift

    # Recompute clean [0, 1] box-projected UVs after DECIMATE and guarantee a non-null material slot.
    while len(obj.data.uv_layers) > 0:
        obj.data.uv_layers.remove(obj.data.uv_layers[0])
    lod_mat = next((m for m in obj.data.materials if m is not None), None)
    if lod_mat is None:
        tint = (0.62, 0.44, 0.34) if kit_data["group"] == "wrecks" else (0.58, 0.62, 0.66)
        lod_mat = ck.material(f"{kit_data['kit']}_LOD", tint, 0.75, 0.2)
    ck.ensure_uv_and_materials(obj, lod_mat)
    ck.verify_uv_bounds(obj, f"{kit_data['kit']}_LOD")

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.wm.obj_export(
        filepath=out_path,
        export_selected_objects=True,
        forward_axis="NEGATIVE_Z",
        up_axis="Y",
        export_materials=False,
        export_uv=True,
    )
    info = inspect_obj(out_path)
    if info["uvs"] < 1 or info["bad_uvs"] > 0:
        raise RuntimeError(f"Exported LOD UV validation failed on {kit_data['kit']}: uvs={info['uvs']}, bad={info['bad_uvs']}")
    return info


def render_contact_sheet(lod_records, sheet_path):
    import bpy
    from mathutils import Vector

    sys.path.insert(0, os.path.dirname(__file__))
    import car_kit as ck  # noqa: E402
    import scene_kit as sk  # noqa: E402

    bpy.ops.wm.read_factory_settings(use_empty=True)
    small_batch = len(lod_records) <= 6
    if small_batch and lod_records:
        cols = len(lod_records)
        rows = 1
        max_dim = max(max(rec["lod"]["size"]) for rec in lod_records)
        spacing_x = max(5.0, max_dim * 2.0)
        spacing_z = spacing_x
    else:
        cols = 6
        rows = max(1, math.ceil(len(lod_records) / cols))
        max_dim = 4.0
        spacing_x = 16.0
        spacing_z = 22.0
    for idx, rec in enumerate(lod_records):
        bpy.ops.wm.obj_import(filepath=rec["lod"]["path"], forward_axis="NEGATIVE_Z", up_axis="Y")
        obj = bpy.context.selected_objects[0]
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        col = idx % cols
        row = idx // cols
        x = (col - (cols - 1) * 0.5) * spacing_x
        z = (row - (rows - 1) * 0.5) * spacing_z
        min_z = min(v.co.z for v in obj.data.vertices)
        obj.location = Vector((x, -z, -min_z))
        mat = ck.material(rec["kit"], (0.62, 0.44, 0.34) if rec["group"] == "wrecks" else (0.58, 0.62, 0.66), 0.75, 0.2)
        ck.ensure_uv_and_materials(obj, mat)

    world = bpy.data.worlds.new("w")
    if getattr(world, "node_tree", None) is None:
        world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.76, 0.80, 0.85, 1)
    bpy.context.scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (0.85, 0.25, 0.65)
    bpy.context.scene.collection.objects.link(sun)
    span_x = max(cols * spacing_x, 80.0)
    span_z = max(rows * spacing_z, 80.0)
    ground_size = max(320.0, span_z * 2.2)
    bpy.ops.mesh.primitive_plane_add(size=ground_size, location=(0, 0, -0.02))
    bpy.context.object.data.materials.append(ck.material("ground", (0.42, 0.40, 0.36), 0.95))
    os.makedirs(os.path.dirname(sheet_path), exist_ok=True)
    if small_batch and lod_records:
        span = max(max_dim * 2.5, spacing_x * cols * 1.15)
        cam_loc = Vector((-span * 0.55, -span * 0.85, span * 0.42))
        look_at = Vector((0, 0, max_dim * 0.45))
        sk.render(sheet_path, 1600, 960, cam_loc, look_at, lens=36, samples=24)
    else:
        # Place the camera far enough back along -Y / +Z so both the front and back rows stay inside the 16:9.6 FOV.
        dist = max(span_z * 1.45, span_x * 1.35)
        cam_y = -dist * 0.92
        cam_z = dist * 0.58
        look_at = Vector((0, -spacing_z * 0.45, 2))
        sk.render(sheet_path, 1600, 960, Vector((0, cam_y, cam_z)), look_at, lens=32, samples=24)


def inspect_existing_lods(targets, lod_dir, check_orphans=False):
    records = []
    missing = []
    expected_files = set()
    for kit_data in targets:
        fname = f"{kit_data['kit']}_LOD.obj"
        expected_files.add(fname)
        lod_path = os.path.join(lod_dir, fname)
        if os.path.isfile(lod_path):
            records.append(
                {
                    "kit": kit_data["kit"],
                    "group": kit_data["group"],
                    "orig": kit_data,
                    "lod": inspect_obj(lod_path),
                }
            )
        else:
            missing.append(fname)

    orphans = []
    if check_orphans and os.path.isdir(lod_dir):
        for path in sorted(glob.glob(os.path.join(lod_dir, "*_LOD.obj"))):
            fname = os.path.basename(path)
            if fname not in expected_files:
                orphans.append(fname)
    return records, missing, orphans


def audit_lod_offsets(lod_records, missing=None, orphans=None, max_drift=MAX_LOD_MINY_DRIFT):
    missing = missing or []
    orphans = orphans or []
    drifts = []
    max_abs_dy = 0.0
    max_abs_dx = 0.0
    max_abs_dz = 0.0
    for rec in lod_records:
        orig = rec["orig"]
        lod = rec["lod"]
        dy = lod["min"][1] - orig["min"][1]
        dx = lod["center"][0] - orig["center"][0]
        dz = lod["center"][2] - orig["center"][2]
        max_abs_dy = max(max_abs_dy, abs(dy))
        max_abs_dx = max(max_abs_dx, abs(dx))
        max_abs_dz = max(max_abs_dz, abs(dz))
        if abs(dy) > max_drift:
            drifts.append((rec["kit"], orig["min"][1], lod["min"][1], dy, dx, dz))

    print(f"\n=== LOD Ground/Origin Offset Audit (max |dMinY| <= {max_drift:.2f}) ===")
    print(
        f"Checked: {len(lod_records)} LOD(s) | Max |dMinY|: {max_abs_dy:.5f} | "
        f"Max |dCenterX|: {max_abs_dx:.5f} | Max |dCenterZ|: {max_abs_dz:.5f}"
    )
    if missing:
        print(f"MISSING LOD files ({len(missing)}): {', '.join(missing)}")
    if orphans:
        print(f"ORPHAN LOD files ({len(orphans)}): {', '.join(orphans)}")
    if drifts:
        print(f"DRIFTED LODs ({len(drifts)} with |dMinY| > {max_drift:.2f}):")
        for kit, orig_y, lod_y, dy, dx, dz in drifts:
            print(
                f"  - {kit}: orig_minY={orig_y:.5f}, lod_minY={lod_y:.5f}, "
                f"dMinY={dy:+.5f}, dCenter=({dx:+.5f}, {dz:+.5f})"
            )
    if not drifts and not missing and not orphans:
        print("Status: OK (0 errors; all checked LODs match source min_y within tolerance)")
    return drifts


def audit_headroom_and_geometry(limits, lod_records):
    sys.path.insert(0, os.path.dirname(__file__))
    import mesh_bounds as mb  # noqa: E402

    max_chunk = limits.get("MAX_PARTS_PER_CHUNK", 1500)
    road_reserve = max_chunk // 3
    non_road_headroom = max_chunk - road_reserve

    over_tri_budget = []
    geom_issues = []
    min_pre_cap = max_chunk
    orig_parts = 0
    for rec in lod_records:
        group = rec["group"]
        budget = KIT_TRI_BUDGET.get(group, 3500)
        lod_tris = rec["lod"]["tris"]
        if lod_tris > budget:
            over_tri_budget.append((rec["kit"], group, lod_tris, budget))
        full_parts = max(1, rec["orig"]["full_parts"])
        orig_parts += full_parts
        min_pre_cap = min(min_pre_cap, max_chunk // full_parts)
        g = mb.audit_obj_geometry(rec["lod"]["path"])
        uv_missing = rec["lod"]["uvs"] < 1
        bad_uvs = rec["lod"]["bad_uvs"]
        if g["dup_verts"] or g["degen_faces"] or g["zero_normals"] or uv_missing or bad_uvs:
            geom_issues.append(
                (rec["kit"], g["dup_verts"], g["degen_faces"], g["zero_normals"], rec["lod"]["uvs"], bad_uvs)
            )

    parts_saved = orig_parts - len(lod_records)
    print("\n=== MapBudget Chunk-Cap Headroom & LOD Geometry Audit ===")
    print(
        f"Chunk cap: {max_chunk} parts | Road ceiling (MAX_PARTS_PER_CHUNK/3): {road_reserve} | "
        f"Remaining non-road chunk headroom: {non_road_headroom} parts"
    )
    print(
        f"Per-kit capacity: min {min_pre_cap} -> {max_chunk} parts/chunk "
        f"({max_chunk / max(1, min_pre_cap):.1f}x worst-case gain) | "
        f"Multi-part compression: {orig_parts} -> {len(lod_records)} MeshParts ({parts_saved} parts saved)"
    )
    if over_tri_budget:
        print(f"OVER TRI BUDGET ({len(over_tri_budget)}): {over_tri_budget}")
    if geom_issues:
        print(f"LOD GEOMETRY ISSUES ({len(geom_issues)}): {geom_issues}")
    if not over_tri_budget and not geom_issues:
        print("Headroom & Geometry Status: OK (0 tri-budget overflows, 0 dup verts, 0 degen faces, 0 zero normals, all [0, 1] UVs present)")
    return over_tri_budget, geom_issues


def print_summary(limits, summary, lod_records, missing=None, orphans=None):
    print("=== MapBudget Limits (src/shared/Config/MapBudget.luau) ===")
    for key in (
        "MAX_PARTS_TOTAL",
        "MAX_PARTS_PER_CHUNK",
        "CHUNK_SIZE",
        "MAX_POINT_LIGHTS",
        "STREAMING_MIN_RADIUS",
        "STREAMING_TARGET_RADIUS",
        "MAX_ROAD_SEGMENT_PARTS",
    ):
        if key in limits:
            print(f"  {key:24s} = {limits[key]}")

    print("\n=== Per-Group Mesh Budget Summary (excluding lod/) ===")
    print(f"{'Group':18s} {'Kits':>5s} {'Files':>6s} {'Faces':>8s} {'Tris':>8s} {'Verts':>8s} {'Target/Kit':>11s} {'Over':>5s}")
    print("-" * 76)
    grand_files = grand_faces = grand_tris = grand_verts = 0
    for group, kits in summary.items():
        budget = KIT_TRI_BUDGET.get(group, 3500)
        files = sum(k["files"] for k in kits.values())
        faces = sum(k["faces"] for k in kits.values())
        tris = sum(k["tris"] for k in kits.values())
        verts = sum(k["verts"] for k in kits.values())
        over = sum(1 for k in kits.values() if k["tris"] > budget)
        grand_files += files
        grand_faces += faces
        grand_tris += tris
        grand_verts += verts
        print(f"{group:18s} {len(kits):5d} {files:6d} {faces:8d} {tris:8d} {verts:8d} {budget:11d} {over:5d}")
    print("-" * 76)
    print(f"{'TOTAL':18s} {'':5s} {grand_files:6d} {grand_faces:8d} {grand_tris:8d} {grand_verts:8d}")

    if lod_records:
        max_chunk_parts = limits.get("MAX_PARTS_PER_CHUNK", 1500)
        print("\n=== Generated LOD Meshes & Savings Table ===")
        print(
            f"{'Kit':18s} {'Group':7s} {'Parts':>7s} {'OrigTris':>9s} {'LODTris':>8s} "
            f"{'Saved':>7s} {'ChunkCap':>11s} {'OrigSize':>19s} {'LODSize':>19s} {'dMinY':>6s}"
        )
        print("-" * 120)
        tot_orig_tris = tot_lod_tris = tot_orig_parts = tot_lod_parts = 0
        for rec in lod_records:
            orig = rec["orig"]
            lod = rec["lod"]
            saved = 1.0 - (lod["tris"] / max(1, orig["tris"]))
            cap_before = max_chunk_parts // orig["full_parts"]
            cap_after = max_chunk_parts
            osz = f"{orig['size'][0]:.1f}x{orig['size'][1]:.1f}x{orig['size'][2]:.1f}"
            lsz = f"{lod['size'][0]:.1f}x{lod['size'][1]:.1f}x{lod['size'][2]:.1f}"
            dy = lod["min"][1] - orig["min"][1]
            tot_orig_tris += orig["tris"]
            tot_lod_tris += lod["tris"]
            tot_orig_parts += orig["full_parts"]
            tot_lod_parts += 1
            print(
                f"{rec['kit']:18s} {rec['group']:7s} {orig['full_parts']:>2d} -> 1 "
                f"{orig['tris']:9d} {lod['tris']:8d} {saved * 100:6.1f}% "
                f"{cap_before:>4d}->{cap_after:<4d} {osz:>19s} {lsz:>19s} {dy:+6.2f}"
            )
        print("-" * 120)
        tot_saved = 1.0 - (tot_lod_tris / max(1, tot_orig_tris))
        print(
            f"{'TOTAL':18s} {str(len(lod_records)):7s} {tot_orig_parts:>2d} -> {tot_lod_parts:<2d} "
            f"{tot_orig_tris:9d} {tot_lod_tris:8d} {tot_saved * 100:6.1f}%"
        )
        return audit_lod_offsets(lod_records, missing=missing, orphans=orphans)
    return audit_lod_offsets([], missing=missing, orphans=orphans)


def main(argv=None):
    parser = argparse.ArgumentParser(description="Measure per-kit mesh budgets and generate LOD OBJs.")
    root = repo_root()
    parser.add_argument("--root", default=os.path.join(root, "assets", "meshes"))
    parser.add_argument("--lod-dir", default=os.path.join(root, "assets", "meshes", "lod"))
    parser.add_argument("--budget", default=os.path.join(root, "src", "shared", "Config", "MapBudget.luau"))
    parser.add_argument("--ratio", type=float, default=DEFAULT_RATIO)
    parser.add_argument("--only", default="", help="Optional comma-separated kit names to process")
    parser.add_argument("--report-only", action="store_true")
    parser.add_argument("--sheet", default="", help="Optional PNG path for visual contact sheet render")
    args = parser.parse_args(argv)

    limits = load_map_budget(args.budget)
    summary = scan_meshes(args.root)
    targets = select_lod_targets(summary)
    if args.only:
        only_kits = {k.strip() for k in args.only.split(",") if k.strip()}
        targets = [t for t in targets if t["kit"] in only_kits]
        missing = sorted(only_kits - {t["kit"] for t in targets})
        if missing:
            raise SystemExit(f"Unknown or non-target kit(s) in --only: {', '.join(missing)}")

    lod_records = []
    missing = []
    orphans = []
    if args.report_only:
        lod_records, missing, orphans = inspect_existing_lods(
            targets, args.lod_dir, check_orphans=not bool(args.only)
        )
    else:
        try:
            import bpy  # noqa: F401
        except ImportError as exc:
            raise SystemExit("Blender (bpy) is required unless --report-only is passed.") from exc
        for kit_data in targets:
            out_path = os.path.join(args.lod_dir, f"{kit_data['kit']}_LOD.obj")
            lod_info = decimate_kit_in_blender(kit_data, out_path, args.ratio)
            lod_records.append(
                {
                    "kit": kit_data["kit"],
                    "group": kit_data["group"],
                    "orig": kit_data,
                    "lod": lod_info,
                }
            )
    if args.sheet and lod_records:
        render_contact_sheet(lod_records, args.sheet)

    drifts = print_summary(limits, summary, lod_records, missing=missing, orphans=orphans)
    over_tri_budget, geom_issues = audit_headroom_and_geometry(limits, lod_records)
    if drifts or missing or orphans or over_tri_budget or geom_issues:
        raise SystemExit(
            f"LOD audit failed: {len(drifts)} drift(s), {len(missing)} missing, "
            f"{len(orphans)} orphan(s), {len(over_tri_budget)} tri overflow(s), {len(geom_issues)} geometry issue(s)."
        )


if __name__ == "__main__":
    cli = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    main(cli)
