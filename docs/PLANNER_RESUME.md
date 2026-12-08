> READ FIRST (2026-12-08): docs/GAME_BIBLE.md is the top plan for every lane (vision, pillars, rules, decisions) and docs/SYSTEMS_SPEC.md says how every system works. Where this file disagrees with the bible, the bible wins.

# Planner resume sheet (read this first in a new planner chat). Updated 2026-12-03 03:00 CT.
Project: MOTOR TYCOON, Roblox multiplayer salvage/haul/process/sell/build game (Lumber Tycoon-like, cars are the trees). Repo: queefyroastbeeflips/motor-tycoon (private, main). Owner: Parker. I am the PLANNER; BUILD (gameplay code) and MAP (world) are other chats. Docs are the shared channel.

## Mode
READINESS MODE: drive toward safe release. Owner chose "wait until tests pass", no public release now. Never release/publish to Roblox, no credentials, no spending. Docs only unless a lane is idle and owner says so.

## Where things stand
- Gates (docs/READY_TO_RELEASE.md): Gate 1 mostly verified in Studio (QA 32-36, 38); needs real published-server rejoin test and QA 37 (owner). Gates 2-5 need people (stranger first-10-min test, phone/controller, two players, owner admin).
- Open owner action: crash sound id 101279453194662 is "not approved" (check in Creator Hub).
- v2 design set done, build only after Gates 1-3 green: docs/DESIGN/README.md (index), BUILD_QUEUE_V2.md, ECONOMY_V2_CALIBRATION.md (tools/economy_v2_sim.py), PASS_AND_DAILIES.md. Queue note for build lane: Q19. Tow truck body: Q18 (ids in docs/CONTENT/VEHICLE_MESHES.md, already imported to owner account).
- Owner decisions made: cars are the trees; goal is money+base+loot+vehicles; building only on own plot; all 7 zones open by tier; slow Lumber Tycoon build-up; solo-first winch; plot permissions Visitor/Whitelist/Blacklist; skid steer cut; races/deliveries side only; season pass + dailies + free Pass Starter (equal stats) + Season Vehicle at end (no pay-to-win). Tier 3 at 55,000 assumed.
- Owner still must: create the game pass in Creator Hub and send id, pick prices; run published-server tests.

## Open (2026-12-03 17:20 CT)
Q20 to Q26, Q30, Q31 done; Mastery gone from TEST; TEST published v29 (build says Parker allowed it). Q33: no V2 past V2-1 until Gates 1 to 3 are green. Q34: pacing target. Owner: check TEST audience is private, rejoin test on v29, first-10-minutes test, controller and real phone.

- 12-04: Parker asked for development over review: fewer checks, more automated work. Branch `planner-dev` waits for the
  build chat: run `tools/run_tests.py`, selene and rojo build, then QA 55-59 in the TEST place, then merge. See HANDOFF.
## Routine each pass (also in the scheduled prompt)
git pull --rebase; read newest HANDOFF.md, QUESTIONS.md, PLANNER.md; review new commits for exploits/balance; write Q entries; tick gates; commit docs only with message file ending Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com> and Claude-Session line; push origin HEAD:main; guarded PC pull (skip if .git rebase-merge/rebase-apply/index.lock or unpushed commits) in C:\Users\Parker\Documents\MotorTycoon with git pull --ff-only --autostash origin main; re-arm send_later 120 min.

## Tooling notes
Studio GUI is single-lane via docs/STUDIO_LOCK.md; computer-use grant expires after 2 h idle; model upload only through Studio Asset Manager import (web uploader rejects meshes) or an owner-made Open Cloud key (tools/upload_model.ps1 reads ROBLOX_API_KEY).
Standing prefs: "continue" = big batches of real work; anything written for him should sound human; assume permission for housekeeping.

## Scheduled chain
The planner timer (send_later, trig_01YP6sEqaz4GRSPKsTUFewyR, fires 2026-12-03 10:48 UTC) delivers into the chat that armed it. In a new chat, re-arm it there and let the old one lapse.
