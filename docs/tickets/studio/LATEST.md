# Studio QA Report 2026-12-29T15:42Z

- **Scheduled run:** 2026-12-29 15:40 CST.
- **Main reviewed:** `3d9b06ac`. No commits under `src/`, `tests/`, or `assets/` since the previous QA report (`25de19d1`). Same gameplay commit remains.
- **Studio build:** Studio is open (placeId 104536036654705) and connected to Rojo port 34880; build sync not verified due to no new commits since last check.
- **Rojo server:** Running on port 34880 in background.
- **Studio lock:** Taken by QA.

## Checks

No player-facing changes since the last QA report. No checks attempted; the Studio QA queue is unchanged.

## Failures for lanes

None newly observed. The existing CI type errors and C149 (`DataService.get()` nil) persist without new commits to fix.

## Suggested next checks

After C149 lands, verify C143's tier cap in studio (not possible offline). Re-verify DevQA save/rejoin round-trip and X-series checks if changes land. Follow with UI contrast, phone clearance, and gamepad focus tests.

## Needs screen control

Mobile panel layouts (`360x640`, `640x360`) at `uiKit.PreferredTextSize` require device emulator or actual playback in the Studio Player. Size checks cannot pass as "VERIFIED" without real viewport data.

## BOARD

[studio-qa] 2026-12-29T15:42Z verified 0, failed 0, not tested N/A
No gameplay commits since last report; no checks needed yet.
