# LAUNCH_SPECS: build-ready specs for the launch "must ship" items (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md is the source of truth. This doc turns the launch "must ship" list (GAME_BIBLE 27.2) into
specs a build lane can pick up without asking. Each spec says what already exists in code (checked 2026-12-08), what
to build, the numbers, the edge cases and the test that proves it is done.

Rules for every spec:
- Every new remote goes through RateLimit and Validate, gets a line in REMOTES.md, and tools/audit_remotes.ps1 must pass.
- Money only moves through Ledger.source / Ledger.sink.
- A new save field means a schema bump in DataService with a default for old profiles (PERSISTENCE_SCHEMA.md).
- Feel-only items run on the client and never change money or saves.
- HANDOFF entry marked VERIFIED (with how) or NOT verified, as always.

Order to build (cheapest wins first): L1 combo, L2 FULL LOAD, L7 next-rung estimate, L9 comfort, L3 truck feel,
L4 settings, L5 minimap, L6 badges, L8 dropped loot.

---

## L1. Strip combo (feel only)
**Exists:** SalvageService fires `DismantleStep` to the acting player on every accepted step
({object, stage, total, loot}). Nothing counts combos.
**Build (client only, new `Combo.client.luau` or inside the client that already handles DismantleStep):**
- Every DismantleStep within 8 s of the previous one adds 1. The counter shows from 2: "x2" ... capped display "x10".
- Label: bold, just above the context prompt, pops in (scale 1.3 → 1 over 0.15 s), colour steps white → yellow (x5)
  → orange (x8) → gold with glow (x10).
- Spark burst size × (1 + 0.08 × combo), the ding pitch × (1 + 0.03 × combo), both capped at x10.
- Idle 8 s: the counter fades out over 0.5 s and resets. Getting into a vehicle does NOT reset it (strip, drive to
  the next wreck within 8 s keeps it; rare, and a nice surprise).
- At x10 the first time in a session: toast "Combo x10! Scrap machine!" once.
- Reduced motion setting (L4): no pop scaling, label only.
**Never:** pays money, saves anything, or shows to other players.
**Done when:** stripping five crates in a row shows x2 to x5 with rising pitch; waiting 9 s resets; reduced motion
removes the pop; no remote added.

## L2. FULL LOAD stamp (+5%)
**Exists:** truck sells go through EconomyService/Ledger; `truckCargo` in the profile holds what is in the bed;
truck capacity is known from Config/Vehicles and TruckFit/Parts (bed parts).
**Build (server):**
- On a truck sale, before paying: fill = cargo weight / truck capacity, computed on the server from `truckCargo`.
- If fill ≥ 0.90: pay +5% of the sale as its own Ledger line (kind "sell", tag "fullLoad") so the breakdown shows it.
- Config: `Pricing.FULL_LOAD_THRESHOLD = 0.9`, `Pricing.FULL_LOAD_BONUS = 0.05`. Applies to truck and trailer loads
  (trailer counts toward capacity when hitched). Never to hand-carried sales.
- Tell the client through the existing sale feedback (Notify/Celebrate) with a `fullLoad = true` flag.
**Client:** a red rubber-stamp "FULL LOAD!" slams onto the sale total (rotate -8°, scale 2 → 1 in 0.12 s, thump
sound), then "+5%" ticks in beside it.
**Edge cases:** selling half the bed then the rest: only a sale that itself is ≥ 90% gets it. Capacity changes from a
bed part are read at sale time.
**Done when:** a 95% full pickup sells for 5% more with the stamp; an 85% load does not; the Ledger shows the line.

## L3. Truck feel (horn, lights, squat, dust, engine note)
**Exists:** DriveHud (speedometer), AudioFx (sounds), VehicleService owns vehicles; LightingService has the time of day.
**Build:**
- **Horn:** H on PC, a Horn button on phones (shown only in the driver's seat), ButtonX on controller. New remote
  `Horn` (no payload). Server: rate limit 1 per 0.6 s, checks the player is the driver, then plays a 3D sound at the
  truck for everyone (range 120 studs). Horn sound comes from the truck's chosen horn (default "Rusty Honk"; more horn
  sounds are cosmetics later).
- **Headlights:** L on PC, ButtonY on controller, a Lights button on phones. Remote `Lights` {on: boolean}; server sets
  attribute `Lights` on the vehicle model; every client turns the truck's SpotLights and lens glow on/off from the
  attribute. Auto: when the server clock goes past dusk (LightingService), all trucks with `LightsAuto ~= false` turn
  on; a manual toggle sets `LightsAuto = false` until the next dusk.
- **Load squat:** server-side in VehicleService: when `truckCargo` changes, lower the rear spring rest length by
  up to 0.4 studs at 100% fill (linear). Visual and very slight handling change only; never touch top speed here (that
  is cargoSlowdown in Config/Parts).
- **Engine note:** client: engine sound PlaybackSpeed × (1 - 0.08 × fill).
- **Dust and splash:** client: rear-wheel ParticleEmitter on when speed > 15 studs/s and the ground material is
  Sand, Ground, Grass or Mud (mud = brown splash). Off at "low graphics" (L4).
**Done when:** others hear your horn and see your lights; lights come on at dusk; a full bed visibly squats; dust shows
on dirt and not on road; the remote audit passes.

## L4. Settings panel
**Exists:** nothing (a "Settings" word appears only in Config/Contracts).
**Build:** new `SettingsUi.client.luau` (gear button in the HUD dock), new remote `Settings` {key, value} and a profile
field `settings` (schema bump, defaults below). Server validates the key against the list and the value type/range.
| Key | Type | Default | Effect |
|---|---|---|---|
| musicVolume | 0-1 | 0.6 | radio/music |
| sfxVolume | 0-1 | 0.8 | strips, sales, horn |
| ambientVolume | 0-1 | 0.6 | wind, birds, machines |
| reducedMotion | bool | false | no camera shake, no pop scaling, fewer particles |
| lowGraphics | bool | false (true by default on phones with < 4 GB, if detectable) | no dust, fewer sparks, shorter draw distance |
| sprintToggle | bool | phones true, PC false | sprint is a toggle not a hold |
| cameraSensitivity | 0.5-2 | 1 | camera turn speed |
| showNameplates | bool | true | other players' names and titles |
| hints | bool | true | first-time tips and Pip's hint lines (never hides the goal line) |
| autoLights | bool | true | L3 auto headlights |
- Applied on join from the profile, so settings follow the player to every device.
- This is the build of SYSTEMS_SPEC section 56. Colour-blind safe rarity (icon and name, not only colour) is always
  on, not a setting. Reduced motion also turns off any flashing.
- Rate limit: 10 changes per 5 s (sliders send on release, not while dragging).
**Done when:** changing a volume persists after rejoin on another device; reduced motion visibly removes shake.

## L5. Minimap
**Exists:** MapScreen.client.luau (full map with named spots and coordinates).
**Build:** a corner minimap that reuses MapScreen's world-to-map maths.
- Top right corner; 170 px circle on PC, 120 px on phones. The UI overhaul (docs/UI_OVERHAUL.md) put money in the
  bottom bar and a status chip stack (Explored, waypoint, convoy) top right: the minimap takes the corner and the
  chip stack sits directly under it, same right edge. North-up (simpler and easier to read than rotating); the player
  arrow rotates. Use the overhaul's dark body and gold edge for the ring.
- Shows: you (arrow), your truck (truck icon, if spawned), the Scrap Dealer, your yard, the current goal (gold star,
  from GuideService), and wrecks within 300 studs (small grey dots; gold dot for a rare wreck, when rare glint ships).
- Update 5 times a second. Max 30 dots.
- Tap or click opens the full map. Hidden while a full-screen panel is open. Always on otherwise (no setting).
**Done when:** the goal star moves as objectives change; the truck icon shows where you left it; 60 fps unaffected.

## L6. Badges (Roblox badges)
**Exists:** Codex and ShowroomService mention badges; no BadgeService calls.
**Build:** new `server/Services/Badges.luau` and `shared/Config/Badges.luau` mapping our ids to Roblox badge ids
(DETAILS_BOOK section 5 is the list). Parker creates the badges in Creator Hub (bible section 20); until an id is
filled in it is 0 and the award is skipped silently.
- `Badges.award(player, id)`: skip if 0 or already awarded this session; pcall BadgeService:AwardBadge; on failure
  retry once after 10 s; log failures (no player message).
- Hooks: first sale and tier reached (ProgressionService), first truck (VehicleService), each region first visit
  (the arrival banner), Codex milestones (CodexService), secrets (Barn, BuriedCadillac, GhostCar, RadioWreck services),
  FULL LOAD first time (L2), combo x10 (needs a server count: SalvageService counts steps within 8 s the same way).
**Done when:** with a test badge id filled in, the first sale awards it once; with id 0 nothing errors.

## L7. Next-rung estimate and pinned goal
**Exists:** Config/NextUpgrade (the ladder list), GuideService and Guide.client.luau (goal line, next-rung bar).
**Build:**
- **Income rate (server):** keep a per-player ring of 30 one-minute buckets of money from sells and contracts only
  (Ledger kinds sell and contract; not daily, codex or events). Rate = sum / minutes played in the window (min 5 min).
- **Estimate:** minutes = (price - coins) / rate. Text: under 1 min "almost there!", under 60 "about 25 min",
  otherwise "about 3 h" (round to 0.5 h). Rate under 1 per minute or under 5 minutes of data: show no estimate.
- Sent with the existing guide state, at most once every 10 s.
- **Pin:** a pin icon on every shop item and the next-rung bar. New remote `PinGoal` {itemId | nil}; server checks the
  item exists in Shops and is not owned; saved as `pinnedGoal` (schema bump). The HUD shows the pinned item instead of
  the default next rung; buying it clears the pin and plays the normal purchase celebration plus "Goal reached!".
**Done when:** after 10 minutes of selling, the bar shows a sensible estimate; pinning the Flatbed shows it on the HUD
after rejoin; buying it clears the pin.

## L8. Dropped loot is never lost
**Exists:** PartStash with `stash`, `lostFound` ("after LOST_SECONDS it is sold at half value, never silently
deleted") and `worldParts` (put away on the next visit). This matters from Update 1 (physical parts); at launch only
cargo totals exist.
**Rule change (bible decision 3, pillar "never lose progress"):** lost & found must not auto-sell at half value.
- Item that bounces out of a bed: stays where it fell with an owner tag and a soft glow for 5 minutes; anyone touching
  it sends it back to the owner's bed if there is room, otherwise to the owner's stash. After 5 minutes it goes to the
  stash by itself.
- Stash full: it goes to lost & found, which has no time limit. The Yard Office shows "Lost & Found: 6 items" with
  Take / Sell (full value) buttons.
- Truck falls out of the world: it respawns at the Starter Garage with `truckCargo` intact (cargo is in the profile
  already; check that the despawn path does not clear it).
**Done when:** in the TEST place, knocking parts out of the bed and driving away puts them in the stash after 5
minutes; lost & found items are still there after 48 hours; a void fall keeps the cargo.

## L9. Comfort gaps (bible decision 13)
**Exists:** `VehicleService.teleport(player, cf)` (moves the truck and its trailer safely; the comment says it is
meant for garage recall). No flip prompt, no recall button, no away panel.
- **Flip upright:** when your truck's up-vector is more than 60° from vertical for 2 s and its speed is under 3
  studs/s, a prompt "Flip upright" (hold 1 s) shows on the truck and a Flip button on phones. New remote `FlipTruck`;
  server checks ownership, the tilt and a 10 s cooldown, then teleports it upright 2 studs higher at the same spot.
- **Bring my truck:** HUD button (truck icon) and B on PC. New remote `RecallTruck`. Server: 45 s cooldown; refuse
  during a time trial or a Stunt Park/Speedway timed run; find the nearest road point (Config/Roads) within 60 studs of
  the player, else 10 studs behind the player on open ground; teleport the truck there facing the player's look
  direction. No truck spawned: spawn the selected owned truck there. Cargo stays.
  Toast: "Your truck is here." / "Truck on the way in 32 s" on cooldown.
- **While you were away:** on join, if anything happened, a panel lists it: machine jobs finished (pendingJobs that
  completed), convoy credit paid (stats.convoyPending), daily reward ready, streak kept, lost & found items. Each line
  has a "Go" button that sets the guide to that place. Closes with one tap; never shows an empty panel.
**Done when:** a truck on its side can be flipped in 1 s; recall works from Pine Ridge with cargo kept and refuses
during a timed run; rejoining after a machine finished shows the panel once.

## L10. Juice pack leftovers (bible decision 6): region arrival banner, Stunt Park best jump, Speedway lap timer
**Exists:** Speedway and StuntPark are built as places; no arrival banner, lap or jump code found (2026-12-08). Coin
burst on sale: check Celebrate/AudioFx; if a sale already has a burst and sound, (a) is done.
- **Region arrival banner:** the server already knows regions (Config/Regions). The first time a player enters a
  region: a wide banner slides in for 2.5 s with the region name, a one-line tagline (DETAILS_BOOK section 12) and a
  sound sting; saved in discoveries `visited_<region>`. Later visits: a small name toast only. Feeds the region badges
  (L6) and the beacon unlock later.
- **Timing core (new CheckpointService, reused by time trials in Update 2.5):** a route is an ordered list of
  checkpoint boxes in Config/TimeTrials. The server checks the player's vehicle position against the next box on
  Heartbeat (never trusts the client). Start box starts the timer, finish box stops it; a missed checkpoint shows
  "Missed a checkpoint" and the run does not count. The client only shows the timer.
- **Speedway lap:** a one-lap route; HUD shows the lap time and your best (saved `bestLaps[route]`).
- **Stunt Park best jump:** for each ramp, the server records the truck's take-off point (last ramp contact) and
  landing point (first ground contact after 0.3 s in the air); distance = flat distance between them. Shown as
  "42 m!" over the truck; best saved `bestJumps[ramp]`. Personal bests feed the "Personal bests" panel.
- None of these pays money (decision 6).
**Done when:** entering Pine Ridge the first time shows the banner once; a lap with a skipped checkpoint does not
count; a jump shows a sensible distance and the best survives a rejoin.

---

## L11. Objective chain: the exact new order (bible decision 12, DETAILS_BOOK section 1)
**Exists (Config/Objectives, 2026-12-08):** salvage, sell, buy_machine, place_machine, process, get_pickup, haul,
buy_trailer, buy_press, reach_tier1, buy_big_truck, first_contract, buy_tool. The pickup comes 6th and the first tool
comes last, so the first purchase is the $400 conveyor (target: first purchase under 8 minutes, and the torch is the
cheap, felt one).
**New order** (keep existing ids so saved `tutorial.done` stays valid; three new ids; texts match the script):
| # | id | Text | Reward |
|---|---|---|---|
| 1 | salvage | Hold E on a crate to strip it | 25 |
| 2 | strip_more (new) | Strip two more things | 25 |
| 3 | sell | Sell your scrap at the Scrap Dealer | 75 |
| 4 | get_pickup | Get your free pickup at the Starter Garage | 0 |
| 5 | haul | Drive to a Car Wreck and strip it into your truck | 150 |
| 6 | sell_load (new) | Sell your load at the Scrap Dealer | 50 |
| 7 | buy_tool | Buy a Cutting Torch at Miller's Hardware ($150) | 50 |
| 8 | use_torch (new) | Strip something with your torch | 25 |
| 9 | buy_machine | Buy a Sorting Conveyor at Ironworks Equipment ($400) | 0 |
| 10 | place_machine | Place it in your yard (Yard, then Place) | 50 |
| 11 | process | Run 10 Mixed Scrap through it | 50 |
| 12 | reach_tier1 | Earn $1,500 in sales to reach Tier 1 | 100 |
| 13 | first_contract | Deliver a contract from the Contract Board | 100 |
| 14 | buy_trailer | Buy a Utility Trailer at County Trailer Sales | 75 |
| 15 | buy_press | Buy a Metal Press at Ironworks Equipment | 100 |
| 16 | buy_big_truck | Buy a bigger truck at Westfield Motors | 200 |
- Old profiles: an objective already done stays done; a player part-way through jumps to the first not-done id in
  the new order (no repeats, no missed rewards).
- buy_tool counts the Cutting Torch only (the text names it); any later tool still counts if the torch was skipped.
- Pip's lines per step: DETAILS_BOOK section 1. After #16 the goal line follows Config/NextUpgrade (unchanged).
**Done when:** a fresh profile meets the pickup inside 3 minutes and buys the torch as its first purchase (stranger
test, Gate 2); an old profile with 5 done objectives continues without repeating any.

## Also small and already decided (PLANNER priority 3)
- Objective order: see L11 for the exact table.
- Daily streak pauses instead of restarting (DailyService, bible decision 11).
- Hide Crusher / Shredder / Restoration Bench in the shop until their flags are on (decision 14; ShredService already
  hides the Shredder, check the other two).
