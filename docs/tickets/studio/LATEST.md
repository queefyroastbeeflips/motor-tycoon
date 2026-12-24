# Studio QA Report — 2026-12-24T00:40Z

**Run:** Scheduled cron, no human watching  
**Studio:** 6305b42c-0489-47d9-8270-a73b470915eb  
**Place:** 104536036654705, universe 10780541589  
**Branch:** main @ HEAD (cc2cc68c)  
**Rojo sync:** Connected (ProjectEvolution plugin joined; all src/ client scripts present in runtime Client folder)  
**Server memory:** 479 MB  

---

## Commits Reviewed Since Previous Run (cd294ca)

| Commit | Summary |
|--------|---------|
| G63 | MapScreen + MapZones + Minimap rescue/barn pins |
| G62 | GarageInspect 3D turntable, ShopCardHelper shop filters, init.client.luau |
| G60 | ReportMenu + ModerationUiHelper, Minimap barn ping |
| G58 | DustStorm + AudioFx storm visuals |
| fix(audio) | Loading.client + LoadingHelper PreloadAsync fix |
| C107/G55 | BadgeHelper, GarageInspect quick-open menus, IconSheet |

---

## Playtest Startup (Edit → Play)

```
[Kit] skipped square flower bed: a road is in the way  (×2 — expected)
[Kit] skipped square picnic: a road is in the way  (×2 — expected)
[RegionBeacons] placed 6, missing: none
[MapService] salvage spots: Westfield 27, OpenCountry 30, Ironworks 35, PineRidge 30, CrusherQuarry 32, OldSmokey 32, Dustbowl 32, LakeRust 20
[MapService] map built: 921 road parts
[RegionSpawn] filled Ironworks 35, LakeRust 20, OpenCountry 30, PineRidge 30, Westfield 27
[MotorTycoon] server started
[MotorTycoon] client started
[MapAudit] SUMMARY ALL PASS: pass 572, fail 0, parts 25364, busiest chunk 364, road parts 921
```

**Result: CLEAN — no errors, no unexpected warnings.**  
*(AssistantCommand InfiniteYield is from the QA script's first failed attempt, not game code.)*

---

## Runtime Module Tests (Client DataModel)

| Module | Result | Detail |
|--------|--------|--------|
| MapZones | ✅ PASS | zones=7 legend=7 pins=6 fullCoverage=true missing=nil |
| MapZones.barnPinPosition | ✅ PASS | nil,false,true(no inst) all return nil safely |
| MapZones.rescuePositions | ✅ PASS | inactive=0 noFolder=0 nil-safe |
| MapZones.routeLine | ✅ PASS | horiz len=100 (geometry correct) |
| GarageInspect | ✅ PASS | MIN_TOUCH_TARGET=44 TURNTABLE_SPIN_DPS=28 TURNTABLE_STEP_DEG=45 |
| ShopCardHelper | ✅ PASS | 12 fns: arm/disarm/tapBuy/matchesFilter/etc. |
| ModerationUiHelper | ✅ PASS | table loaded |
| LoadingHelper | ✅ PASS | 10 fns: buildTips/collectSoundIds/computeProgress/preloadRatio/etc. |

**LocalScripts present at runtime** (not require()-able but confirmed in Client tree):  
ReportMenu, DustStorm, AudioFx, MapScreen, Minimap — all ✅

---

## Summary

**Status: PASS** — All new scripts from G58–G63 loaded without errors. MapZones has correct zone count (7), legend items (7), pin types (6), full-coverage flag. GarageInspect turntable constants valid. All ModuleScript helpers load cleanly. No runtime errors in playtest console.

**No issues found. No Studio edits made. No publish performed.**

---

*Next suggested Studio QA items for the manager queue:*
- Interactive spot-check of MapScreen M-key toggle, rescue pins, barn pin when barn is active
- GarageInspect turntable touch/mouse input (phone + PC)
- DustStorm visual trigger when weather state changes
- ReportMenu open/close from pause menu
