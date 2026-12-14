#!/usr/bin/env python3
"""Resumable Roblox Open Cloud Assets API bulk uploader for Motor Tycoon.

Reads ROBLOX_API_KEY and ROBLOX_USER_ID from environment variables (never stored in the repo),
uploads every unfilled item in a manifest CSV (.png -> Decal, .glb/.fbx -> Model), writes each
returned rbxassetid:// back to the CSV immediately, and automatically runs
MT_Gemini_apply_uploaded_ids.py when done.

Setup (run once in PowerShell on DayzServerCloset):
  setx ROBLOX_API_KEY "<your_scoped_open_cloud_key>"
  setx ROBLOX_USER_ID "<your_numeric_roblox_user_id>"

Usage:
  python tools/art/MT_Gemini_open_cloud_upload.py --dry-run
  python tools/art/MT_Gemini_open_cloud_upload.py --manifest MT_Gemini_UploadManifest_LaunchPriority.csv
  python tools/art/MT_Gemini_open_cloud_upload.py --manifest MT_Gemini_UploadManifest_LaunchPriority.csv --limit 25
"""

import argparse
import csv
import json
import os
import subprocess
import sys
import time

REPO = r"C:\Users\Parker\motor-tycoon"
DEFAULT_MANIFEST = os.path.join(REPO, "MT_Gemini_UploadManifest_LaunchPriority.csv")


def upload_one(api_key: str, user_id: str, file_path: str, display_name: str, asset_type: str) -> str:
    req = json.dumps({
        "assetType": asset_type,
        "displayName": display_name[:50],
        "description": "Motor Tycoon original asset",
        "creationContext": {"creator": {"userId": str(user_id)}},
    })
    res = subprocess.run(
        [
            "curl.exe", "-sS", "-X", "POST",
            "https://apis.roblox.com/assets/v1/assets",
            "-H", f"x-api-key: {api_key}",
            "-F", f"request={req}",
            "-F", f"fileContent=@{file_path}",
        ],
        capture_output=True,
        text=True,
        check=False,
    )
    if res.returncode != 0:
        raise RuntimeError(f"curl failed: {res.stderr.strip()}")
    data = json.loads(res.stdout)
    op_path = data.get("path")
    if not op_path:
        raise RuntimeError(f"Open Cloud rejected upload: {res.stdout.strip()}")

    for _ in range(30):
        time.sleep(2.5)
        poll = subprocess.run(
            [
                "curl.exe", "-sS",
                f"https://apis.roblox.com/assets/v1/{op_path}",
                "-H", f"x-api-key: {api_key}",
            ],
            capture_output=True,
            text=True,
            check=False,
        )
        pdata = json.loads(poll.stdout)
        if pdata.get("done"):
            if "error" in pdata:
                raise RuntimeError(f"Processing error: {pdata['error']}")
            aid = (pdata.get("response") or {}).get("assetId")
            if not aid:
                raise RuntimeError(f"No assetId in response: {poll.stdout.strip()}")
            return f"rbxassetid://{aid}"
    raise TimeoutError(f"Timed out waiting for {op_path}")


def save_csv(path: str, fieldnames: list[str], rows: list[dict[str, str]]):
    with open(path, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fieldnames)
        w.writeheader()
        w.writerows(rows)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", default=DEFAULT_MANIFEST)
    ap.add_argument("--limit", type=int, default=0, help="Max items to upload this run (0 = all)")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    manifest_path = args.manifest if os.path.isabs(args.manifest) else os.path.join(REPO, args.manifest)
    if not os.path.exists(manifest_path):
        raise SystemExit(f"Manifest not found: {manifest_path}")

    with open(manifest_path, "r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        fieldnames = list(reader.fieldnames or [])
        rows = list(reader)

    pending = []
    for idx, row in enumerate(rows):
        if (row.get("RobloxAssetId") or "").strip():
            continue
        rel = (row.get("OpenCloudPath") or row.get("RelativePath") or "").strip()
        abs_path = os.path.join(REPO, rel)
        ext = os.path.splitext(abs_path)[1].lower()
        if ext not in (".png", ".jpg", ".jpeg", ".glb", ".gltf", ".fbx"):
            continue
        if not os.path.exists(abs_path):
            continue
        asset_type = "Decal" if ext in (".png", ".jpg", ".jpeg") else "Model"
        pending.append((idx, row, abs_path, asset_type))

    print(f"Manifest: {os.path.basename(manifest_path)} | Total rows: {len(rows)} | Ready for Open Cloud upload: {len(pending)}")
    if args.dry_run:
        for _, row, abs_path, atype in pending[:10]:
            print(f"  [DRY-RUN] {atype:5s} | {row['AssetName']}_{row['SubPart']} <- {os.path.relpath(abs_path, REPO)}")
        if len(pending) > 10:
            print(f"  ... and {len(pending) - 10} more.")
        return

    api_key = os.environ.get("ROBLOX_API_KEY", "").strip()
    user_id = os.environ.get("ROBLOX_USER_ID", "").strip()
    if not api_key or not user_id:
        raise SystemExit("Missing ROBLOX_API_KEY or ROBLOX_USER_ID environment variables. Set them via setx and open a new terminal.")

    uploaded = 0
    for idx, row, abs_path, atype in pending:
        if args.limit and uploaded >= args.limit:
            break
        name = f"MT_{row['AssetName']}" if row["SubPart"] in ("Icon", "Collision") else f"MT_{row['AssetName']}_{row['SubPart']}"
        print(f"[{uploaded + 1}/{args.limit or len(pending)}] Uploading {atype}: {name} ...")
        try:
            rid = upload_one(api_key, user_id, abs_path, name, atype)
            rows[idx]["RobloxAssetId"] = rid
            save_csv(manifest_path, fieldnames, rows)
            uploaded += 1
            print(f"  -> {rid}")
        except Exception as exc:
            print(f"  [ERROR] {name}: {exc}", file=sys.stderr)

    print(f"Finished Open Cloud batch: {uploaded} uploaded.")
    if uploaded > 0:
        # Mirror newly uploaded IDs into master manifest if running on priority manifest, then inject
        subprocess.run([sys.executable, os.path.join(REPO, "tools", "art", "MT_Gemini_apply_uploaded_ids.py"), "--manifest", manifest_path], check=False)


if __name__ == "__main__":
    main()
