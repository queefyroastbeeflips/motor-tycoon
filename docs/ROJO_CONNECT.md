# Rojo connect: how Studio gets the current repo build

One server, one port: `rojo serve default.project.json --port 34880` from `C:\Users\Parker\Documents\MotorTycoon`.
Start it with `powershell -ExecutionPolicy Bypass -File tools\studio\start_rojo.ps1` (does nothing if it already runs).
The watchdog starts it too (checked every 15 minutes). Do NOT start other `rojo serve` processes or other ports, and do not
use 34872 or 34942 (old leftover servers serving old checkouts; ignore them).

Studio side (set up once by Claude Chat on 2026-12-14, with the owner's approval):
- Rojo plugin 7.7.1, "Auto Reconnect" is ON, and the place is remembered at localhost:34880. When Studio opens the place and the
  server is running, it connects by itself. No click needed.
- Studio asks "Allow plugin Rojo to access localhost:34880?" only once per port. It was answered Allow.

Check it is connected and current (no mouse needed): with the roblox_studio MCP tools run search_game_tree or script_read for a file that
changed in the last commit (for example StarterPlayer client script JobsUi or the Strings module). Present means synced.

If it is not connected (rare: Studio was reopened before the server was up, or Rojo errored), the lane that holds the Studio lock does this
(computer use, needs the lock because it owns the mouse):
1. Run tools\studio\start_rojo.ps1.
2. Bring Studio forward. The Rojo panel is in the right dock. If it is cramped, drag the dock's left edge to the left to widen it.
3. If it shows Disconnect with another port, press Disconnect first. In the Not Connected page, click the port field, select all, type 34880.
4. Press Connect (red button). If a toast or the panel says "Allow plugin Rojo to access ...", press Allow. If a toast asks "Would you like to connect?", press Connect.
5. Wait for the toast "Connected to session 'MotorTycoon' at localhost:34880". Then confirm with step "Check it is connected".
Unattended lanes usually cannot use computer use (the owner must approve app access, and it expires after 2 hours without use). If you cannot, write one OWNER_TODO line
"Studio: press Connect in the Rojo panel (localhost:34880)" and run the checks that do not need the synced build.

Never use File > Publish, Save to Roblox or Customize anything while doing this.

Pop-ups while doing this: see docs/APPROVALS.md.

## Self-fix without computer use (management 2026-12-16): use the roblox_studio MCP itself
After a Studio restart the Rojo plugin may not be synced (build-sync check fails: SeasonPassUi, DevQA or newer files missing in Studio). Do NOT stop and wait for the owner. With the Studio lock held, use the roblox_studio MCP tools `screen_capture` (look at Studio) and `user_mouse_input` (click inside Studio) and `list_plugin_actions` (open the Rojo window):
1. Open the Rojo panel (list_plugin_actions toggle, or the Plugins tab > Rojo). screen_capture to read it.
2. If it says Not Connected: set host localhost and port 34880, press Connect.
3. If it shows a sync confirmation (Accept / Abort / "changes to sync"), press Accept. This is the usual blocker after a crash (Rojo asks before the first sync into an existing place).
4. In the Rojo plugin Settings set the confirmation behaviour to the least-asking option (Never or Initial) so it stops asking, then re-run the build-sync check (JobsUi and SeasonPassUi both present, DevQAService source length matches the repo).
Only if the clicks cannot reach the panel, write the one OWNER_TODO line. Never File > Publish, never Save to Roblox.
