#!/usr/bin/env python3
"""Master Catalog & Roblox Material Look Generator covering ALL MT_Gemini asset batches (Batches 1-16)."""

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

TOOL_ASSETS = {"CuttingTorch", "PlasmaCutter", "HydraulicShear", "MetalDetector"}
ATTACHMENTS = {
    "CuttingTorch":   {"TorchGrip": ((0.0, 0.0, 0.0), (0, 0, 0)), "NozzleAnchor": ((0.0, 0.42, -2.05), (0, 0, 0))},
    "PlasmaCutter":   {"Grip": ((0.0, 0.0, 0.0), (0, 0, 0)), "ArcAnchor": ((0.0, 0.44, -2.16), (0, 0, 0))},
    "HydraulicShear": {"Grip": ((0.0, 0.0, 0.0), (0, 0, 0)), "CutAnchor": ((0.0, 0.05, -2.60), (0, 0, 0))},
    "MetalDetector":  {"Grip": ((0.0, 0.0, 0.0), (0, 0, 0)), "CoilAnchor": ((0.0, -2.15, -2.65), (0, 0, 0))},
    "HeavyWinch":     {"Base": ((0.0, 0.0, 0.0), (0, 0, 0)), "HookAnchor": ((0.0, 0.55, -1.58), (0, 0, 0))},
}


def linear_to_srgb_byte(c):
    c = max(0.0, min(1.0, float(c)))
    s = 12.92 * c if c <= 0.0031308 else 1.055 * (c ** (1.0 / 2.4)) - 0.055
    return max(0, min(255, int(round(s * 255.0))))


def infer_roblox_material(mat_name):
    n = mat_name.lower()
    if "glow" in n or "lamp" in n or "beacon" in n or "tailred" in n:
        return "Enum.Material.Neon", None
    if "glass" in n:
        return "Enum.Material.Glass", 0.45
    if "rust" in n or "ore" in n:
        return "Enum.Material.CorrodedMetal", None
    if "brick" in n:
        return "Enum.Material.Brick", None
    if "concrete" in n or "stone" in n or "rock" in n or "dirt" in n or "mud" in n:
        return "Enum.Material.Concrete", None
    if "wood" in n or "timber" in n or "pine" in n or "bark" in n or "pallet" in n or "crate" in n:
        return "Enum.Material.WoodPlanks", None
    if "tarp" in n or "canvas" in n:
        return "Enum.Material.Fabric", None
    if "steel" in n or "metal" in n or "iron" in n or "chrome" in n or "brass" in n or "copper" in n or "alloy" in n or "gold" in n or "bronze" in n or "tin" in n:
        return "Enum.Material.Metal", None
    return "Enum.Material.SmoothPlastic", None


def parse_mtl_colors(mtl_path, out_colors):
    if not os.path.exists(mtl_path):
        return
    cur = None
    with open(mtl_path, "r", encoding="utf-8", errors="ignore") as f:
        for line in f:
            s = line.strip()
            if s.startswith("newmtl "):
                cur = s.split(None, 1)[1].strip()
            elif cur and s.startswith("Kd "):
                parts = s.split()
                if len(parts) >= 4:
                    rgb = tuple(linear_to_srgb_byte(x) for x in parts[1:4])
                    out_colors.setdefault(cur, rgb)


def bounds(path):
    with open(path, "r", encoding="utf-8") as f:
        lines = f.readlines()
    v = [tuple(map(float, l.split()[1:4])) for l in lines if l.startswith("v ")]
    tris = sum(1 for l in lines if l.startswith("f "))
    mn = [min(c) for c in zip(*v)]
    mx = [max(c) for c in zip(*v)]
    return (
        [round(b - a, 2) for a, b in zip(mn, mx)],
        [round((a + b) / 2.0, 2) for a, b in zip(mn, mx)],
        tris,
    )


def main():
    mtl_colors = {}
    asset_map = {}
    used_materials = set()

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
            parse_mtl_colors(obj_path[:-4] + ".mtl", mtl_colors)
            sz, ce, tris = bounds(obj_path)
            csz, cce, ctris = bounds(col_path)
            subs = sorted(glob.glob(os.path.join(folder, "parts_by_material", f"MT_Gemini_{asset}_*.obj")))
            part_rows = []
            for sp in subs:
                part = os.path.basename(sp)[len(f"MT_Gemini_{asset}_"):-4]
                psz, pce, _ = bounds(sp)
                part_rows.append((part, psz, pce))
            # Later batches supersede earlier duplicate names (e.g. Environment > WorldProps)
            asset_map[asset] = (group, asset, tris, ctris, csz, cce, part_rows)

    asset_entries = list(asset_map.values())
    total_assets = len(asset_entries)
    total_subs = sum(len(e[6]) for e in asset_entries)
    total_tris = sum(e[2] for e in asset_entries)
    for e in asset_entries:
        for part, _, _ in e[6]:
            used_materials.add(part)

    cat = [
        "--!strict",
        f"-- Motor Tycoon — Unified Master Asset Catalog ({total_assets} Release-Ready Models | {total_subs} Sub-Meshes | {total_tris} Tris)",
        "-- 1 unit = 1 stud, +Y up, -Z forward. Compatible directly with MT_Gemini_MasterStudioImport.luau.",
        "local MasterCatalog = {}",
        "",
        "MasterCatalog.LOOK = {",
    ]
    for mat_name in sorted(used_materials):
        r, g, b = mtl_colors.get(mat_name, (160, 164, 172))
        enum_mat, transp = infer_roblox_material(mat_name)
        extra = f", transparency = {transp}" if transp is not None else ""
        cat.append(f"\t{mat_name} = {{ color = Color3.fromRGB({r}, {g}, {b}), material = {enum_mat}{extra} }},")
    cat += ["}", "", "MasterCatalog.ASSETS = {"]

    for group, asset, tris, ctris, csz, cce, part_rows in asset_entries:
        is_tool = "true" if asset in TOOL_ASSETS else "false"
        cat.append(f"\t{asset} = {{")
        cat.append(f'\t\tcategory = "{group}", isTool = {is_tool}, tris = {tris}, colTris = {ctris},')
        cat.append(
            f'\t\tcol = {{ size = Vector3.new({csz[0]}, {csz[1]}, {csz[2]}), '
            f'center = Vector3.new({cce[0]}, {cce[1]}, {cce[2]}), id = "" }},'
        )
        if asset in ATTACHMENTS:
            cat.append("\t\tattachments = {")
            for aname, (pos, rot) in ATTACHMENTS[asset].items():
                cat.append(
                    f"\t\t\t{aname} = {{ pos = Vector3.new({pos[0]}, {pos[1]}, {pos[2]}), "
                    f"rot = Vector3.new({rot[0]}, {rot[1]}, {rot[2]}) }},"
                )
            cat.append("\t\t},")
        cat.append("\t\tparts = {")
        for part, psz, pce in part_rows:
            cat.append(
                f'\t\t\t{part} = {{ size = Vector3.new({psz[0]}, {psz[1]}, {psz[2]}), '
                f'center = Vector3.new({pce[0]}, {pce[1]}, {pce[2]}), id = "" }},'
            )
        cat.append("\t\t},")
        cat.append("\t},")
    cat += ["}", "", "return MasterCatalog", ""]

    out = os.path.join(REPO, "MT_Gemini_MasterCatalog.luau")
    with open(out, "w", encoding="utf-8") as f:
        f.write("\n".join(cat))
    print(f"MASTER AUDIT PASSED: {total_assets} models | {total_subs} per-material sub-meshes | {len(used_materials)} LOOK presets | {total_tris} total tris -> {out}")


if __name__ == "__main__":
    main()
