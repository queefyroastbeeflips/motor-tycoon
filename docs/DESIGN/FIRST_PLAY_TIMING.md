# First-play timing (C85, claude, 2026-12-15)
Offline reading of the code. Nothing was timed in Studio or on a phone, so the real spawn-to-first-action time is NOT measured.

## Budget from the code
- Loading screen: at least 2.5 s (`LoadingHelper.MIN_SECONDS`), gives up waiting for assets at 8 s (`PRELOAD_SOFT_CAP`). Best case about 2.5 s, worst about 8 s, all before the player can act. Gemini owns these files.
- Tips (`Config/FirstTips`): 8 tips in total, none in the first 60 s (`QUIET`), then at most one per 45 s, each shown once. Event driven, so in a normal first 10 minutes only firstSale, firstTow, rare and maybe fullTruck fire. They never cover the first 20 s. No trim needed: tips are already limited to 1 per 45 s after a quiet minute.
- First sale banner now shows the next goal (C84).

## Verdict against "under 20 s to first action"
- Code allows about 3 to 8 s of loading, leaving 12 s or more for the first action. Plausible, not proven.
- Risk: a slow phone hits the 8 s cap, then the welcome card and the first objective still have to be read.

## Studio check (needs a person)
Stopwatch from pressing Play to the first grab or strip action on a fresh profile, desktop and phone. Pass: under 20 s. If over, first suggestion is lowering `MIN_SECONDS` to 1.5 and `PRELOAD_SOFT_CAP` to 5 (Gemini lane).
