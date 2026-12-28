# Quota status

One line per event, newest last. lane.py writes COOLDOWN when a CLI hits a rate or usage limit. The dispatcher re-checks a cooled lane every 30 minutes and writes RESTORED when it works again.
Reroute order for a blocked ticket: Claude, Codex, Gemini (the lane that owns the files comes first when it has quota).
- 2026-12-15 01:57 UTC gemini: OK
- 2026-12-15 01:57 UTC QA note: the gemini OK line above is not a completed task; no output and no file were produced.
- 2026-12-15 02:09 UTC gemini: OK
- 2026-12-15 05:35 UTC gemini usage: 5h 0%, weekly 68% — COOLDOWN until at least 2026-12-15 06:44:51 UTC (00:44:51 CST); weekly resets 2026-12-20 22:53:32 UTC. Resume only after measured >30%; G25 offline audit rerouted to Claude.

- 2026-12-15 06:17 UTC codex: COOLDOWN until 00:22 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-15 06:28 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-15 06:40 UTC codex: COOLDOWN until Fri Dec 18 10:01 PM local local (measured from HTTP 429 in the Hermes log)
- 2026-12-15 06:41 UTC gemini usage: 5h 0%, weekly 70% (5h resets 06:44:51 UTC); gemini stays COOLDOWN. Manager rerouted codex X3 to claude, X4/X5 to gemini (after restore), X2 waits on claude H1.
- 2026-12-15 07:25 UTC gemini usage: 5h 88%, weekly 68% - RESTORED. Gemini queue active again (G16-G20).

- 2026-12-15 07:31 UTC gemini usage: 5h 84%, weekly 66% (5h resets 11:44:51 UTC); gemini stays ACTIVE. codex COOLDOWN until Fri Dec 18 10:01 PM local, unchanged.

- 2026-12-15 09:25 UTC claude: possible quota message in a short reply: : nothing. Three type-check errors from another lane's unsaved screen edits are still showing, and they aren't mine.  session_id: local-cbd8e364a034613d2ba3f783a0838fe4dd93d663aca232ae63fce2a06265ce93
- 2026-12-15 10:32 UTC gemini usage: 5h 0%, weekly 44% (5h resets 11:44:51 UTC); gemini stays COOLDOWN. Note: the 07:31 UTC line (5h 84%) conflicts with this reading; the 10:32 reading is the current one. Codex COOLDOWN until Fri Dec 18 10:01 PM local, unchanged. Manager rerouted codex X8 to claude.

- 2026-12-15 11:45 UTC gemini: RESTORED (agy usage 5h 100%, weekly 44%); watchdog reactivated its queue

- 2026-12-15 12:18 UTC claude: possible quota message in a short reply: plus your pick on the pacing option. - Blocked: nothing. The 3 type errors are still in another lane's screen files.  session_id: local-cbd8e364a034613d2ba3f783a0838fe4dd93d663aca232ae63fce2a06265ce93

- 2026-12-15 12:30 UTC gemini usage (manager): 5h 70%, weekly 36%; gemini ACTIVE. codex COOLDOWN until Fri Dec 18 10:01 PM local, unchanged.

- 2026-12-15 16:32 UTC gemini usage (manager): 5h 0%, weekly 18% (5h resets 2026-12-15 16:44Z); gemini stays COOLDOWN until above 30%. codex COOLDOWN until Fri Dec 18 10:01 PM local, unchanged.

- 2026-12-15 16:46 UTC gemini: RESTORED (agy usage 5h 100%, weekly 18%); watchdog reactivated its queue
- 2026-12-15 18:35 UTC gemini usage (manager): 5h 68% remaining, weekly 9% remaining (resets 2026-12-20T22:53:32Z); gemini COOLDOWN (weekly under 10%). codex COOLDOWN until Fri Dec 18 10:01 PM local, unchanged.
- 2026-12-15 20:37Z gemini: paused (weekly 9%, under 10% rule) until 2026-12-20T22:53Z, unchanged. codex COOLDOWN until Fri Dec 18 10:01 PM local, unchanged.

- 2026-12-15 22:35 UTC gemini usage (manager): 5h 94% remaining, weekly 6% remaining (resets 2026-12-20T22:53Z); gemini stays paused (weekly under 10%). codex COOLDOWN until Fri Dec 18 10:01 PM local, unchanged; its X2/X11 rerouted to claude as C90.

2026-12-15 18:32 manager: gemini usage (health.md watchdog, agy usage not re-run): 5h 88%, weekly 4%. Gemini stays paused until weekly reset 2026-12-20T22:53Z. Codex COOLDOWN until Fri 2026-12-18 22:01 local; X2/X11 remain rerouted to Claude (C90).

- 2026-12-16 01:31 UTC claude: COOLDOWN until 19:51 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-16 02:00 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-16 02:31 UTC manager: agy usage gemini 5h 76% left, weekly 1% left (resets 2026-12-20T22:53Z); Gemini stays PAUSED under the 10% weekly rule

- 2026-12-16 06:33 UTC manager: agy usage gemini 5h 96%, weekly 1% (resets 2026-12-20T22:53Z); Gemini stays PAUSED
- 2026-12-16 08:30 UTC agy usage: Gemini weekly remaining 0% (resets 2026-12-20T22:53:32Z), five-hour 100%. Gemini stays paused. Codex cooldown to 2026-12-18 22:01 local. Claude restored 02:00 UTC.
- 2026-12-16 12:30 CST manager: agy usage gemini weekly 0%, resets 2026-12-20T22:53Z; Gemini stays PAUSED; Codex cooldown to 2026-12-18 22:01 local. Claude queue refilled to C143-C147 (C143 fixes the Studio QA save-round-trip test threshold, passXp 250 vs 310).

- 2026-12-16 16:30 CST manager: agy usage gemini weekly 0% (resets 2026-12-20T22:53Z), five-hour disabled; Gemini PAUSED; Codex cooldown to 2026-12-18 22:01 local

- 2026-12-17 10:31 UTC manager: agy usage gemini weekly 0% (resets 2026-12-20T22:53:32Z), five-hour disabled; Gemini stays PAUSED. Codex cooldown to 2026-12-18 22:01 local. G54/G57/G59/G61 rerouted to Claude C168-C171.

- 2026-12-17 14:31 UTC manager: agy usage gemini weekly 0% (resets 2026-12-20T22:53:32Z), five-hour disabled; Gemini stays PAUSED. Codex cooldown to 2026-12-18 22:01 local.

- 2026-12-17 17:15 UTC claude: COOLDOWN until 11:42 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-17 17:45 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-17 18:45 UTC claude: COOLDOWN until 13:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-17 19:45 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-17 21:45 UTC claude: COOLDOWN until 16:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-17 23:30 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-18 00:45 UTC claude: COOLDOWN until 19:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-18 01:45 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-18 02:45 UTC claude: COOLDOWN until 21:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-18 03:30 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-18 03:45 UTC claude: COOLDOWN until 22:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-18 04:45 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-18 05:30 UTC claude: COOLDOWN until 23:46 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-18 06:00 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-18 06:45 UTC claude: COOLDOWN until 01:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-18 07:45 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-19 00:15 UTC codex: COOLDOWN until 18:36 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-19 01:15 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-19 01:30 UTC codex: COOLDOWN until 19:45 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-19 02:15 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-19 02:30 UTC manager: `agy usage` reports 0% Gemini weekly remaining; 5-hour window disabled; weekly reset `2026-12-20T22:53:32Z`. Codex RESTORED (02:15 UTC); only isolated CI repair is active, shared feature lane remains paused.

- 2026-12-19 07:30 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-20 23:45 UTC codex: COOLDOWN until 18:03 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-21 00:45 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-21 08:00 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-22 07:30 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-22 13:00 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-22 15:15 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-22 23:00 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-23 19:15 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-23 23:45 UTC claude: COOLDOWN until 18:11 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-24 00:30 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-24 00:30 UTC gemini: COOLDOWN until 18:47 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-24 01:00 UTC gemini: RESTORED (cooldown time passed, no new 429)

- 2026-12-25 11:15 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-25 16:45 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-26 22:30 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-27 03:45 UTC codex: COOLDOWN until 22:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-27 04:15 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-27 09:45 UTC codex: COOLDOWN until 04:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-27 10:15 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-27 10:30 UTC claude: RESTORED (cooldown time passed, no new 429)

- 2026-12-28 03:45 UTC codex: COOLDOWN until 22:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-28 04:15 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-28 06:45 UTC codex: COOLDOWN until 01:12 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-28 07:15 UTC codex: RESTORED (cooldown time passed, no new 429)

- 2026-12-28 21:45 UTC codex: COOLDOWN until 16:10 local local (measured from HTTP 429 in the Hermes log)

- 2026-12-28 22:15 UTC codex: RESTORED (cooldown time passed, no new 429)
