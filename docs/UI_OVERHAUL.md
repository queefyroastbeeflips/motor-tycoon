# UI overhaul plan (map lane review, 2026-12-08)

Owner asked for a full UI overhaul ("clunky"). The client UI belongs to the BUILD lane (src/client/*), so this is a
review and a plan for them, not an edit. Looked at in Studio on a 1320 x 420 play view, fresh profile, standing in
Westfield. Nothing here changes gameplay.

## What looks clunky (seen on screen)
1. Two button groups with no shared look. Stats and Sound are flat blue at the top left, Yard / Codex / Paint / Map
   are green, purple, orange and blue at the bottom left. Four colours for four buttons says nothing.
2. Roblox's default player list (People, Money, Items) is still open top right. It repeats the money already in the
   bottom bar and costs a big dark box over the world.
3. Floating chips with no home: "Explored 1/9" and the waypoint chip ("Ironworks 11 m") sit at different spots on the
   right edge. The waypoint chip lands on top of shop signs in town.
4. World labels fight each other: the CONVOY text, "Contract Board" and shop name signs overlap each other at a
   normal street view distance.
5. The Codex panel is a small dark box that opens over the "Next upgrade" banner and the bottom bar, so the two
   things you look at most get covered. No tabs, no clear header, "???" tiles with no hint of the reward.
6. The carry bar reads "Carry 544/100" in solid red the whole time. It looks like an error, not a state.
7. The "Next upgrade" banner and the money / carry bar are two stacked boxes that should read as one bottom bar.

## Direction (one look, fewer things)
- One bottom bar: money on the left, carry in the middle, the next goal as a single line above it, small icon
  buttons on the right (Yard, Codex, Paint, Map) in ONE accent colour, with the open one highlighted.
- Hide the default player list (StarterGui:SetCoreGuiEnabled PlayerList false) and show money and items only in our bar.
- One slim corner stack for status chips (Explored, waypoint, convoy), in a fixed order, never over the street.
- Panels (Codex, Stats, Yard) share one frame: header with title and close X, tab row, scrolling body, always sized so
  the bottom bar stays visible (UiKit.fit already does most of this).
- Carry bar: neutral when under capacity, amber past 80 percent, red only when over the limit and a tooltip saying why.
- World labels: fade out by distance, one label at a time near the cursor, never over a shop name sign.
- Keep every touch target at least 44 px and every panel usable with a gamepad (UiKit already enforces these).

## Suggested order for BUILD
1. Hide the default player list and move Items into the bar (small, safe, immediate win).
2. One colour and one icon set for the four buttons.
3. Merge the banner and money / carry bar into one bottom bar.
4. Chip stack in a corner.
5. Panel frame and Codex tabs.
6. Label distance fade.

Map lane can take any of these (MapScreen is already ours) once BUILD says which files are free.

## Update 2026-12-08 02:15 (map lane, after reading the layout code)
Done and verified in Studio: step 1 and 2 (client/HudDock: player list hidden, six corner buttons share one dark body with a gold edge, Explored chip top right).
Corrections to the review above: items 5 and 7 (Codex panel covering the banner and bar, banner and bar looking like two boxes) were mostly an artefact of the small Studio play view (1320 x 420). Below 500 px of height init.client's layoutBottom deliberately ends panels above the bottom row, and on a roomy desktop the banner already sits on the bar at the same 560 px width with a gold edge. Item 6 (red carry bar) was real data: the test profile was carrying 544 against a limit of 100, so red is the correct state. Do not change those without testing on a real phone and a 1080p screen.
Still open and worth doing with a real device in hand: world labels overlapping at street distance (convoy text, Contract Board, shop signs), the waypoint chip landing on shop signs, and Codex tabs.

## Update 2026-12-08 02:15 (map lane): Codex tabs
Done and verified in Studio: Codex panel has a tab row (All, Mats, Finds, Rare, Muts, Cond., Secret, Places). Clicking a tab shows only that group, All shows everything; panel max height 380 so the tabs fit. Edit is in init.client.luau (codex block and layoutBottom). World labels were checked and are already distance-capped by their own services (40 to 90 studs), so no change was needed there.

## Update 2026-12-08 02:20 (map lane): Stats cards
Stats and Titles panel: the six stat lines are now six cards (big gold number, small caption) in a 3 by 2 grid, with the session time in the title row. Verified in Studio. Yard and Paint panels looked at: fine as they are.

## Update 2026-12-08 02:25 (map lane): signs and floating labels
Props.sign (every map sign, loop road signs included) now has an inset border, breathing room round the words and a soft text outline. Frontier gate boards got the same padding and outline. New client/LabelStyle.client.luau gives every floating world label (wreck and crate names, convoy board, shop names, NPC and plot labels) Gotham Bold, rounded corners, a little padding and a soft outline when they were still on the default font or a bare black box; labels that chose their own font or colour keep it. Verified in Studio: a loop road sign, shop name plates, the crate and convoy labels. Nothing was re-worded.

## Update 2026-12-08 02:40 (map lane): toasts, shop, contract board
Toasts slide and fade and cap their text size. Shop and contract rows, buy/deliver/close buttons are rounded; owned shop rows dim; contract timers go amber under a minute and red when expired. Compiles and lints clean; not yet watched in Studio.

## Update 2026-12-08 02:40 (map lane): checked in Studio
Toast, shop and contract board checked in Studio and read cleanly. Expired contracts say Expired. Convoy board label is three short lines instead of wrapping mid-bracket. Yard machine name labels now show within 42 studs and status labels within 30, so a row of machines no longer stacks its labels on top of each other.

## Update 2026-12-08 13:40 (map lane): phone-size check
Studio device emulator, iPhone 13 landscape (844 x 390): the shop panel (Ironworks, title and rows) and the contract board (three rows incl. expired and under-a-minute) both fit and read, close button reachable, toast shows above the objective strip. Contract board shows about one and a half rows at once and scrolls; the panel title is large for a short screen. Not tested: a real phone, other panels (auction, parts, yard, paint) at this size, portrait.

- Phone check (iPhone 13 landscape): Menu grid, Codex, Stats, Paint and Yard panels all fit; menu closes after a tap. Auction, parts and portrait not yet checked.

- HUD money chip counts up/down with a green/red flash and a floating +/- amount; carry and truck meters ease to their level; panels on a ScreenGui pop open (UiSkin, 92% to 100%). Checked in Play.

## Convoy screen (`src/client/ConvoyUi.client.luau`, Convoys v2)
- Self-contained client screen driven by the `ConvoyState` remote (`convoyV2` flag remains off until tested in Studio).
- Hidden whenever no convoy order is open and no receipt is pending.
- Open order: shows a compact corner status chip (timer, your share, team bonus, overall progress bar) that opens a `UiKit.fit` panel with per-material progress bars (`delivered / qty`), time left, base reward, `bonusNow / bonusMax`, and `yourPercent` / `yourWeight`.
- Order ended (`open = false` with `receipt`): opens the receipt view (`complete` status, `total`, `bonus`, and contributor rows with `name`, `weight`, `percent`, `amount`, and `leftEarly` marker) and holds it on screen until dismissed. Offline `stylua` check only; not yet tested in Studio.

## Gate 3 phone & controller pass (2026-12-15, Gemini)
- `src/client/SettingsUi.client.luau`: raised row buttons (`On/Off`, `+`, `-`, `Redeem`) to `44x44` px minimum touch targets and row height to `48` px, converted the list to a `ScrollingFrame` with `UiKit.fit(panel, 360, ...)` for short phone screens, and wired `UiKit.enforce`, `UiKit.focusOnOpen`, and `UiKit.closeOnB`.
- `src/client/MenuToggle.client.luau`: raised compact `MenuGrid` cell height from `42` px to `44` px (`grid.Size` height `140` -> `150` px) and wired `UiKit.enforce`, `UiKit.focusOnOpen`, and `UiKit.closeOnB`.
- `src/client/TradeUi.client.luau`: added `UiKit.closeOnB(frame)` for controller dismissal.
- Verified offline with `stylua --check src` (exit 0); Studio / real-device check still needed.

## UI consistency pass (2026-12-15, Gemini — G6)
- `src/client/UiKit.luau`: added canonical `UiKit.PALETTE` (`INK`, `CARD`, `ROW`, `ROW_ALT`, `ROW_ACTIVE`, `TRACK`, `TEXT`, `MUTED`, `GOLD`, `GREEN`, `BLUE`, `AMBER`, `RED`, `DISABLED`), `UiKit.FONTS` (`TITLE`, `BOLD`, `BODY`, `REGULAR`), `UiKit.TYPE_SCALE` (`TITLE=20`, `HEADING=16`, `BODY=14`, `CAPTION=12`), and `UiKit.fontSize(base)`.
- `src/client/UiSkin.client.luau`: wired to `UiKit.PALETTE`, `UiKit.FONTS`, and `UiKit.fontSize(TYPE_SCALE.TITLE)` for button text limits, border sheen, and font normalization (`SourceSans` -> `BODY`/`BOLD`).
- Updated `ConvoyUi`, `JobsUi`, `SettingsUi`, `StatsUi`, `AuctionUi`, `TradeUi`, `RollUi`, `DecorUi`, `PartsUi`, `PlotAccessUi`, `RouteUi`, `WinchUi`, `BuildUi`, `HudBar`, `HudDock`, `DailyChip`, `LapTimer`, `DriveHud`, and `init.client.luau` to replace one-off ink/card/row/accent colors and fonts with `UiKit.PALETTE` and `UiKit.FONTS` while keeping behaviour identical.
