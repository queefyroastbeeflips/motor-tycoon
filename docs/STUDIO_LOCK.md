owner: build, since: 2026-12-03 21:47 UTC
note: whoever needs the Studio GUI writes "owner: <build|map|planner>, since: <UTC time>", commits and pushes this file, and writes "owner: none" when done. A lock older than 30 minutes is stale.

ONE STUDIO RULE (owner, 2026-12-03). Applies to every lane.
1. There is one shared Studio window: the private "Motor Tycoon TEST" place (placeId 104536036654705).
2. Before opening Studio, run: powershell -ExecutionPolicy Bypass -File tools\open_studio.ps1  It refuses to start a second Studio. Do not launch Studio any other way.
3. No new Baseplate or Place1 windows. If one is truly needed (TEST broken), say why in HANDOFF, then save it outside the repo and close it before releasing the lock.
4. Before writing "owner: none": stop Play, close any extra windows you or a multiplayer test opened, and stop your rojo serve. Leave only the TEST window.
5. If you find extra Studio windows, check the lock, save any that hold a place to C:\Users\Parker\Documents\MotorTycoon-studio-backups, close them, and note it in HANDOFF.
6. Never publish from the TEST window without the owner's yes. As of this date it still holds old Mastery scripts (see HANDOFF, Q24).
