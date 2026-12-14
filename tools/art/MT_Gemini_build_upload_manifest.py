#!/usr/bin/env python3
"""Generates MT_Gemini_UploadManifest.csv listing every Roblox mesh (.obj) and UI icon (.png) for bulk upload."""

import csv
import glob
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
            col_path = os.path.join(folder, f"MT_Gemini_{asset}_Col.obj")
            if not os.path.exists(col_path):
                continue
            subs = sorted(glob.glob(os.path.join(folder, "parts_by_material", f"MT_Gemini_{asset}_*.obj")))
            asset_map[asset] = (group, col_path, subs)

    rows = []
    for asset, (group, col_path, subs) in sorted(asset_map.items()):
        rows.append([
            "MeshCollision",
            group,
            asset,
            "Collision",
            os.path.relpath(col_path, REPO),
            f"MasterCatalog.ASSETS.{asset}.col.id",
            "",
        ])
        for sp in subs:
            part = os.path.basename(sp)[len(f"MT_Gemini_{asset}_"):-4]
            rows.append([
                "MeshPart",
                group,
                asset,
                part,
                os.path.relpath(sp, REPO),
                f"MasterCatalog.ASSETS.{asset}.parts.{part}.id",
                "",
            ])

    icon_dir = os.path.join(REPO, "MT_Gemini_UI_Icons")
    for png in sorted(glob.glob(os.path.join(icon_dir, "Icon_*.png"))):
        key = os.path.basename(png)[len("Icon_"):-4]
        rows.append([
            "UiIcon",
            "UI_Icons",
            key,
            "Icon",
            os.path.relpath(png, REPO),
            f"UiTheme.ICONS.{key}",
            "",
        ])

    out_csv = os.path.join(REPO, "MT_Gemini_UploadManifest.csv")
    with open(out_csv, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["Kind", "Category", "AssetName", "SubPart", "RelativePath", "LuauTarget", "RobloxAssetId"])
        w.writerows(rows)

    print(f"UPLOAD MANIFEST READY: {len(rows)} total upload items ({len(asset_map)} 3D models + UI icons) -> {out_csv}")


if __name__ == "__main__":
    main()
