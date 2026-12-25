# Studio QA Report 2026-12-25T18:40Z

**Run base:** G179 (`7cae8c49`) → **HEAD:** G175 (`2fcf8033`)  
**New commit since last report:** 1 (G175 only)  
**Studio:** place `104536036654705` / universe `10780541589` (public)  
**Rojo:** PID 16416 running, Edit mode synced to HEAD  

---

## Commits audited (G175 only)

| Commit | SHA | Files | Summary |
|--------|-----|-------|---------|
| G175 | `2fcf8033` | `src/client/SkinSwatches.luau`, `tests/test_skin_swatches.luau` | fix: Pillow deprecation, decal straight-alpha AA, SkinSwatches colorblind sync |

No map geometry, server, shared, or remote contract files touched.

---

## Offline checks (HEAD `2fcf8033`)

| Check | Result |
|-------|--------|
| CI main @ `2fcf8033` | ✅ success |
| `python tools/run_tests.py --require-types` (compile 382, types 0 new) | ✅ all PASS except known G176 stub |
| `test_skin_swatches.luau` | ✅ PASS |
| StyLua `--check src tests` | ✅ 0 errors |
| Selene src | ✅ 0 errors, 0 warnings, 0 parse errors |
| `test_ui_contracts.luau` G176 FxPlayer/MoneyPopGui stub | ⚠️ FAIL (pre-existing, unstaged; not from G175) |

---

## Studio verification (Edit mode, place `104536036654705`)

| Check | Result |
|-------|--------|
| SkinSwatches present in `StarterPlayerScripts.Client` | ✅ ModuleScript, 522 lines |
| SkinSwatches source matches HEAD `2fcf8033` (521 src lines + trailing newline = 522 in Studio) | ✅ |
| RARITY_RGB table present (0–6 tiers) | ✅ |
| COLORBLIND_RARITY_RGB table present (0–6 tiers, teal/cerulean/vermilion) | ✅ |
| Client descendants count | ✅ 95 (consistent with prior run) |
| MapAudit (572/572, 25364 parts) | ✅ UNCHANGED — G175 touched no map geometry; count from G179 carries |
| DevQA BindableFunction | ℹ️ Not available in Edit mode (Play-mode script) — last PASS was 17/17 at G179; G175 changed no server files |

---

## Verdict

**Release candidate CLEAN on HEAD `2fcf8033` (G175).** No runtime blockers introduced by G175.

---

## Carried open items (documentation-only, no runtime impact)

1. **Dead `rivals` flag** — `src/server/Flags.luau:66` `rivals = false`; RivalsService deleted in `8ef2c344`. Flag is off, no runtime impact. Action: remove entry OR add stub comment; add `## Feature Flags` section to `docs/LAUNCH.md`.
2. **Missing `docs/LAUNCH.md` feature flag table** — commits `trophyBolt=true`, `restoration=true`, `rivals=false` not documented. Action: add `## Feature Flags` table.
3. **`test_ui_contracts.luau` G176 block** — lines ~1540–1600 (G176 FxPlayer/MoneyPopGui section) in working tree only, never committed. No runtime impact. Action: commit when implementing G176 FxPlayer/WorldArt popup changes, or discard if G176 is deferred.

---

## Studio QA queue status (from MANAGER_READY.md `## Studio QA`)

The Studio QA queue in MANAGER_READY.md contains entries X70, X71, X80 and G55–G164 era items. These are UI/UX Studio Play checks that require an active Play session and manual interaction (paint panels, garage inspect, turntable drag, accessibility toggles). They are not automatable from Edit mode.

**Recommendation for Parker:** The next Studio QA session should focus on:
- **X70** (first purchase cash deduction + owned list)
- **X71** (paint selection UI sync on reopen)
- **X80** (adjacency stale arrows)
- **G86 Garage Swatches / Colorblind contrast** (`abdbcad4`) — most directly related to G175 SkinSwatches changes

---

Studio lock released.
