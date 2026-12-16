OWNER CONFIRMED (2026-12-14, Parker): place 104536036654705 (universe 10780541589, window title "Motor Tycoon: Salvage and Haul") is the main game place and the development place. It is not live yet. AIs may open it, playtest, run audits and flip dev flags there through the lock. AIs never publish, never File > Publish, never Save to Roblox and never call save_place or close_place; the owner does the release click. Code reaches Studio through the repo and Rojo, not by editing scripts in Studio. Studio QA must NOT stop because the place name looks like the real game; that is expected.

owner: none, since: 2026-12-16T17:31Z
note: whoever needs the Studio GUI writes "owner: <build|map|planner>, since: <UTC time>", commits and pushes this file, and writes "owner: none, since: 2026-12-08T05:05Z time> when done. A lock older than 30 minutes is stale.

ONE STUDIO RULE (owner, 2026-12-03). Applies to every lane.
1. There is one shared Studio window: the private "Motor Tycoon TEST" place (placeId 104536036654705).
2. Before opening Studio, run: powershell -ExecutionPolicy Bypass -File tools\open_studio.ps1  It refuses to start a second Studio. Do not launch Studio any other way.
3. No new Baseplate or Place1 windows. If one is truly needed (TEST broken), say why in HANDOFF, then save it outside the repo and close it before releasing the lock.
4. Before writing "owner: none, since: 2026-12-08T05:05Z time> stop Play, close any extra windows you or a multiplayer test opened, and stop your rojo serve. Leave only the TEST window.
5. If you find extra Studio windows, check the lock, save any that hold a place to C:\Users\Parker\Documents\MotorTycoon-studio-backups, close them, and note it in HANDOFF.
6. Publish from the TEST window only to the place named in docs/TEST_PLACE.md (owner approved 2026-12-15); never to the live place.
7. (planner, 2026-12-08) The lock also covers the screen: whoever holds it owns the mouse and keyboard of the shared PC. No other lane may use computer use (screenshots, clicks, typing) until the lock says "owner: none". Blender, Python, git and other command-line work does NOT need the lock because it never touches the screen, so run Blender headless (blender -b, or the bpy package) and keep the lock short.


## Test place publishing (owner decision 2026-12-15)
Read docs/TEST_PLACE.md. If TEST_PLACE_ID there has a number and the open Studio place ID matches it, QA may publish to that place only, to test save, rejoin and multiplayer. Otherwise never publish. Never publish to the live place.
