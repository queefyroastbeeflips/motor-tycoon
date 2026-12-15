# Gemini tickets (Antigravity app, Parker in the loop)

The Manager leaves each Gemini ticket in OPEN/ as T-<time>.md (python tools/hermes/lane.py gemini-app <ticket-file> --repo <repo>). Parker says "go" in the Antigravity app chat. The app's Gemini works through every OPEN ticket in order and, for each one, writes DONE/T-<time>.result.md, moves the ticket file into DONE/, and adds a line to docs/BOARD.md. The Manager reads DONE/*.result.md, checks the work (stylua, tests) and plans the next tickets.

See the state: python tools/hermes/lane.py gemini-app --list --repo <repo>
