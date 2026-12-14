#!/usr/bin/env python3
"""Builds the Day-1 Launch Priority Upload Manifest + Open-Cloud-ready .glb exports.

Filters MT_Gemini_UploadManifest.csv down to the highest-impact launch assets:
  - Westfield Trader Row + Fuel Station (6 enterable buildings)
  - Core Tools & Equipment (6 tools/winches)
  - Core Yard Machines (6 machines)
  - Core Salvage Parts (6 parts)
  - All UI Icons (MT_Gemini_UI_Icons/Icon_*.png)

Run with Blender to also export Open-Cloud-compatible .glb files for every priority mesh:
  blender --background --factory-startup --python tools/art/MT_Gemini_build_launch_pack.py
Or run with standard Python to generate the filtered CSV only:
  python tools/art/MT_Gemini_build_launch_pack.py
"""

import csv
import os

REPO = r"C:\Users\Parker\motor-tycoon"
FULL_MANIFEST = os.path.join(REPO, "MT_Gemini_UploadManifest.csv")
OUT_MANIFEST = os.path.join(REPO, "MT_Gemini_UploadManifest_LaunchPriority.csv")
GLB_DIR = os.path.join(REPO, "MT_Gemini_LaunchPack_GLB")

PRIORITY_ASSETS = {
    # Westfield Trader Row + Fuel Station
    "MillersHardware",
    "IronworksEquipment",
    "LocalScrapDealer",
    "CountyTrailerSales",
    "WestfieldMotors",
    "WestfieldFuelStation",
    # Core Tools
    "CuttingTorch",
    "PlasmaCutter",
    "HydraulicShear",
    "HandCart",
    "MetalDetector",
    "HeavyWinch",
    # Core Yard Machines
    "Crusher",
    "DismantleBay",
    "Shredder",
    "MetalPress",
    "SortingConveyor",
    "RestorationBench",
    # Core Salvage Parts
    "V8EngineBlock",
    "TransmissionBox",
    "SalvageCarDoor",
    "CarHoodPanel",
    "ExhaustMuffler",
    "CopperWireSpool",
}


def convert_obj_to_glb(obj_abs, glb_abs):
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.obj_import(filepath=obj_abs)
    bpy.ops.export_scene.gltf(
        filepath=glb_abs,
        export_format="GLB",
        export_materials="EXPORT",
        export_yup=True,
    )


def main():
    try:
        import bpy  # noqa: F401
        in_blender = True
    except ImportError:
        in_blender = False

    os.makedirs(GLB_DIR, exist_ok=True)
    kept_rows = []
    glb_count = 0

    with open(FULL_MANIFEST, "r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            kind = row["Kind"]
            asset = row["AssetName"]
            if kind == "UiIcon" or asset in PRIORITY_ASSETS:
                rel_path = row["RelativePath"]
                upload_path = rel_path
                if kind in ("MeshCollision", "MeshPart") and rel_path.lower().endswith(".obj"):
                    stem = os.path.splitext(os.path.basename(rel_path))[0]
                    glb_rel = os.path.join("MT_Gemini_LaunchPack_GLB", stem + ".glb")
                    glb_abs = os.path.join(REPO, glb_rel)
                    obj_abs = os.path.join(REPO, rel_path)
                    if in_blender and os.path.exists(obj_abs):
                        convert_obj_to_glb(obj_abs, glb_abs)
                        glb_count += 1
                    if os.path.exists(glb_abs):
                        upload_path = glb_rel
                kept_rows.append([
                    kind,
                    row["Category"],
                    asset,
                    row["SubPart"],
                    rel_path,
                    upload_path,
                    row["LuauTarget"],
                    row["RobloxAssetId"],
                ])

    with open(OUT_MANIFEST, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow([
            "Kind",
            "Category",
            "AssetName",
            "SubPart",
            "RelativePath",
            "OpenCloudPath",
            "LuauTarget",
            "RobloxAssetId",
        ])
        w.writerows(kept_rows)

    print(
        f"LAUNCH PACK READY: {len(kept_rows)} priority upload items "
        f"({len(PRIORITY_ASSETS)} core 3D models + all UI icons) | "
        f"GLBs exported: {glb_count} -> {OUT_MANIFEST}"
    )


if __name__ == "__main__":
    main()
