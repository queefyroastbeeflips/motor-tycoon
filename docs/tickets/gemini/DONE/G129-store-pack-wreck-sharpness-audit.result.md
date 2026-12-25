# G129 — Store Pack, Wreck & Sharpness Audit

## Summary
Audited `tools/art/make_store_pack.py`, `docs/OWNER_TODO.md`, and all 8 generated PNGs under `assets/store/` (`icon_512.png`, `banner_1920x1080.png`, `frame_1_haul.png` .. `frame_6_recovery_fleet.png`). Note that `tools/art/render_store_screenshots.py` does not exist in this repository (`tools/art/make_store_pack.py` and `tools/art/render_previews.py` handle store pack generation and 3D preview renders).

## Checks Run
- `python -m py_compile "C:\Users\Parker\Documents\MotorTycoon\tools\art\make_store_pack.py"` -> exited 0.
- `python "C:\Users\Parker\Documents\MotorTycoon\tools\art\make_store_pack.py"` -> exited 0; regenerated all 8 PNGs in `assets/store/`.
- Pillow verification of all 8 regenerated PNGs (`Image.open(...).size`, `.mode`, `os.path.getsize`):
  - `icon_512.png`: `512x512`, `RGB`, `202475` bytes
  - `banner_1920x1080.png`: `1920x1080`, `RGB`, `1080967` bytes
  - `frame_1_haul.png`: `1920x1080`, `RGB`, `884632` bytes
  - `frame_2_wrecks.png`: `1920x1080`, `RGB`, `774569` bytes
  - `frame_3_yard.png`: `1920x1080`, `RGB`, `906923` bytes
  - `frame_4_upgrades.png`: `1920x1080`, `RGB`, `1062643` bytes
  - `frame_5_rare_finds.png`: `1920x1080`, `RGB`, `1108601` bytes
  - `frame_6_recovery_fleet.png`: `1920x1080`, `RGB`, `1261012` bytes
- Visual inspection via `read_file` (high resolution) on `icon_512.png`, `banner_1920x1080.png`, and `frame_1_haul.png` .. `frame_6_recovery_fleet.png` (and re-inspection after final edit on `frame_1_haul.png`).

## Audit Findings & Fixes Applied
1. **Anti-aliasing on rounded borders, masks, pills, progress bars & `icon_512.png` badge:**
   - Previously, `draw_rounded_box`, `draw_pill`, `draw_progress_bar`, `paste_framed_photo`, `paste_studio_card`, and `build_icon_512` drew `rounded_rectangle` and `ellipse` strokes/masks at 1x resolution, leaving minor stair-stepping on curves (most visible on `icon_512.png`'s rounded frame and bottom-right circular bolt badge).
   - Added 4x supersampled anti-aliasing helpers (`aa_rounded_mask`, `aa_rounded_rectangle`, `aa_ellipse`) in `tools/art/make_store_pack.py` and applied them across card frames, corner masks, pills, header badges, progress bars, and `icon_512.png`.
2. **Upscale sharpness on `frame_1_haul.png` hero card (`HeavyWrecker.png`):**
   - Audited source-to-target scale ratios across all embedded photos and icons:
     - All 14 `paste_icon` usages are downscaled (`0.10x`–`0.44x`).
     - Most photos are downscaled (`0.41x`–`0.79x`) or mildly scaled (`1.04x`–`1.11x`).
     - `frame_1_haul.png`'s top-left hero card places `assets/previews/HeavyWrecker.png` (`800x500`) into `1144x540` (`1.43x` horizontal scale). Added `ImageFilter.UnsharpMask(radius=1.0, percent=75, threshold=3)` in `cover_crop` when `scale > 1.2` so `HeavyWrecker.png` renders crisply without edge seams or haloing.
3. **Season 1 & damaged wreck content audit:**
   - Season 1 vehicles & props are cleanly showcased with zero text overlap: `HeavyWrecker`, `RollbackWrecker`, `RecoveryBuggy`, `DumpTruck`, and `DuneBuggy` in `banner_1920x1080.png`, `frame_1_haul.png`, and `frame_6_recovery_fleet.png`; `Prop_CrewShed` and `Prop_HydraulicShear` in `frame_3_yard.png` (`SEASON 1` studio cards with dedicated dark-slate caption footers).
   - `frame_2_wrecks.png` showcases 3 damaged wreck hulls (`docs/CONTENT/art/wrecks_sheet.png` cropped `(0.01, 0.10, 0.83, 0.95)` at `0.79x` downscale, clean margins, no cropping) alongside `work_UtilityTrailer.png` and 8 extracted part/scrap tiles. Note: the 27 G120 `Wreck_*D1/D2/D3.png` studio renders (`800x500`) exist in `assets/previews/` and were visually spot-checked (`Wreck_Muscle`, `Wreck_MuscleD1..D3`, `Wreck_PickupD1..D3`, `Wreck_CoupeD3`); no blurry upscales or text overlaps exist in `frame_2_wrecks.png`.
4. **Script docstring & `docs/OWNER_TODO.md` accuracy:**
   - Fixed `tools/art/make_store_pack.py` module docstring (`Outputs 8 PNGs` instead of `7 PNGs`, adding `frame_6_recovery_fleet.png`).
   - Verified `docs/OWNER_TODO.md` Section B.2 accurately lists all 8 `assets/store/*.png` filenames, dimensions (`512x512` / `1920x1080`), and gallery slot assignments (no edit required to `docs/OWNER_TODO.md`).

## Exact Files Touched
- `tools/art/make_store_pack.py`
- `assets/store/icon_512.png`
- `assets/store/banner_1920x1080.png`
- `assets/store/frame_1_haul.png`
- `assets/store/frame_2_wrecks.png`
- `assets/store/frame_3_yard.png`
- `assets/store/frame_4_upgrades.png`
- `assets/store/frame_5_rare_finds.png`
- `assets/store/frame_6_recovery_fleet.png`
- `docs/tickets/gemini/DONE/G129-store-pack-wreck-sharpness-audit.result.md`
