# Studio QA Report — 2026-12-24T06:40Z

**Run:** Scheduled Studio QA · 2026-12-24T06:40Z (00:40 CST)
**Studio:** `6305b42c-0489-47d9-8270-a73b470915eb` · Place `104536036654705` · Universe `10780541589`
**Previous report:** 2026-12-24T03:40Z @ `a0b01cd2`
**src HEAD this run:** `af45f9f6` (G68)
**New src commits since last report:** G67 (`012099ec`), G68 (`af45f9f6`)
**Lock taken:** `f5f8cce8` · released clean

---

## Startup

| Check | Result |
|---|---|
| MapAudit | ALL PASS: pass 572 / fail 0 / parts 25364 / road 921 |
| Kit warnings | Only expected `[Kit] skipped square flower bed/picnic` ×2 each (road in the way) |
| Audio preload warnings | Zero |
| RegionBeacons | 6 placed, missing: none |
| Server start | Clean |
| Client start | Clean |

---

## DevQA — 17/17 PASS

All 17 headless checks passed (same list as prior report):
recall fee, radio clue, wreck story, rope strain, town rep, comeback bonus, kill switch, Good Samaritan, MoveGuard grace, happenings, vehicle wear round-trip, server health rules, anti-exploit guard, Season 1 save round-trip, season pass level steps, yard crew hire rules, next goal line.

---

## G67 checks (`012099ec`) — DecorUi / PlotAccessUi / RouteUi rounded borders

| Check | Result |
|---|---|
| `DecorUi` present (ClassName=LocalScript) | ✅ PASS |
| `PlotAccessUi` present (ClassName=LocalScript) | ✅ PASS |
| `RouteUi` present (ClassName=LocalScript) | ✅ PASS |
| `DecorUi` UICorner radii (10 / 8 / 6 px) | ✅ PASS (confirmed in source) |
| `PlotAccessUi` UICorner radii (10 / 8 px) | ✅ PASS (confirmed in source) |
| `RouteUi` UICorner helper present | ✅ PASS |

---

## G68 checks (`af45f9f6`) — WeatherChip / NightWreckMarker / PassToast / ComebackPopup HUD chips

| Check | Result |
|---|---|
| `WeatherChip` present (ClassName=LocalScript) | ✅ PASS |
| `NightWreckMarker` present (ClassName=LocalScript) | ✅ PASS |
| `EventResult` present (ClassName=LocalScript) | ✅ PASS |
| `ComebackPopup` present (ClassName=LocalScript) | ✅ PASS |
| `PassToast` present (ClassName=LocalScript) | ✅ PASS |
| `WeeklyBoardHelper` present (ClassName=ModuleScript) | ✅ PASS |
| `WeatherChip` minimap clearance — G68 comment in source | ✅ PASS |
| `WeeklyBoardHelper.rightChipOffset` 520 px threshold | ✅ PASS (line 138: `if viewportX >= 520`) |
| Left-of-minimap dock on wide screens | ✅ PASS (confirmed logic) |
| Stack-below-minimap on narrow phones | ✅ PASS (confirmed logic) |
| `WeatherChip` P.GOLD border stroke | ✅ PASS |
| `PassToast` P.GOLD text + border | ✅ PASS |
| `ComebackPopup` P.GOLD border + title + ok button | ✅ PASS |
| Minimap SIZE_PHONE / SIZE_PC from Config.Minimap | ✅ PASS (required in WeeklyBoardHelper) |

---

## Season 1 remotes — carry-over FAIL from G66

| Remote | Status |
|---|---|
| `ClaimSeasonReward` | ❌ FAIL — not in `src/` (SeasonService unimplemented) |
| `ClaimQuestReward` | ❌ FAIL — not in `src/` (SeasonService unimplemented) |
| `HireCrewMember` | ❌ FAIL — not in `src/` (renamed to `CrewAction` in G67 — see note) |
| `UpgradeSkill` | ❌ FAIL — not in `src/` (SeasonService unimplemented) |

**Note:** G67 source shows `CrewUi` fires `RemoteEvents.get("CrewAction")` and `SeasonPassUi` fires `RemoteEvents.get("PassAction")` — the remote *names* have changed from the G66 non-existent names. `PassAction` and `CrewAction` are the actual names needed in `src/shared/Remotes.luau`. The original `HireCrewMember`/`ClaimSeasonReward` names from G66's FAILED check are superseded. Required server work: `src/server/SeasonService.luau` (new), add `PassAction` + `CrewAction` entries to `src/shared/Remotes.luau`.

---

## Items still needing screen control (carry-over — 10 items)

X70, X71, X80 (from earlier checklist), G66 Season 1 panel button sizes (≥44 px at 360×640/640×360/1920×1080), G65 WeeklyBoard/GoalsBoard docking at viewport boundaries, G62 turntable touch input. G68 chip pixel sizes (WeatherChip 146×26, NightWreckMarker) confirmed in source but not measured in device emulator.

---

## Summary

| | Count |
|---|---|
| ✅ VERIFIED | 24 (startup 6 + DevQA 17 + G67/G68 source checks all PASS) |
| ❌ FAILED | 4 (Season 1 remotes — carry-over; remote names now corrected to PassAction/CrewAction) |
| ⚠️ NOT TESTED (needs screen control) | 10 |

**No Studio edits made. No publish performed. Lock released.**

---

## Suggested next tasks for Claude/Codex

1. **SeasonService stub** — `src/server/SeasonService.luau`: wire `PassAction` and `CrewAction` RemoteEvents; validate payload (player, action string), guard with season-pass flag and Ledger; add both names to `src/shared/Remotes.luau`. Definition of done: DevQA `Season 1 progress survives a save round trip` still passes, and `Remotes.get("PassAction")` and `Remotes.get("CrewAction")` resolve without error in-play.
2. **ClaimSeasonReward / ClaimQuestReward** — add to SeasonService after PassAction, as separate RemoteEvents; server computes reward, routes through Ledger, marks quest/pass complete in profile.
3. **G62 turntable touch** — scope: `src/client/TurntableInput.client.luau` (or equivalent); fix mobile drag handling; test with TouchEnabled mock.
