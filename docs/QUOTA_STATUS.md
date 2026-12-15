# Quota status

One line per event, newest last. lane.py writes COOLDOWN when a CLI hits a rate or usage limit. The dispatcher re-checks a cooled lane every 30 minutes and writes RESTORED when it works again.
Reroute order for a blocked ticket: Claude, Codex, Gemini (the lane that owns the files comes first when it has quota).
- 2026-12-15 01:57 UTC gemini: OK
- 2026-12-15 01:57 UTC QA note: the gemini OK line above is not a completed task; no output and no file were produced.
- 2026-12-15 02:09 UTC gemini: OK
