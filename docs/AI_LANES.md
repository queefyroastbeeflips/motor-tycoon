# Who owns what (set by Parker, 2026-12-14)

Gemini is working on the 3D models and the UI. Claude (planner and build) stays out of those two areas so nothing overlaps. If this table is wrong, Parker changes it here and it wins.

| Area | Owner | Files and folders |
|---|---|---|
| 3D models: cars, buildings, props, parts, icons, textures, Blender scripts, mesh docs | Gemini (with Parker's Meshy, Tripo and Dreamina work) | tools/art/, assets/meshes/, assets/ui/icons/, assets/ui/, docs/CONTENT/art/, docs/CONTENT/CAR_MESHES.md, MESH_MANIFEST.md, ICONS_MESHY.md, docs/MESHY_BRIEF.md |
| UI: screens, HUD, menus, shop and crate screens, layout, UI art and docs | Gemini | src/client/ UI files, docs/UI_OVERHAUL.md |
| Game code: server services, client logic that is not UI, config in src/shared, tests, CI fixes, Rojo, StyLua | Codex (ChatGPT), main development | src/server/, src/shared/ (except the model-ID table below), tests/, tools/ except tools/art/ and tools/balance_sim.py |
| Design and planning: specs for each update, game design docs, economy and balance numbers, balance simulations, content text (story, hints, rumors, loading tips, codex lines, patch notes, store page text), QA checklists and test plans, code review reports, docs upkeep | Claude (planner) | docs/ (all except the model and UI docs), docs/CONTENT/*.md text files, tools/balance_sim.py |
| Studio runs (import, playtests, QA) | Whoever holds docs/STUDIO_LOCK.md | one shared window, see the lock file |
| Publishing, spending, thumbnails, Roblox uploads | Parker only | never any AI |

## The only shared handoffs
- `src/shared/Config/CarMeshes.luau` (the mesh ID table): Gemini fills in IDs after Parker imports models; Codex does not edit the IDs. Codex owns the seat and layout code that reads the table.
- Numbers (prices, rarities, odds, timers): Claude decides them in the design docs; Codex copies them into src/shared/Config; Gemini's UI only reads them. To change a number, ask in the request list below.

## Rules so nothing overlaps
1. One owner per file. Never edit a file in the other area, even for a small fix.
2. Need something from the other side? Add one line to the request list below instead of editing. The other AI reads it at the start of its run.
3. Claude does no model, mesh, icon, UI or game code work. Claude writes specs and numbers; Codex turns them into code. Existing models and UI stay as they are until Gemini changes them.
3b. Claude may READ any file and write review notes to docs/REVIEWS.md (bugs, risks, missing tests). It never fixes code in Codex's files; it adds a line to the request list.
3c. Codex reads the spec in docs/ before building a feature, builds exactly that, and adds a one-line entry to docs/HANDOFF.md when done. If a spec is unclear, Codex asks in the request list instead of guessing at numbers.
4. Pull before every push (`git pull --rebase origin main`) and commit only your own files.
5. Never publish, never spend, never touch credentials.

## Request list (add a line, date, from, to, what)
- (empty)
