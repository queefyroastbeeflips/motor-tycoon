# Who owns what (set by Parker, 2026-12-14)

Gemini is working on the 3D models and the UI. Claude (planner and build) stays out of those two areas so nothing overlaps. If this table is wrong, Parker changes it here and it wins.

| Area | Owner | Files and folders |
|---|---|---|
| 3D models: cars, buildings, props, parts, icons, textures, Blender scripts, mesh docs | Gemini (with Parker's Meshy, Tripo and Dreamina work) | tools/art/, assets/meshes/, assets/ui/icons/, assets/ui/, docs/CONTENT/art/, docs/CONTENT/CAR_MESHES.md, MESH_MANIFEST.md, ICONS_MESHY.md, docs/MESHY_BRIEF.md |
| UI: screens, HUD, menus, shop and crate screens, layout, UI art and docs | Gemini | src/client/ UI files, docs/UI_OVERHAUL.md |
| Game logic, server services, config numbers, economy and balance, saves, tests, CI | Claude | src/server/, src/shared/ (except the model-ID table below), tests/, tools/ (except tools/art/), docs/DESIGN/, GAME_BIBLE.md, QA_CHECKLIST.md |
| Studio runs (import, playtests, QA) | Whoever holds docs/STUDIO_LOCK.md | one shared window, see the lock file |
| Publishing, spending, thumbnails, Roblox uploads | Parker only | never any AI |

## The only shared handoffs
- `src/shared/Config/CarMeshes.luau` (the mesh ID table): Gemini fills in IDs after Parker imports models; Claude does not edit the IDs. Claude owns the seat and layout code that reads it.
- Config that the UI shows (prices, rarities, odds): Claude owns the numbers, Gemini only reads them. To change a number, ask in the request list below.

## Rules so nothing overlaps
1. One owner per file. Never edit a file in the other area, even for a small fix.
2. Need something from the other side? Add one line to the request list below instead of editing. The other AI reads it at the start of its run.
3. Claude does no more model, mesh, icon or UI work. Existing models and UI stay as they are until Gemini changes them.
4. Pull before every push (`git pull --rebase origin main`) and commit only your own files.
5. Never publish, never spend, never touch credentials.

## Request list (add a line, date, from, to, what)
- (empty)
