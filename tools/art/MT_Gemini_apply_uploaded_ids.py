#!/usr/bin/env python3
"""Reads filled-in RobloxAssetId values from MT_Gemini_UploadManifest.csv and injects them
into MT_Gemini_MasterCatalog.luau and src/client/UiTheme.luau automatically.

Usage:
  1. Fill in the `RobloxAssetId` column in MT_Gemini_UploadManifest.csv (accepts `123456` or `rbxassetid://123456`).
  2. Run: python tools/art/MT_Gemini_apply_uploaded_ids.py
  3. Rebuilds motor-tycoon.rbxl cleanly if rojo is available.
"""

import argparse
import csv
import os
import re
import subprocess

REPO = r"C:\Users\Parker\motor-tycoon"
DEFAULT_MANIFEST = os.path.join(REPO, "MT_Gemini_UploadManifest.csv")
CATALOG = os.path.join(REPO, "MT_Gemini_MasterCatalog.luau")
UITHEME = os.path.join(REPO, "src", "client", "UiTheme.luau")


def normalize_id(raw: str) -> str:
    s = raw.strip()
    if not s:
        return ""
    if s.startswith("rbxassetid://"):
        return s
    digits = re.sub(r"\D+", "", s)
    return f"rbxassetid://{digits}" if digits else ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", default=DEFAULT_MANIFEST)
    args = ap.parse_args()
    manifest_path = args.manifest if os.path.isabs(args.manifest) else os.path.join(REPO, args.manifest)
    if not os.path.exists(manifest_path):
        raise SystemExit(f"Manifest not found: {manifest_path}")

    mesh_ids = {}  # (asset, part_or_col) -> rbxassetid://...
    icon_ids = {}  # icon_key -> rbxassetid://...

    with open(manifest_path, "r", encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            rid = normalize_id(row.get("RobloxAssetId", ""))
            if not rid:
                continue
            kind = row["Kind"]
            if kind == "UiIcon":
                icon_ids[row["AssetName"]] = rid
            elif kind == "MeshCollision":
                mesh_ids[(row["AssetName"], "__COL__")] = rid
            elif kind == "MeshPart":
                mesh_ids[(row["AssetName"], row["SubPart"])] = rid

    # 1. Inject into UiTheme.luau
    icons_updated = 0
    if icon_ids and os.path.exists(UITHEME):
        with open(UITHEME, "r", encoding="utf-8") as f:
            text = f.read()
        for key, rid in icon_ids.items():
            new_text, n = re.subn(
                rf'(\b{re.escape(key)}\s*=\s*)"[^"]*"',
                rf'\1"{rid}"',
                text,
                count=1,
            )
            if n:
                text = new_text
                icons_updated += 1
        with open(UITHEME, "w", encoding="utf-8") as f:
            f.write(text)

    # 2. Inject into MT_Gemini_MasterCatalog.luau
    meshes_updated = 0
    if mesh_ids and os.path.exists(CATALOG):
        with open(CATALOG, "r", encoding="utf-8") as f:
            lines = f.readlines()
        cur_asset = None
        out_lines = []
        for line in lines:
            m_asset = re.match(r"^\t([A-Za-z0-9_]+)\s*=\s*\{\s*$", line)
            if m_asset:
                cur_asset = m_asset.group(1)
            elif cur_asset:
                if line.lstrip().startswith("col = {") and (cur_asset, "__COL__") in mesh_ids:
                    rid = mesh_ids[(cur_asset, "__COL__")]
                    line, n = re.subn(r'id = "[^"]*"', f'id = "{rid}"', line, count=1)
                    meshes_updated += n
                else:
                    m_part = re.match(r"^\t\t\t([A-Za-z0-9_]+)\s*=\s*\{", line)
                    if m_part and (cur_asset, m_part.group(1)) in mesh_ids:
                        rid = mesh_ids[(cur_asset, m_part.group(1))]
                        line, n = re.subn(r'id = "[^"]*"', f'id = "{rid}"', line, count=1)
                        meshes_updated += n
            out_lines.append(line)
        with open(CATALOG, "w", encoding="utf-8") as f:
            f.writelines(out_lines)

    print(f"INJECT COMPLETE: {meshes_updated} mesh IDs -> MT_Gemini_MasterCatalog.luau | {icons_updated} icon IDs -> src/client/UiTheme.luau")
    if meshes_updated or icons_updated:
        rojo = os.path.expanduser(r"~\.rokit\bin\rojo.exe")
        if os.path.exists(rojo):
            subprocess.run([rojo, "build", "default.project.json", "-o", "motor-tycoon.rbxl"], cwd=REPO, check=False)


if __name__ == "__main__":
    main()
