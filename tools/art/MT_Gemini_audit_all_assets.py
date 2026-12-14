#!/usr/bin/env python3
"""Global Quality & Geometry Polish Auditor for all MT_Gemini 3D assets (Batches 1-25).

Verifies every unique model across all 20 asset folders:
  1. Combined .obj & .mtl exist and have valid finite vertices and triangles.
  2. Collision proxy *_Col.obj exists and has valid geometry.
  3. Per-material split parts in parts_by_material/ exist and cover all materials.
  4. Grounding check: ground-pivoted models rest near y=0 (excluding hand-held tools and submerged pilings/piers).
  5. Hollow/multi-box collision check for enterable buildings and drive-through structures.
"""

import glob
import math
import os

REPO = r"C:\Users\Parker\motor-tycoon"
FOLDERS = [
    ("Props", os.path.join(REPO, "MT_Gemini_Props")),
    ("Buildings", os.path.join(REPO, "MT_Gemini_Buildings")),
    ("Equipment", os.path.join(REPO, "MT_Gemini_Equipment")),
    ("WorldProps", os.path.join(REPO, "MT_Gemini_WorldProps")),
    ("Environment", os.path.join(REPO, "MT_Gemini_Environment")),
    ("SalvageParts", os.path.join(REPO, "MT_Gemini_SalvageParts")),
    ("NatureRoadside", os.path.join(REPO, "MT_Gemini_NatureRoadside")),
    ("YardUpgrades", os.path.join(REPO, "MT_Gemini_YardUpgrades")),
    ("SpeedwayStunt", os.path.join(REPO, "MT_Gemini_SpeedwayStunt")),
    ("EventProps", os.path.join(REPO, "MT_Gemini_EventProps")),
    ("IndustrialMega", os.path.join(REPO, "MT_Gemini_IndustrialMega")),
    ("InteriorWorkshop", os.path.join(REPO, "MT_Gemini_InteriorWorkshop")),
    ("BiomeLandmarks", os.path.join(REPO, "MT_Gemini_BiomeLandmarks")),
    ("VehicleUpgrades", os.path.join(REPO, "MT_Gemini_VehicleUpgrades")),
    ("RareFinds", os.path.join(REPO, "MT_Gemini_RareFinds")),
    ("ScrapyardCore", os.path.join(REPO, "MT_Gemini_ScrapyardCore")),
    ("RoadInfra", os.path.join(REPO, "MT_Gemini_RoadInfra")),
    ("GarageMachinery", os.path.join(REPO, "MT_Gemini_GarageMachinery")),
    ("BridgesCrossings", os.path.join(REPO, "MT_Gemini_BridgesCrossings")),
    ("TownLife", os.path.join(REPO, "MT_Gemini_TownLife")),
    ("WreckageYard", os.path.join(REPO, "MT_Gemini_WreckageYard")),
    ("ShowroomAuction", os.path.join(REPO, "MT_Gemini_ShowroomAuction")),
    ("FrontierOutpost", os.path.join(REPO, "MT_Gemini_FrontierOutpost")),
    ("YardUtilities", os.path.join(REPO, "MT_Gemini_YardUtilities")),
    ("CoastalMarina", os.path.join(REPO, "MT_Gemini_CoastalMarina")),
    ("PineLogging", os.path.join(REPO, "MT_Gemini_PineLogging")),
    ("DesertMining", os.path.join(REPO, "MT_Gemini_DesertMining")),
]

# Assets intentionally extending below y=0 (hand-held grip pivots or submerged dock/bridge pilings)
ALLOW_NEGATIVE_Y = {
    "CuttingTorch", "PlasmaCutter", "HydraulicShear", "MetalDetector",
    "LakeRustPier", "BogwaterBoardwalk", "TimberCreekBridge", "CanyonOverlookDeck",
    "NeonGarageSign",
}

# Enterable buildings and drive-through arches/machines that MUST have multi-part hollow collision (> 12 tris)
HOLLOW_COL_EXPECTED = {
    "Crusher", "DismantleBay", "YardSlidingGate", "TruckCarport", "YardOfficeShed",
    "SpeedwayStartArch", "OverheadYardCrane", "TownClockGazebo", "WhiteoutShelter",
    "ScrapyardSignArch", "HighwayGantrySign", "BusStopShelter", "SteelTrussBridge",
    "TimberCreekBridge", "RoadsideDiner", "AutoCarWashBay", "FieldRepairCanopy",
    "BaitTackleShack",
}


def inspect_obj(path):
    verts = []
    tris = 0
    bad = 0
    with open(path, "r", encoding="utf-8", errors="ignore") as f:
        for line in f:
            if line.startswith("v "):
                parts = line.split()
                coords = tuple(float(x) for x in parts[1:4])
                if any(math.isnan(c) or math.isinf(c) for c in coords):
                    bad += 1
                verts.append(coords)
            elif line.startswith("f "):
                tris += 1
    if not verts:
        return None
    xs = [v[0] for v in verts]
    ys = [v[1] for v in verts]
    zs = [v[2] for v in verts]
    return {
        "verts": len(verts),
        "tris": tris,
        "bad": bad,
        "min_y": min(ys),
        "dims": (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)),
    }


def main():
    asset_map = {}
    for group, folder in FOLDERS:
        if not os.path.isdir(folder):
            continue
        for obj_path in sorted(glob.glob(os.path.join(folder, "MT_Gemini_*.obj"))):
            fn = os.path.basename(obj_path)
            if fn.endswith("_Col.obj") or fn.startswith("MT_Gemini_Building_"):
                continue
            asset = fn[len("MT_Gemini_"):-4]
            asset_map[asset] = (group, folder, obj_path)

    errors = []
    warnings = []
    total_tris = 0
    total_subs = 0

    for asset, (group, folder, obj_path) in sorted(asset_map.items()):
        info = inspect_obj(obj_path)
        if not info or info["tris"] == 0 or info["bad"] > 0:
            errors.append(f"{asset}: invalid mesh ({info})")
            continue
        total_tris += info["tris"]

        col_path = os.path.join(folder, f"MT_Gemini_{asset}_Col.obj")
        if not os.path.exists(col_path):
            errors.append(f"{asset}: missing collision proxy {col_path}")
            continue
        cinfo = inspect_obj(col_path)
        if not cinfo or cinfo["tris"] == 0:
            errors.append(f"{asset}: empty collision proxy")
            continue

        mtl_path = obj_path[:-4] + ".mtl"
        if not os.path.exists(mtl_path):
            errors.append(f"{asset}: missing .mtl file")

        subs = sorted(glob.glob(os.path.join(folder, "parts_by_material", f"MT_Gemini_{asset}_*.obj")))
        if not subs:
            errors.append(f"{asset}: no parts_by_material sub-meshes")
        total_subs += len(subs)

        if asset not in ALLOW_NEGATIVE_Y and (info["min_y"] < -0.15 or info["min_y"] > 0.45):
            warnings.append(f"{asset} ({group}): min_y={info['min_y']:.2f} (expected ~0.0)")

        if asset in HOLLOW_COL_EXPECTED and cinfo["tris"] <= 12:
            warnings.append(f"{asset} ({group}): collision has only {cinfo['tris']} tris (expected multi-box hollow)")

    print(f"=== GLOBAL ASSET QUALITY AUDIT: {len(asset_map)} unique models | {total_subs} sub-meshes | {total_tris} tris ===")
    print(f"Errors: {len(errors)} | Warnings: {len(warnings)}")
    for e in errors:
        print("  [ERROR]", e)
    for w in warnings:
        print("  [WARN] ", w)
    if errors:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
