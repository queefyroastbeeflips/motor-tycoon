# Release plan (single source of truth; Manager updates this every run)

Goal: soft launch (private/beta audience first, no ads), then public. The owner clicks publish; the AIs get everything else ready.
Rule: AIs never publish, never use credentials, never spend. Owner-only items are listed at the bottom.

## Gates (all must be DONE before the owner publishes publicly)

> 2026-12-18 17:30 -0600: **2/12 done** (2, 8). [offline CI on f08a45f](https://github.com/queefyroastbeeflips/motor-tycoon/actions/runs/50408738741) failed; this snapshot does not change flags or complete runtime gates.
| # | Gate | Who | Status |
|---|------|-----|--------|
| 1 | Saving works and never loses cash or vehicles (migrate, retry, session lock, forced leave) | Claude + owner test | Studio and live join verified by owner 2026-12-15; two-device session-lock test still owner |
| 2 | Every remote validated and rate limited, no debug remotes shipped | Claude | Done: 49 remotes documented and audited (C77, docs/REMOTES.md); rate limits fail closed (C16). Three button remotes lowered to 2/s burst 4 (client fires only on taps). |
| 3 | Anti-exploit: speed and teleport guard in log-only mode, wallet-jump alert | Claude | Built, log-only, flags moveGuard and walletJump OFF (C78); switch on in a private test, read the log, then decide |
| 4 | Economy sound: no runaway cash, sinks working, pacing decided | Claude | Sim v3 done, pacing decided by management; rechecked C79 and C86; new Season 1 flags (crew wages, pass, contract) add sinks and small sources, all off; recheck when they go on | |
| 5 | Onboarding: first 10 minutes works, hints optional, not too easy | Claude | Built (C70, C72); needs Studio feel check |
| 6 | Core feature set stable: Update 3 Recovery (winch jobs, keys, recipes, tow vehicles) | Claude | Built behind flags, switched on 2026-12-15; QA play-test pending; CI blocked: Parts and service contracts; recovery playtest not yet repeated. |
| 7 | UI: phone sizes, controller, colorblind, reduced motion | Gemini + owner/QA | Contracts and polish done; real phone and controller check needs a person (owner or screen control); CI blocked: ChainHints ScreenGui classification; device evidence still pending. |
| 8 | Moderation basics: report, mute, block, trade kill switch | Claude | Built, on; trading kill switch done (C80, tradingKill) | |
| 9 | Telemetry: onboarding funnel, session start, save_failed, wallet events | Claude | Event helper built, log-only, flag telemetry OFF (C81); owner decides where the log goes | |
| 10 | Performance: part and wreck caps, streaming, 30+ FPS target | Claude + QA | Budget script and caps done; real device FPS needs owner; CI blocked: quarry/road checks; no new device FPS evidence. |
| 11 | Art and store page: icon, thumbnails, trucks art, meshes, badges | Gemini + owner | Store pack made; owner uploads; new tow truck art waits for Gemini (quota until Dec 20) |
| 12 | Launch kit: patch notes template, launch code, bug form, first-week plan | Claude | Refreshed (C82, C89 light); refresh again when the flag list freezes; weekly Creator Hub reread open (C89) | |

## Phases
1. Build (now to ~Dec 20): finish gates 2, 3, 4, 8, 9, 12. Claude lane works release-gate items first, then polish.
2. Freeze and test (about 2 days): no new features. QA runs full Studio checklist, owner does device checks (phone, controller, two-device save).
3. Soft launch: Roblox Experience Beta, owner publishes, 2 weeks, watch gates in docs/LAUNCH.md Phase 3.
4. Public: owner flips public when soft-launch gates pass.

## Owner-only (cannot be done by AI)
- Publish and release click; set audience (private beta vs public).
- Maturity questionnaire, store page uploads (docs/OWNER_TODO.md B), badges and asset IDs (C).
- Two-device save test, phone and controller test, invite one tester.
- Discord, group and social accounts.

## Missing per gate (C109, 2026-12-15, from the repo and flags)
- Gate 1: two-device session-lock test (owner). Schema is v17 (wear); private-place save and rejoin check of the wear field is queued for Studio QA.
- Gate 2: nothing open.
- Gate 3: needs a log read from a private test with moveGuard on; nothing blocks otherwise.
- Gate 4: owner picks tier pacing (C14 option B or C17 v2) and the Flatbed buff (X6); late-game coin sink (C79) undecided.
- Gate 5, 6, 7, 10: need a person in Studio or on a phone (feel check, QA play-test, phone and controller, device FPS).
- Gate 9: a log destination for telemetry lines.
- Gate 11: tow truck art (Gemini, quota), owner uploads.
- Season 1 pieces built server-side behind OFF flags and waiting for other lanes: pass claim UI and XP hooks (C102), crew hire UI and storage shed (C99), contract wreck and star display (C100), storm visuals and Pass Rig part (C101), perk application (C98), wear hooks and repair button (C108), Car Show panel (C96), time trial remote (C92), Legend quest title (C93).
- Flags that are ON today: see src/server/Flags.luau; all Season 1 flags are OFF.
