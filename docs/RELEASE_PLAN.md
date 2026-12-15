# Release plan (single source of truth; Manager updates this every run)

Goal: soft launch (private/beta audience first, no ads), then public. The owner clicks publish; the AIs get everything else ready.
Rule: AIs never publish, never use credentials, never spend. Owner-only items are listed at the bottom.

## Gates (all must be DONE before the owner publishes publicly)
| # | Gate | Who | Status |
|---|------|-----|--------|
| 1 | Saving works and never loses cash or vehicles (migrate, retry, session lock, forced leave) | Claude + owner test | Studio and live join verified by owner 2026-12-15; two-device session-lock test still owner |
| 2 | Every remote validated and rate limited, no debug remotes shipped | Claude | In progress: C45 done; remote list doc and debug-remote audit open (C77) |
| 3 | Anti-exploit: speed and teleport guard in log-only mode, wallet-jump alert | Claude | Open (C78) |
| 4 | Economy sound: no runaway cash, sinks working, pacing decided | Claude | Sim v3 done, pacing decided by management; recheck after new features (C79) |
| 5 | Onboarding: first 10 minutes works, hints optional, not too easy | Claude | Built (C70, C72); needs Studio feel check |
| 6 | Core feature set stable: Update 3 Recovery (winch jobs, keys, recipes, tow vehicles) | Claude | Built behind flags, switched on 2026-12-15; QA play-test pending |
| 7 | UI: phone sizes, controller, colorblind, reduced motion | Gemini + owner/QA | Contracts and polish done; real phone and controller check needs a person (owner or screen control) |
| 8 | Moderation basics: report, mute, block, trade kill switch | Claude | Built, on; kill switch for trading open (C80) |
| 9 | Telemetry: onboarding funnel, session start, save_failed, wallet events | Claude | Design done (C18); event helper open (C81) |
| 10 | Performance: part and wreck caps, streaming, 30+ FPS target | Claude + QA | Budget script and caps done; real device FPS needs owner |
| 11 | Art and store page: icon, thumbnails, trucks art, meshes, badges | Gemini + owner | Store pack made; owner uploads; new tow truck art waits for Gemini (quota until Dec 20) |
| 12 | Launch kit: patch notes template, launch code, bug form, first-week plan | Claude | Exists; refresh once features freeze (C82) |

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
