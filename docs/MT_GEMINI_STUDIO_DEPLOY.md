# Motor Tycoon — Studio Asset Deployment & Release Verification Guide

This guide covers taking the verified `codex/release-polish` build (**171 models · 1,070 material sub-meshes · 76 UI icons**) from Rojo into Roblox Studio and through the private TEST place release gates.

---

## 1. Local Pre-Flight Checks (Already Passing)
Run from `C:\Users\Parker\motor-tycoon`:
```powershell
& "C:\Users\Parker\.rokit\bin\selene.exe" src/
powershell -ExecutionPolicy Bypass -File tools/audit_remotes.ps1
python tools/art/MT_Gemini_audit_all_assets.py
& "C:\Users\Parker\.rokit\bin\rojo.exe" build default.project.json -o motor-tycoon.rbxl
```

---

## 2. Bulk-Uploading 3D Assets & UI Icons into Roblox Studio

### Option A — Automated Hands-Free Upload (Roblox Open Cloud API Key, Recommended)
1. On **Creator Dashboard → Credentials → API Keys**, create a scoped Open Cloud API key with **Assets API (`assets:write`, `assets:read`)** only.
2. On `DayzServerCloset`, set your key and numeric Roblox User ID once in PowerShell (never paste into chat or commit to Git):
   ```powershell
   setx ROBLOX_API_KEY "YOUR_KEY_HERE"
   setx ROBLOX_USER_ID "YOUR_NUMERIC_USER_ID"
   ```
3. Run the resumable uploader on the **Day-1 Launch Priority Pack** (Westfield Trader Row + Fuel Station, 6 Core Tools, 6 Yard Machines, 6 Salvage Parts, and all UI Icons):
   ```powershell
   python tools/art/MT_Gemini_open_cloud_upload.py --dry-run
   python tools/art/MT_Gemini_open_cloud_upload.py --manifest MT_Gemini_UploadManifest_LaunchPriority.csv
   ```
   Every returned `rbxassetid://` is saved to the CSV immediately and auto-injected into `MT_Gemini_MasterCatalog.luau` + `src/client/UiTheme.luau`, then `motor-tycoon.rbxl` is rebuilt automatically.

### Option B — Manual Studio Asset Manager (No API Key)
1. Open `motor-tycoon.rbxl` (or sync via `rojo serve`) in **Roblox Studio**.
2. Open **Asset Manager → Bulk Import** and upload the `.obj` files and `MT_Gemini_UI_Icons\Icon_*.png` icons listed in `MT_Gemini_UploadManifest_LaunchPriority.csv` (or the full 1,317-item `MT_Gemini_UploadManifest.csv`).
3. Paste the uploaded Roblox asset IDs into the `RobloxAssetId` column and run:
   ```powershell
   python tools/art/MT_Gemini_apply_uploaded_ids.py --manifest MT_Gemini_UploadManifest_LaunchPriority.csv
   ```

---

## 3. One-Click Studio Assembly & World Building Swap
1. Place `MT_Gemini_MasterCatalog.luau` as a `ModuleScript` in `ReplicatedStorage` (or `ServerStorage`).
2. Run `MT_Gemini_MasterStudioImport.luau` in Studio's **Command Bar** to assemble all models into `ServerStorage.MT_Gemini_Assets` with exact bounding boxes, collision proxies, `LOOK` materials, and tool grip attachments.
3. Run `MT_Gemini_WorldSwapper.luau` in Studio's **Command Bar** to swap the **21 gray-box buildings & landmarks** (Westfield Trader Row + Fuel Station, Ironworks District, Pine Ridge Sawmill/Garages/Lookout, Lake Rust Shack, Diner, Car Wash, Speedway Arch, Town Square Gazebo, and Rusty Mile Bridge) while preserving every `Sign*`, `Hub*`, `Prompt*`, `Spawn*`, `MerchantSpot*`, and `LockedGate*` gameplay anchor.

---

## 4. Release Gate Execution Order (`docs/READY_TO_RELEASE.md`)
1. **Gate 1 (Saves & Persistence — Private TEST Place):** Publish to the private `Motor Tycoon TEST` experience (verify Audience = Private and Studio API Services = ON). Run QA 32–38 (wallet, vehicles, cargo, fast rejoin inside 10s, server shutdown).
2. **Gate 2 (First 10 Minutes):** Run a fresh profile (`game.ServerStorage:SetAttribute("FreshProfile", true)`) to confirm first sale < 2–3 min, first purchase < 8 min, and clear guide markers.
3. **Gate 3 (Phone & Controller):** Verify 44px touch targets, `DecorUi`, `MapScreen`, `Shop`, `Stats`, and `WinchUi` on phone emulator and gamepad focus navigation (QA 51–54).
4. **Gate 4 (2-Player & Exploit Safety):** Two-player yard isolation, tow refusal, convoy shares, and 30-min `DevLedger` pace check (QA 42–50, 101).
5. **Gate 5 (Owner Admin):** Maturity & Compliance questionnaire, upload `docs/LAUNCH_KIT/art/icon_512_3d.png` + thumbnails, and paste copy from `docs/LAUNCH_KIT/STORE_PAGE.md`.
