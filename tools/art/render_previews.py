"""Render 800x500 3/4-view studio PNG previews of every car, part kit, wreck, and prop in assets/meshes.

Re-runnable and incremental: stores source OBJ SHA-256 hashes in assets/previews/manifest.json and skips
unchanged models unless --force is passed. Outputs are read automatically by tools/report/make_report.py.

Usage (Blender 5.3.1 headless):
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools/art/render_previews.py
  ... -- --only Coupe,Prop_Crane --force --samples 16
"""
import argparse
import glob
import hashlib
import json
import math
import os
import re
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
sys.path.insert(0, SCRIPT_DIR)

try:
    import bpy  # noqa: E402
    from mathutils import Vector  # noqa: E402
except ImportError:
    bpy = None
    Vector = None
import car_kit as ck  # noqa: E402

RENDER_VERSION = "g16-v2"
WIDTH = 800
HEIGHT = 500

# Prop/Part/Wreck color lookup by filename prefix or part suffix
PROP_COLORS = {
    "Tyre": (0.04, 0.04, 0.045, 0.9, 0.0),
    "Tyres": (0.04, 0.04, 0.045, 0.9, 0.0),
    "Brake": (0.34, 0.34, 0.38, 0.5, 0.7),
    "Rim": (0.74, 0.76, 0.80, 0.25, 0.85),
    "Door": (0.22, 0.45, 0.78, 0.32, 0.25),
    "Hood": (0.85, 0.28, 0.12, 0.32, 0.25),
    "Engine": (0.45, 0.48, 0.52, 0.42, 0.75),
    "Seat": (0.32, 0.26, 0.22, 0.85, 0.0),
    "GlassPane": (0.25, 0.52, 0.68, 0.08, 0.5),
    "PassRigTire": (0.06, 0.06, 0.07, 0.85, 0.05),
    "Barrel_Drum": (0.76, 0.22, 0.10, 0.5, 0.35),
    "Barrel_Rings": (0.40, 0.42, 0.45, 0.45, 0.65),
    "BarrelRust_Drum": (0.44, 0.21, 0.12, 0.85, 0.35),
    "BarrelRust_Rings": (0.28, 0.24, 0.22, 0.75, 0.50),
    "BarrelHazard_Drum": (0.92, 0.70, 0.10, 0.45, 0.30),
    "BarrelHazard_Band": (0.16, 0.18, 0.22, 0.55, 0.50),
    "TyreBig_Chock": (0.56, 0.40, 0.22, 0.85, 0.0),
    "TyreBig_Tyres": (0.04, 0.04, 0.045, 0.9, 0.0),
    "TyrePile_Tyres": (0.04, 0.04, 0.045, 0.9, 0.0),
    "TyreStack_Tyres": (0.04, 0.04, 0.045, 0.9, 0.0),
    "TyreWall_Tyres": (0.04, 0.04, 0.045, 0.9, 0.0),
    "FenceWood_Posts": (0.42, 0.29, 0.16, 0.9, 0.0),
    "FenceWood_Rails": (0.58, 0.42, 0.24, 0.88, 0.0),
    "FenceRust_Posts": (0.34, 0.26, 0.22, 0.75, 0.55),
    "FenceRust_Sheets": (0.52, 0.28, 0.18, 0.85, 0.40),
    "FenceSteel_Posts": (0.28, 0.30, 0.34, 0.50, 0.70),
    "FenceSteel_Rail": (0.78, 0.80, 0.84, 0.35, 0.80),
    "Billboard_Frame": (0.25, 0.27, 0.32, 0.55, 0.5),
    "Billboard_Panel": (0.92, 0.76, 0.12, 0.45, 0.0),
    "CableDrum_Drum": (0.62, 0.46, 0.26, 0.85, 0.0),
    "CableDrum_Cable": (0.14, 0.14, 0.16, 0.75, 0.3),
    "Cone_Cone": (0.94, 0.36, 0.06, 0.45, 0.0),
    "Cone_Band": (0.95, 0.95, 0.96, 0.35, 0.0),
    "Container_Shell": (0.78, 0.34, 0.12, 0.6, 0.3),
    "Container_Ribs": (0.72, 0.30, 0.10, 0.6, 0.3),
    "Container_Doors": (0.65, 0.26, 0.09, 0.6, 0.3),
    "Container_Hardware": (0.35, 0.36, 0.40, 0.45, 0.7),
    "Crane_Mast": (0.92, 0.68, 0.08, 0.45, 0.25),
    "Crane_Magnet": (0.22, 0.23, 0.26, 0.5, 0.75),
    "Crate_Planks": (0.58, 0.42, 0.24, 0.85, 0.0),
    "Crate_Frame": (0.42, 0.28, 0.15, 0.9, 0.0),
    "CrushedCube_Cube": (0.50, 0.52, 0.56, 0.65, 0.5),
    "CrushedCube_Bands": (0.20, 0.20, 0.22, 0.5, 0.7),
    "EngineHoist_Hoist": (0.82, 0.16, 0.12, 0.45, 0.3),
    "EngineHoist_Chain": (0.38, 0.40, 0.44, 0.4, 0.8),
    "FenceSection_Posts": (0.46, 0.48, 0.52, 0.5, 0.7),
    "FenceSection_Mesh": (0.62, 0.64, 0.68, 0.5, 0.8),
    "Forklift_Body": (0.95, 0.68, 0.06, 0.42, 0.20),
    "Forklift_Trim": (0.14, 0.15, 0.18, 0.52, 0.55),
    "Forklift_Mast": (0.18, 0.19, 0.22, 0.55, 0.5),
    "Forklift_Forks": (0.35, 0.37, 0.40, 0.45, 0.75),
    "Forklift_Wheels": (0.04, 0.04, 0.045, 0.9, 0.0),
    "FuelPump_Pump": (0.82, 0.14, 0.10, 0.45, 0.3),
    "FuelPump_Details": (0.12, 0.14, 0.16, 0.45, 0.4),
    "JerryCan_Can": (0.82, 0.14, 0.10, 0.45, 0.2),
    "JerseyBarrier_Barrier": (0.70, 0.70, 0.68, 0.9, 0.0),
    "JerseyBarrier_Hazard": (0.94, 0.62, 0.08, 0.55, 0.0),
    "Pallet_Pallet": (0.64, 0.48, 0.28, 0.9, 0.0),
    "PipeStack_Pipes": (0.58, 0.61, 0.65, 0.38, 0.75),
    "ScrapBin_Bin": (0.16, 0.48, 0.32, 0.65, 0.35),
    "ScrapBin_Rim": (0.22, 0.24, 0.28, 0.55, 0.5),
    "ScrapHeap_Scrap": (0.52, 0.34, 0.24, 0.85, 0.35),
    "Shack_Walls": (0.82, 0.78, 0.66, 0.85, 0.0),
    "Shack_Roof": (0.28, 0.30, 0.34, 0.8, 0.1),
    "Shack_Doors": (0.20, 0.28, 0.36, 0.5, 0.2),
    "SignPost_Post": (0.32, 0.34, 0.38, 0.6, 0.4),
    "SignPost_Board": (0.96, 0.78, 0.08, 0.45, 0.0),
    "StreetLamp_Pole": (0.26, 0.28, 0.32, 0.5, 0.6),
    "StreetLamp_Head": (0.22, 0.24, 0.28, 0.5, 0.6),
    "StreetLamp_Glow": (1.0, 0.92, 0.65, 0.2, 0.0),
    "ToolChest_Chest": (0.78, 0.14, 0.10, 0.4, 0.35),
    "ToolChest_Trim": (0.74, 0.76, 0.80, 0.3, 0.8),
    "WaterTank_Tank": (0.74, 0.77, 0.81, 0.42, 0.65),
    "WaterTank_Legs": (0.32, 0.34, 0.38, 0.55, 0.6),
    "WorkBench_Top": (0.58, 0.42, 0.24, 0.85, 0.0),
    "WorkBench_Legs": (0.22, 0.24, 0.28, 0.55, 0.55),
    "Wreck_Shell": (0.46, 0.22, 0.14, 0.88, 0.25),
    "Wreck_Rust": (0.14, 0.06, 0.03, 0.95, 0.1),
    "Wreck_Blocks": (0.46, 0.46, 0.45, 0.9, 0.0),
    "CrewShed_Walls": (0.36, 0.44, 0.48, 0.72, 0.35),
    "CrewShed_Roof": (0.78, 0.34, 0.14, 0.60, 0.35),
    "CrewShed_Doors": (0.18, 0.21, 0.25, 0.50, 0.55),
    "HydraulicShear_Frame": (0.90, 0.50, 0.08, 0.48, 0.35),
    "HydraulicShear_Jaw": (0.16, 0.17, 0.20, 0.45, 0.70),
    "HydraulicShear_Piston": (0.82, 0.85, 0.90, 0.22, 0.88),
    "PressWreck_Shell": (0.24, 0.42, 0.46, 0.72, 0.35),
    "PressWreck_Bands": (0.14, 0.15, 0.17, 0.55, 0.65),
    "PressWreck_Trim": (0.64, 0.66, 0.70, 0.42, 0.75),
    "CrewTrophy_Base": (0.28, 0.21, 0.15, 0.82, 0.15),
    "CrewTrophy_Trophy": (0.96, 0.76, 0.18, 0.24, 0.88),
    "DustBeacon_Mast": (0.44, 0.41, 0.36, 0.62, 0.55),
    "DustBeacon_Dome": (1.00, 0.46, 0.03, 0.20, 0.00),
    "UtilityTrailer_Body": (0.45, 0.47, 0.52, 0.42, 0.25),
    "UtilityTrailer_Trim": (0.14, 0.15, 0.18, 0.55, 0.45),
    "UtilityTrailer_LampR": (0.88, 0.08, 0.08, 0.30, 0.00),
}

RUST_PALETTE = [
    (0.42, 0.19, 0.11),
    (0.35, 0.22, 0.15),
    (0.30, 0.31, 0.33),
    (0.46, 0.36, 0.24),
]


def discover_models(meshes_root, prefer_game_lite=False, prefer_narrow=False, prefer_narrow_lite=False):
    """Return ordered list of preview targets covering every unique car, part kit, wreck, and prop."""
    targets = []

    def files_for(subdir, prefix_filter=None):
        folder = os.path.join(meshes_root, subdir)
        if not os.path.isdir(folder):
            return []
        out = [f for f in sorted(os.listdir(folder)) if f.endswith(".obj")]
        if prefix_filter:
            out = [f for f in out if prefix_filter(f)]
        return [os.path.join(folder, f) for f in out]

    seen_cars = set()
    if prefer_narrow or prefer_narrow_lite:
        narrow_label = "cars_narrow_lite" if prefer_narrow_lite else "cars_narrow"
        narrow_sub = os.path.join(meshes_root, narrow_label)
        if os.path.isdir(narrow_sub):
            for name in sorted({f.split("_")[0] for f in os.listdir(narrow_sub) if f.endswith(".obj")}):
                if name in seen_cars:
                    continue
                seen_cars.add(name)
                spec = ck.CARS.get(name, {})
                targets.append(
                    {
                        "name": name,
                        "kind": "car",
                        "car_key": name,
                        "source_dir": narrow_label,
                        "track": float(spec.get("nt", 3.2)),
                        "add_wheels": True,
                        "files": files_for(narrow_label, lambda f, n=name: f.startswith(n + "_")),
                        "color": spec.get("color", (0.25, 0.55, 0.35)),
                        "stripe": spec.get("stripe", (0.96, 0.96, 0.96)),
                    }
                )
    if prefer_game_lite:
        for subdir, label in (("cars_game_lite", "cars_game_lite"), ("cars_lite", "cars_lite")):
            sub_dir = os.path.join(meshes_root, subdir)
            if os.path.isdir(sub_dir):
                for name in sorted({f.split("_")[0] for f in os.listdir(sub_dir) if f.endswith(".obj")}):
                    if name in seen_cars:
                        continue
                    seen_cars.add(name)
                    spec = ck.CARS.get(name, {})
                    targets.append(
                        {
                            "name": name,
                            "kind": "car",
                            "car_key": name,
                            "source_dir": label,
                            "track": 3.9,
                            "add_wheels": True,
                            "files": files_for(subdir, lambda f, n=name: f.startswith(n + "_")),
                            "color": spec.get("color", (0.7, 0.25, 0.2)),
                            "stripe": spec.get("stripe", (0.96, 0.96, 0.96)),
                        }
                    )

    # 1. Default-track full cars in assets/meshes/cars/
    cars_dir = os.path.join(meshes_root, "cars")
    if os.path.isdir(cars_dir):
        car_names = sorted({f.split("_")[0] for f in os.listdir(cars_dir) if f.endswith(".obj")})
        for name in car_names:
            if name in seen_cars:
                continue
            seen_cars.add(name)
            spec = ck.CARS.get(name, {})
            targets.append(
                {
                    "name": name,
                    "kind": "car",
                    "car_key": name,
                    "source_dir": "cars",
                    "track": 3.9,
                    "add_wheels": True,
                    "files": files_for("cars", lambda f, n=name: f.startswith(n + "_")),
                    "color": spec.get("color", (0.7, 0.25, 0.2)),
                    "stripe": spec.get("stripe", (0.96, 0.96, 0.96)),
                }
            )

    # 1b. Game-wide lite cars in assets/meshes/cars_game_lite/ (for sets not in cars/, e.g. DuneBuggy/DumpTruck/etc.)
    game_lite_dir = os.path.join(meshes_root, "cars_game_lite")
    if os.path.isdir(game_lite_dir):
        gl_names = sorted({f.split("_")[0] for f in os.listdir(game_lite_dir) if f.endswith(".obj")})
        for name in gl_names:
            if name in seen_cars:
                continue
            seen_cars.add(name)
            spec = ck.CARS.get(name, {})
            targets.append(
                {
                    "name": name,
                    "kind": "car",
                    "car_key": name,
                    "track": 3.9,
                    "add_wheels": True,
                    "files": files_for("cars_game_lite", lambda f, n=name: f.startswith(n + "_")),
                    "color": spec.get("color", (0.7, 0.25, 0.2)),
                    "stripe": spec.get("stripe", (0.96, 0.96, 0.96)),
                }
            )

    # 2. Additional car models only present in cars_narrow/
    narrow_dir = os.path.join(meshes_root, "cars_narrow")
    if os.path.isdir(narrow_dir):
        narrow_names = sorted({f.split("_")[0] for f in os.listdir(narrow_dir) if f.endswith(".obj")})
        for name in narrow_names:
            if name in seen_cars:
                continue
            seen_cars.add(name)
            spec = ck.CARS.get(name, {})
            targets.append(
                {
                    "name": name,
                    "kind": "car",
                    "car_key": name,
                    "track": float(spec.get("nt", 3.2)),
                    "add_wheels": True,
                    "files": files_for("cars_narrow", lambda f, n=name: f.startswith(n + "_")),
                    "color": spec.get("color", (0.25, 0.55, 0.35)),
                    "stripe": spec.get("stripe", (0.96, 0.96, 0.96)),
                }
            )

    # 3. Work vehicles (add matching studio wheels: Forklift on 4 wheels, UtilityTrailer on single mid-axle)
    work_dir = os.path.join(meshes_root, "work")
    if os.path.isdir(work_dir):
        work_names = sorted({f.split("_")[0] for f in os.listdir(work_dir) if f.endswith(".obj")})
        for name in work_names:
            targets.append(
                {
                    "name": name,
                    "kind": "work",
                    "track": 3.5 if name == "UtilityTrailer" else 3.9,
                    "add_wheels": True,
                    "files": files_for("work", lambda f, n=name: f.startswith(n + "_")),
                }
            )

    # 4. Physical parts kit (+ assembled Wheel from Tyre, Rim, Brake)
    parts_dir = os.path.join(meshes_root, "parts")
    if os.path.isdir(parts_dir):
        wheel_files = [os.path.join(parts_dir, f) for f in ("part_Tyre.obj", "part_Rim.obj", "part_Brake.obj")
                       if os.path.exists(os.path.join(parts_dir, f))]
        if wheel_files:
            targets.append({"name": "Part_Wheel", "kind": "part", "add_wheels": False, "files": wheel_files})
        for fname in sorted(os.listdir(parts_dir)):
            if not fname.endswith(".obj") or fname in ("part_Tyre.obj", "part_Rim.obj", "part_Brake.obj"):
                continue
            stem = os.path.splitext(fname)[0].replace("part_", "")
            targets.append(
                {
                    "name": f"Part_{stem}",
                    "kind": "part",
                    "add_wheels": False,
                    "files": [os.path.join(parts_dir, fname)],
                }
            )

    # 5. Wrecks (combine Body + Trim + Interior; skip _Lite decimation duplicate)
    wrecks_dir = os.path.join(meshes_root, "wrecks")
    if os.path.isdir(wrecks_dir):
        wreck_cars = sorted(
            {
                m.group(1)
                for f in os.listdir(wrecks_dir)
                if f.endswith(".obj")
                for m in [re.match(r"^Wreck_([A-Za-z0-9]+)_", f)]
                if m
            }
        )
        for idx, car_name in enumerate(wreck_cars):
            wfiles = [
                os.path.join(wrecks_dir, f)
                for f in sorted(os.listdir(wrecks_dir))
                if f.startswith(f"Wreck_{car_name}_") and not f.endswith("_Lite.obj") and f.endswith(".obj")
            ]
            if wfiles:
                targets.append(
                    {
                        "name": f"Wreck_{car_name}",
                        "kind": "wreck",
                        "add_wheels": False,
                        "rust": RUST_PALETTE[idx % len(RUST_PALETTE)],
                        "files": wfiles,
                    }
                )

    # 6. Props (all multi-part props grouped cleanly)
    props_dir = os.path.join(meshes_root, "props")
    if os.path.isdir(props_dir):
        prop_names = sorted(
            {
                m.group(1)
                for f in os.listdir(props_dir)
                if f.endswith(".obj")
                for m in [re.match(r"^prop_([A-Za-z0-9]+)_", f)]
                if m
            }
        )
        for pname in prop_names:
            pfiles = [
                os.path.join(props_dir, f)
                for f in sorted(os.listdir(props_dir))
                if f.startswith(f"prop_{pname}_") and f.endswith(".obj")
            ]
            if pfiles:
                targets.append(
                    {
                        "name": f"Prop_{pname}",
                        "kind": "prop",
                        "add_wheels": False,
                        "files": pfiles,
                    }
                )

    return targets


def target_hash(target, samples):
    h = hashlib.sha256()
    h.update(f"{RENDER_VERSION}:{samples}:{target['kind']}:{target['add_wheels']}".encode("utf-8"))
    for path in target["files"]:
        rel = os.path.relpath(path, REPO_ROOT).replace("\\", "/")
        h.update(rel.encode("utf-8"))
        with open(path, "rb") as fh:
            h.update(fh.read())
    return h.hexdigest()


def make_mat(name, rgb, rough=0.55, metal=0.0, emit=0.0):
    m = bpy.data.materials.new(name)
    if getattr(m, "node_tree", None) is None:
        m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        if emit > 0 and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emit
    return m


def material_for_obj(filename, target):
    stem = os.path.splitext(filename)[0]
    kind = target["kind"]
    if kind == "car":
        part = stem.split("_")[-1]
        if part == "Body":
            return make_mat(stem, target["color"], 0.32, 0.25)
        if part == "Roof":
            return make_mat(stem, (0.93, 0.91, 0.85), 0.42, 0.1)
        if part == "Stripe":
            return make_mat(stem, target.get("stripe", (0.96, 0.96, 0.96)), 0.35, 0.1)
        if part == "Glass":
            return make_mat(stem, (0.07, 0.14, 0.22), 0.06, 0.55)
        if part == "Trim":
            return make_mat(stem, (0.09, 0.09, 0.11), 0.78, 0.1)
        if part == "Interior":
            return make_mat(stem, (0.14, 0.13, 0.12), 0.9, 0.0)
        if part == "Boom":
            return make_mat(stem, (0.95, 0.72, 0.08), 0.42, 0.25)
        if part == "Beacon":
            return make_mat(stem, (1.0, 0.62, 0.05), 0.3, 0.0, 1.8)
        if part == "LampF":
            return make_mat(stem, (1.0, 0.94, 0.72), 0.25, 0.0, 1.6)
        if part == "LampR":
            return make_mat(stem, (0.88, 0.08, 0.08), 0.3, 0.0, 1.2)
    elif kind == "wreck":
        part = stem.split("_")[-1]
        if part == "Body":
            return make_mat(stem, target["rust"], 0.88, 0.2)
        if part == "Trim":
            return make_mat(stem, (0.14, 0.13, 0.13), 0.85, 0.2)
        if part == "Interior":
            return make_mat(stem, (0.12, 0.11, 0.10), 0.92, 0.0)
    else:
        clean = re.sub(r"^(prop_|part_)", "", stem)
        if clean in PROP_COLORS:
            r, g, b, rough, metal = PROP_COLORS[clean]
            emit = 1.1 if "Dome" in clean else (1.6 if "Glow" in clean or clean.endswith("_LampR") else 0.0)
            return make_mat(stem, (r, g, b), rough, metal, emit)
    return make_mat(stem, (0.62, 0.64, 0.68), 0.55, 0.2)


def add_wheels(track, created, wheel_positions=None, radius=1.5):
    tyre_mat = make_mat("WheelTyre", (0.04, 0.04, 0.045), 0.9, 0.0)
    rim_mat = make_mat("WheelRim", (0.70, 0.73, 0.77), 0.28, 0.8)
    positions = wheel_positions or [(sx * track, -1.0, zc) for sx in (-1, 1) for zc in (-4.0, 4.0)]
    for x, y, zc in positions:
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=24,
            radius=radius,
            depth=1.0,
            location=ck.B(x, y, zc),
            rotation=(0, math.radians(90), 0),
        )
        t = bpy.context.object
        t.data.materials.append(tyre_mat)
        created.append(t)

        bpy.ops.mesh.primitive_cylinder_add(
            vertices=16,
            radius=radius * 0.56,
            depth=1.05,
            location=ck.B(x, y, zc),
            rotation=(0, math.radians(90), 0),
        )
        r = bpy.context.object
        r.data.materials.append(rim_mat)
        created.append(r)


def setup_studio(samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.render.resolution_x = WIDTH
    scene.render.resolution_y = HEIGHT
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    try:
        scene.cycles.use_denoising = True
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        scene.cycles.use_denoising = False

    # Soft studio world backdrop
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    if getattr(world, "node_tree", None) is None:
        world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.87, 0.89, 0.92, 1.0)
        bg.inputs[1].default_value = 0.85

    # Studio ground plane (moved vertically per object)
    bpy.ops.mesh.primitive_plane_add(size=1200, location=(0, 0, 0))
    ground = bpy.context.object
    ground.name = "StudioGround"
    ground.data.materials.append(make_mat("StudioGroundMat", (0.84, 0.86, 0.89), 0.92, 0.0))

    # Camera
    cam_data = bpy.data.cameras.new("StudioCam")
    cam_data.lens = 50.0
    cam_data.sensor_width = 36.0
    cam_data.clip_start = 0.05
    cam_data.clip_end = 2000.0
    cam_obj = bpy.data.objects.new("StudioCam", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    # 3-point soft AREA lighting
    lights = []
    for lname, energy in (("KeyLight", 240), ("FillLight", 95), ("RimLight", 110)):
        ldata = bpy.data.lights.new(lname, "AREA")
        ldata.energy = energy
        lobj = bpy.data.objects.new(lname, ldata)
        scene.collection.objects.link(lobj)
        lights.append(lobj)

    return scene, ground, cam_obj, lights


def bounds_of(objs):
    mins = [math.inf, math.inf, math.inf]
    maxs = [-math.inf, -math.inf, -math.inf]
    for obj in objs:
        if obj.type != "MESH" or not obj.data.vertices:
            continue
        mw = obj.matrix_world
        for v in obj.data.vertices:
            w = mw @ v.co
            for i in range(3):
                if w[i] < mins[i]:
                    mins[i] = w[i]
                if w[i] > maxs[i]:
                    maxs[i] = w[i]
    return Vector(mins), Vector(maxs)


def frame_target(ground, cam_obj, lights, objs, name=""):
    bb_min, bb_max = bounds_of(objs)
    center = (bb_min + bb_max) * 0.5
    size = bb_max - bb_min
    radius = max(size.length * 0.5, 0.6)

    # Sit studio floor right beneath lowest point
    ground.location.z = bb_min.z - 0.01

    # Front-3/4 direction in Blender frame (+Y is game front -Z).
    # Flip X for parts whose hero face is -X; flip Y for props whose hero face is +Z (-Y in Blender).
    x_sign = -1.0 if name in ("Part_Wheel", "Part_Door", "Part_PassRigTire") else 1.0
    y_sign = -1.0 if name in ("Prop_Billboard", "Prop_Shack", "Prop_ToolChest", "Prop_FuelPump", "Prop_Container") else 1.0
    z_elev = 0.38 if name in ("RecoveryBuggy", "DumpTruck", "RollbackWrecker", "HeavyWrecker", "Flatbed", "Forklift") else 0.32
    view_dir = Vector((0.72 * x_sign, 0.62 * y_sign, z_elev)).normalized()
    fwd = -view_dir
    world_up = Vector((0.0, 0.0, 1.0))
    right = fwd.cross(world_up).normalized()
    cam_up = right.cross(fwd).normalized()

    corners = [
        Vector(
            (
                bb_min.x if (i & 1) == 0 else bb_max.x,
                bb_min.y if (i & 2) == 0 else bb_max.y,
                bb_min.z if (i & 4) == 0 else bb_max.z,
            )
        )
        for i in range(8)
    ]
    half_u = max(abs((c - center).dot(right)) for c in corners)
    half_v = max(abs((c - center).dot(cam_up)) for c in corners)
    half_d = max(abs((c - center).dot(view_dir)) for c in corners)

    aspect = WIDTH / HEIGHT
    hfov = 2.0 * math.atan((cam_obj.data.sensor_width * 0.5) / cam_obj.data.lens)
    vfov = 2.0 * math.atan(math.tan(hfov * 0.5) / aspect)
    dist = max(half_u / math.tan(hfov * 0.5), half_v / math.tan(vfov * 0.5)) * 1.15 + half_d * 0.65

    cam_obj.location = center + view_dir * dist
    cam_obj.rotation_euler = (center - cam_obj.location).to_track_quat("-Z", "Y").to_euler()

    # Scale soft lights proportionally around the subject (aligned with camera quadrant)
    d = max(radius * 3.0, 4.0)
    specs = [
        (center + Vector((0.9 * x_sign, 1.1 * y_sign, 1.35)).normalized() * d, radius * 2.2, 22.0 * radius * radius),
        (center + Vector((-1.1 * x_sign, 0.7 * y_sign, 0.75)).normalized() * d, radius * 2.6, 10.0 * radius * radius),
        (center + Vector((-0.4 * x_sign, -1.2 * y_sign, 1.0)).normalized() * d, radius * 2.0, 12.0 * radius * radius),
    ]
    for lobj, (pos, lsize, power) in zip(lights, specs):
        lobj.location = pos
        lobj.rotation_euler = (center - pos).to_track_quat("-Z", "Y").to_euler()
        lobj.data.size = lsize
        lobj.data.energy = power


def _spawn_target(target):
    created = []
    for path in target["files"]:
        before = set(bpy.data.objects)
        bpy.ops.wm.obj_import(filepath=path, forward_axis="NEGATIVE_Z", up_axis="Y")
        imported = [o for o in bpy.data.objects if o not in before]
        mat = material_for_obj(os.path.basename(path), target)
        for obj in imported:
            if obj.type == "MESH":
                obj.data.materials.clear()
                obj.data.materials.append(mat)
            created.append(obj)

    if target.get("add_wheels"):
        if target["name"] == "UtilityTrailer":
            add_wheels(target.get("track", 3.5), created, wheel_positions=[(-3.5, -1.1, 0.0), (3.5, -1.1, 0.0)], radius=1.2)
        else:
            add_wheels(target.get("track", 3.9), created)
    return created


def render_one(target, scene, ground, cam_obj, lights, out_png):
    created = _spawn_target(target)

    frame_target(ground, cam_obj, lights, created, target["name"])
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)

    for obj in created:
        mesh = obj.data
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh and mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    for m in list(bpy.data.materials):
        if m.users == 0:
            bpy.data.materials.remove(m)


def render_clearance_sheet(targets, sheet_path, samples):
    scene, ground, cam_obj, lights = setup_studio(samples)
    scene.render.resolution_x = 1920
    scene.render.resolution_y = 1080
    # Keep studio ground fixed at tyre bottom (-2.50) so all vehicles are tested at true axle height.
    ground.location.z = -2.505

    cols = min(4, max(1, len(targets)))
    rows = math.ceil(len(targets) / cols)
    spacing_x = 18.0
    spacing_y = 26.0
    all_objs = []
    for idx, t in enumerate(targets):
        objs = _spawn_target(t)
        col = idx % cols
        row = idx // cols
        dx = (col - (cols - 1) * 0.5) * spacing_x
        dy = ((rows - 1) * 0.5 - row) * spacing_y
        for obj in objs:
            obj.location.x += dx
            obj.location.y += dy
        all_objs.extend(objs)

    bb_min, bb_max = bounds_of(all_objs)
    center = (bb_min + bb_max) * 0.5
    size = bb_max - bb_min
    radius = max(size.length * 0.5, 4.0)

    # Low-3/4 camera angle to inspect wheel-arch clearance and belly-to-ground gap clearly.
    view_dir = Vector((0.68, 0.70, 0.22)).normalized()
    fwd = -view_dir
    right = fwd.cross(Vector((0.0, 0.0, 1.0))).normalized()
    cam_up = right.cross(fwd).normalized()
    corners = [
        Vector(
            (
                bb_min.x if (i & 1) == 0 else bb_max.x,
                bb_min.y if (i & 2) == 0 else bb_max.y,
                bb_min.z if (i & 4) == 0 else bb_max.z,
            )
        )
        for i in range(8)
    ]
    half_u = max(abs((c - center).dot(right)) for c in corners)
    half_v = max(abs((c - center).dot(cam_up)) for c in corners)
    half_d = max(abs((c - center).dot(view_dir)) for c in corners)
    aspect = 1920 / 1080
    hfov = 2.0 * math.atan((cam_obj.data.sensor_width * 0.5) / cam_obj.data.lens)
    vfov = 2.0 * math.atan(math.tan(hfov * 0.5) / aspect)
    dist = max(half_u / math.tan(hfov * 0.5), half_v / math.tan(vfov * 0.5)) * 1.12 + half_d * 0.55

    cam_obj.location = center + view_dir * dist
    cam_obj.rotation_euler = (center - cam_obj.location).to_track_quat("-Z", "Y").to_euler()

    d = max(radius * 2.5, 20.0)
    specs = [
        (center + Vector((0.9, 1.1, 1.4)).normalized() * d, radius * 1.8, 28.0 * radius * radius),
        (center + Vector((-1.1, 0.7, 0.8)).normalized() * d, radius * 2.2, 14.0 * radius * radius),
        (center + Vector((-0.4, -1.2, 1.0)).normalized() * d, radius * 1.8, 16.0 * radius * radius),
    ]
    for lobj, (pos, lsize, power) in zip(lights, specs):
        lobj.location = pos
        lobj.rotation_euler = (center - pos).to_track_quat("-Z", "Y").to_euler()
        lobj.data.size = lsize
        lobj.data.energy = power

    os.makedirs(os.path.dirname(os.path.abspath(sheet_path)), exist_ok=True)
    scene.render.filepath = sheet_path
    bpy.ops.render.render(write_still=True)


def _flat_pixels(img):
    """Return pixel sequence without triggering Pillow 14 getdata() deprecation warnings."""
    if hasattr(img, "get_flattened_data"):
        return list(img.get_flattened_data())
    return list(img.getdata())


def audit_manifest(targets, out_dir, samples, allow_stale_hashes=False):
    """Audit manifest.json parity, source existence, SHA-256 hashes, and PNG dimensions/exposure/borders."""
    import statistics

    manifest_path = os.path.join(out_dir, "manifest.json")
    if not os.path.isfile(manifest_path):
        print(f"ERROR: manifest not found: {manifest_path}")
        return 1

    with open(manifest_path, "r", encoding="utf-8") as fh:
        manifest = json.load(fh)

    png_files = sorted(f for f in os.listdir(out_dir) if f.endswith(".png"))
    expected = {f"{t['name']}.png": t for t in targets}
    manifest_keys = set(manifest.keys())
    png_set = set(png_files)
    expected_keys = set(expected.keys())

    errors = []
    for k in sorted(expected_keys - manifest_keys):
        errors.append(f"Missing in manifest: {k}")
    for k in sorted(manifest_keys - expected_keys):
        errors.append(f"Extra in manifest: {k}")
    for k in sorted(expected_keys - png_set):
        errors.append(f"Missing PNG: {k}")
    for k in sorted(png_set - expected_keys):
        errors.append(f"Orphan PNG: {k}")

    hash_mismatches = []
    source_mismatches = []
    kind_mismatches = []
    missing_sources = []
    by_kind = {}

    for out_name, t in sorted(expected.items()):
        by_kind[t["kind"]] = by_kind.get(t["kind"], 0) + 1
        if out_name not in manifest:
            continue
        entry = manifest[out_name]
        if entry.get("kind") != t["kind"]:
            kind_mismatches.append((out_name, entry.get("kind"), t["kind"]))
        exp_sources = [os.path.relpath(f, REPO_ROOT).replace("\\", "/") for f in t["files"]]
        if entry.get("sources") != exp_sources:
            source_mismatches.append(out_name)
        for rel in entry.get("sources", []):
            if not os.path.isfile(os.path.join(REPO_ROOT, rel)):
                missing_sources.append((out_name, rel))
        digest = target_hash(t, samples)
        if entry.get("hash") != digest:
            hash_mismatches.append((out_name, entry.get("hash"), digest))

    if kind_mismatches:
        errors.append(f"Kind mismatches ({len(kind_mismatches)}): {[x[0] for x in kind_mismatches[:10]]}")
    if source_mismatches:
        errors.append(f"Source list mismatches ({len(source_mismatches)}): {source_mismatches[:10]}")
    if missing_sources:
        errors.append(f"Missing source OBJs ({len(missing_sources)}): {missing_sources[:10]}")
    if hash_mismatches:
        msg = f"Stale SHA-256 hashes at samples={samples} ({len(hash_mismatches)}): {[x[0] for x in hash_mismatches]}"
        if allow_stale_hashes:
            print(f"WARN: {msg}")
        else:
            errors.append(msg)

    pixel_summary = "Pillow not installed (pixel audit skipped)"
    try:
        from PIL import Image
    except ImportError:
        Image = None

    if Image is not None:
        border_coords = [
            (x, y)
            for y in range(HEIGHT)
            for x in range(WIDTH)
            if x < 2 or x >= WIDTH - 2 or y < 2 or y >= HEIGHT - 2
        ]
        border_samples = {}
        means = []
        p50s = []
        near_blacks = []
        near_whites = []
        bad_dims = []

        for out_name in sorted(expected_keys & png_set):
            png_path = os.path.join(out_dir, out_name)
            with Image.open(png_path) as im:
                if im.size != (WIDTH, HEIGHT) or im.mode != "RGBA":
                    bad_dims.append((out_name, im.mode, im.size))
                    continue
                px = im.load()
                border_samples[out_name] = [px[x, y][:3] for (x, y) in border_coords]
                lums = _flat_pixels(im.convert("L"))
                lums_sorted = sorted(lums)
                means.append((sum(lums) / len(lums), out_name))
                p50s.append((lums_sorted[len(lums_sorted) // 2], out_name))
                near_blacks.append((sum(1 for v in lums if v < 15) / len(lums) * 100.0, out_name))
                near_whites.append((sum(1 for v in lums if v > 250) / len(lums) * 100.0, out_name))

        if bad_dims:
            errors.append(f"Unexpected PNG mode/size ({len(bad_dims)}): {bad_dims[:10]}")

        max_clip_pct = 0.0
        worst_clip_name = ""
        if border_samples:
            names_ok = sorted(border_samples.keys())
            n_b = len(border_coords)
            ref = [
                tuple(statistics.median(border_samples[n][i][c] for n in names_ok) for c in range(3))
                for i in range(n_b)
            ]
            clipped = []
            for n in names_ok:
                pts = border_samples[n]
                pct = sum(1 for a, b in zip(pts, ref) if max(abs(a[c] - b[c]) for c in range(3)) > 25) / n_b * 100.0
                if pct > max_clip_pct:
                    max_clip_pct = pct
                    worst_clip_name = n
                if pct >= 0.5:
                    clipped.append((n, pct))
            if clipped:
                errors.append(f"Border-clipped previews (>=0.5% delta): {clipped[:10]}")

        if means:
            pixel_summary = (
                f"RGBA {WIDTH}x{HEIGHT}: {len(means)}/{len(expected_keys)} checked | "
                f"border clip max={max_clip_pct:.3f}% ({worst_clip_name or 'none'}) | "
                f"L mean={min(means)[0]:.1f}..{max(means)[0]:.1f} | "
                f"p50={min(p50s)[0]}..{max(p50s)[0]} | "
                f"near-black(<15) max={max(near_blacks)[0]:.2f}% ({max(near_blacks)[1]}) | "
                f"near-white(>250) max={max(near_whites)[0]:.2f}% ({max(near_whites)[1]})"
            )

    print(
        f"Manifest audit: {len(manifest)} entries, {len(png_files)} PNGs, "
        f"{len(targets)} discovered ({by_kind})"
    )
    print(f"Pixel audit: {pixel_summary}")
    if errors:
        for err in errors:
            print(f"ERROR: {err}")
        return 1
    print("Audit result: OK (0 errors)")
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description="Render 800x500 model previews into assets/previews/.")
    parser.add_argument("--meshes", default=os.path.join(REPO_ROOT, "assets", "meshes"))
    parser.add_argument("--out", default=os.path.join(REPO_ROOT, "assets", "previews"))
    parser.add_argument("--samples", type=int, default=12)
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--audit-manifest", action="store_true", help="Verify manifest.json parity, hashes, and PNG dimensions/exposure without rendering")
    parser.add_argument("--allow-stale-hashes", action="store_true", help="Warn instead of failing on stale manifest SHA-256 hashes during parity/pixel audits")
    parser.add_argument("--only", default="", help="Comma-separated model names or prefixes (e.g. Coupe,Prop_Crane)")
    parser.add_argument("--sheet", default="", help="Optional PNG path to render a multi-vehicle wheel-arch/clearance sheet")
    parser.add_argument("--prefer-game-lite", action="store_true", help="Prefer cars_game_lite / cars_lite over cars/")
    parser.add_argument("--prefer-cars", action="store_true", help="Prefer base cars/ over lite folders for sheets")
    parser.add_argument("--prefer-narrow", action="store_true", help="Prefer cars_narrow/ over cars/")
    parser.add_argument("--prefer-narrow-lite", action="store_true", help="Prefer cars_narrow_lite/ over cars/")
    args = parser.parse_args(argv)

    filters = [s.strip() for s in args.only.split(",") if s.strip()]
    use_game_lite = args.prefer_game_lite or (
        bool(args.sheet) and not (args.prefer_cars or args.prefer_narrow or args.prefer_narrow_lite)
    )
    targets = discover_models(
        args.meshes,
        prefer_game_lite=use_game_lite,
        prefer_narrow=args.prefer_narrow,
        prefer_narrow_lite=args.prefer_narrow_lite,
    )
    if filters:
        targets = [t for t in targets if any(t["name"].startswith(f) or t["name"] == f for f in filters)]

    if args.audit_manifest:
        rc = audit_manifest(targets, args.out, args.samples, allow_stale_hashes=args.allow_stale_hashes)
        if rc != 0:
            sys.exit(rc)
        return

    if args.sheet:
        if bpy is None:
            raise RuntimeError("Blender 'bpy' is required to render clearance sheets")
        if not filters:
            if args.prefer_narrow or args.prefer_narrow_lite:
                src = "cars_narrow_lite" if args.prefer_narrow_lite else "cars_narrow"
                targets = [t for t in targets if t.get("source_dir") == src]
            else:
                default_names = [
                    "RecoveryBuggy", "HeavyWrecker", "RollbackWrecker", "DumpTruck",
                    "DuneBuggy", "Pickup", "TowTruck", "Flatbed",
                ]
                by_name = {t["name"]: t for t in targets}
                targets = [by_name[n] for n in default_names if n in by_name]
        print(f"Rendering clearance sheet ({len(targets)} vehicles) -> {args.sheet}")
        if not targets:
            raise RuntimeError("No clearance-sheet vehicle targets resolved")
        render_clearance_sheet(targets, args.sheet, args.samples)
        return

    os.makedirs(args.out, exist_ok=True)
    manifest_path = os.path.join(args.out, "manifest.json")
    manifest = {}
    if os.path.exists(manifest_path):
        try:
            with open(manifest_path, "r", encoding="utf-8") as fh:
                manifest = json.load(fh)
        except Exception:
            manifest = {}

    todo = []
    for t in targets:
        out_name = f"{t['name']}.png"
        out_png = os.path.join(args.out, out_name)
        digest = target_hash(t, args.samples)
        prev = manifest.get(out_name, {})
        if not args.force and os.path.exists(out_png) and prev.get("hash") == digest:
            print(f"[skip] {out_name}")
            continue
        todo.append((t, out_name, out_png, digest))

    if not todo:
        print(f"All {len(targets)} previews up to date in {args.out}")
        return

    if bpy is None:
        raise RuntimeError(
            f"Blender 'bpy' is required to render {len(todo)} preview(s); "
            "run via Blender --background --python tools/art/render_previews.py"
        )

    scene, ground, cam_obj, lights = setup_studio(args.samples)
    for idx, (t, out_name, out_png, digest) in enumerate(todo, 1):
        print(f"[{idx}/{len(todo)}] rendering {out_name}...")
        render_one(t, scene, ground, cam_obj, lights, out_png)
        manifest[out_name] = {
            "hash": digest,
            "kind": t["kind"],
            "sources": [os.path.relpath(f, REPO_ROOT).replace("\\", "/") for f in t["files"]],
        }
        # Persist manifest incrementally so interrupted runs preserve progress
        with open(manifest_path, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(manifest, fh, indent=2, sort_keys=True)
            fh.write("\n")

    print(f"Rendered {len(todo)} previews ({len(targets) - len(todo)} skipped) into {args.out}")


if __name__ == "__main__":
    cli = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    main(cli)
