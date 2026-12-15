# UPDATE2_SPECS: "Build and Restore", build-ready (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md is the source of truth (section 27.2: Update 2 = hands-on restoration and First Start,
building pieces and Yard Builder, plot access lists, Old Smokey, Completion %). Bible 24.2 and 23.5 are the design;
SYSTEMS_SPEC 41, 42 and 46 describe the old versions. Code checked 2026-12-08. Same rules as LAUNCH_SPECS.
Update 2 needs Update 1 live (physical parts on), because restoring and the part-holding pieces use real parts.

---

## R0. What exists and what is missing
| System | Code | Built | Missing |
|---|---|---|---|
| Restoration | RestoreService, Config/Restore (NEEDS per class, 5 timed steps of 10 s, stars, PRICE_MULT 2.2) | frame + parts go in at the start, timed steps, Showroom buys the car, cancel returns parts | hands-on bolting (R1), visual stages, First Start (R2), keeping and driving the car, Restore Hall (R3) |
| Building | BuildService, Config/Build, BuildUi (wall, corner, floor, roof, fence, ramp, window, door, garage door; PC, touch and gamepad controls) | owner places and removes, full refund, part-holding pieces | Yard Builder blocks (B1), lamp, sign, display shelf, paint, rust tint (B2), likes (B3), a piece cap (B4) |
| Plot access | PermissionService, PlotAccessUi | trusted and blocked lists; trusted can drive your truck | trusted friends bolting parts (A1) |
| Old Smokey | World/OldSmokey | built, hidden by `frontier` | open it with the per-area list (UPDATE1_SPECS U6) |
| Completion % | StatsUi (titles and stats) | stats panel exists | the % and its title (C1) |

## R1. Hands-on restoration (replaces the timed steps)
**Flow**
1. Place a frame (van, pickup or classic frame, Config/Restore.FRAMES) on the bench: carry it there and hold E.
   The class is the first one in Restore.ORDER whose parts the player could ever fit (as today), but the player can
   also pick the class from a small list on the bench.
2. The bench shows a **ghost outline** for every slot in Restore.NEEDS[class] (a door ×2 shows two outlines). Each
   outline shows the part name and a tick when filled.
3. Carry a matching part to its outline and hold E for 2 s (wrench sound, sparks). Server checks: the part id
   matches the slot, condition ≥ Restore.MIN_CONDITION, the player is the owner (or trusted, A1), within 8 studs,
   and the slot is still empty. The part leaves the world records and goes into `data.restore.fitted[slotKey]`.
4. Any order. No timer and no "stay by the bench" rule any more (STEP_SECONDS is retired; the 2 s hold replaces it).
5. Cancel (hold on the bench, confirm): every fitted part and the frame go to the Parts Stash (as today).

**Save change** (schema bump with migration)
- New: `restore = { class, frame: PartEntry, fitted: { [slotKey]: PartEntry }, painted: string? }`.
- Old jobs (`{ class, step, parts }`) migrate: all `parts` become fitted slots by matching ids. Nothing is lost.

**Visual stages** (client, from the count of fitted slots)
| Fitted | Look |
|---|---|
| 0 | rusty bare frame on stands |
| wheels in | rolling chassis, the stands drop away |
| half the slots | body with mismatched panels (each part keeps the colour of the wreck it came from) |
| all | complete car, still mismatched, the "Start her up" prompt appears |
Each fitted part is shown with its rarity glow for 3 s, then normal.
**Done when:** a Sedan is restored in any order; a Rusty part is refused with "Needs at least a Worn part"; leaving
mid-job and rejoining shows the same fitted parts; cancel returns everything to the stash.

## R2. First Start
- All slots fitted: the bench offers **Paint** (any paint the player owns, free, optional) and **Start her up**.
- Start: the player sits in the car; 3 s cinematic: key turn, two coughs with black smoke, then the roar, headlights
  flash, confetti, Pip: "She LIVES!" Stars (1-5, Config/Restore as today) rise over the car.
- Server: on Start, compute stars and value once, create the car record (R3), clear `data.restore`, badge
  "First Start" (first time), Codex entry for the class and star count.
- Reduced motion: no shake, a short version. Skippable after the first time.

## R3. Keeping, driving and selling restored cars
- New profile list `cars = { { id, class, stars, paint, parts: { PartEntry } } }` (schema bump). Max 20.
- **Drive it:** the Starter Garage lists restored cars beside trucks. A restored car drives like the class's road
  car (light, quick, good grip) with **no bed**: it cannot haul or tow. It is a show-off car and a fast way across the
  map. (Sidegrade, never power.)
- **Sell it:** Westfield Motors / the Showroom buys it for the Config/Restore value (unchanged formula). A sold car
  is gone; confirm first ("Sell your 4-star Classic for $48,200? This can't be undone.").
- **Restore Hall:** the yard shows up to 4 restored cars on display pads (from the cars list, the player picks).
  Visitors see them with stars and the open-hood engine (bible 24.2).
- **Auction** stays off (flag auction); restored cars become tradeable only when it turns on.

## A1. Trusted friends can bolt parts
- A trusted player (PermissionService list) may bolt a part onto the owner's bench. The part must belong to the
  owner (from the owner's bed, pile or stash, carried by the friend). The friend's own parts are refused, so nobody
  loses parts by mistake.
- Toast for the owner: "Sam bolted on your Sedan Engine."
- Nothing else changes for trusted players in Update 2 (machines, bay, tow hook stay owner only).

## B1. Yard Builder blocks (build with what you scrapped, bible 23.5)
New pieces in Config/Build, each costs materials or cubes the player keeps instead of selling:
| Piece | Cost | Notes |
|---|---|---|
| Cube Block | 1 crushed cube (any class) | stacks like a brick; its colour and texture come from the cube's class |
| Tire Stack | 1 wheel set part | 3 tires high; paintable |
| Steel Beam | 1 SteelBundle | long piece, for frames, towers, arches |
| Sheet Wall | 2 SteelSheet | like Wall, rusty corrugated look |
| Arch | 2 SteelBundle | gate or bridge |
| Stairs | 2 SteelSheet | up to the next level |
- Removing gives the cost back (as now), so building never wastes anything.
- Place with the existing BuildUi (pages of pieces; a third page "Scrap").

## B2. Missing pieces from BuildService's NOT-built list
- **Lamp:** 1 copper wire + 1 glass part; lights up at night.
- **Sign:** a board with up to 20 characters. The text goes through TextService filtering on the server for every
  viewer; filtered text shows as ####. Remote `BuildAction` {"sign", pieceId, text}, rate limited 1 per 5 s.
- **Display shelf:** holds one part to show (the part is kept in pieceParts and returned when removed).
- **Paint:** any piece can take any owned paint (Config/Paint); `pieces` grows from a number to {code, paint}
  (schema bump; old numbers become {code, paint = nil}).
- **Rust tint:** a free finish option, "Rusty", on any piece.
- **Workshop station:** dropped from Update 2 (no job yet). Parked in DETAILS_BOOK section 18.

## B3. Yard likes
- On a visited yard, a "Like this yard" button (VisitService prompt). One like per visitor per yard per UTC day.
  Never on your own yard.
- Saved: `yardLikes` (total, schema bump). Shown on the yard sign and the Stats panel.
- Leaderboard "Top Yards" (likes this week), same OrderedDataStore pattern as UPDATE1_SPECS U7.
- Badges at 10, 100, 1,000 likes.

## B4. Limits (performance, bible 26.3)
- 300 pieces per yard. The counter shows in build mode ("212 / 300").
- Lamps: max 20 lights per yard (lights are expensive on phones).
- Test: 8 yards at 300 pieces each in one server holds 30 fps on the mid phone; if not, lower the cap before release.

## C1. Completion %
- Stats panel line: "Completion 37%" with a breakdown (Codex, Restore Hall, Secrets, later Time trials and Hubcaps).
- % = (things done) / (things that exist now) across the bible 25.5 list, excluding Legacy stars and badges.
  New content lowers it a little; that is fine and makes updates feel like more to do.
- 100%: title "The Whole Yard" (TitleService), kept forever even when new content drops the %.

## Q1. Story quests ship in this update
The quest system (dialogue panel, quest state, the four step kinds) and the quests GusWeights, PeteHeatTest,
PeteSlag (Ledger page 2) and HollisHeavy (Ledger page 1) ship with Update 2. Full spec: SEASON1_SPECS.md section Q.

## O1. Old Smokey opens
- Per-area open list from UPDATE1_SPECS U6: set OldSmokey open. Map lane signs off (MapAudit, MapDrive, toll bridge
  works). Tier gate as in bible section 3 (tier 3 content; the road can be driven earlier, the toll bridge asks for
  tier 3).

## R9. Turn-on order, tests, release
1. TEST place with Update 1 flags on, plus `restore`, `building`, `plotAccess`, and OldSmokey open.
2. Tests (write results in HANDOFF):
   - restore a car of each class in random order; cancel one halfway; leave mid-job; migration of an old-format job;
   - First Start once per car; the car record appears; drive it; it cannot haul; sell it with the confirm;
   - build 300 pieces, remove all, get every material back; sign text filtered for another player; likes once a day;
   - trusted friend bolts the owner's part; an untrusted player and the friend's own part are refused;
   - all flags off: saved cars, pieces and restore jobs stay saved and come back when the flags return.
3. Release checklist: as UPDATE1_SPECS U10, plus patch notes showing a First Start clip.

---

## X. Builder addendum: numbers, edges and Config tables (claude C9, 2026-12-15)
Fills what a builder would otherwise have to ask. Values marked (existing) are in code today; all others are proposed and live in Config so they can be tuned.

### X1. Config additions
| Config | Key | Value | Why |
|---|---|---|---|
| Restore | `FIT_HOLD_SECONDS` | 2 | R1 hold-to-fit; replaces STEP_SECONDS (10, existing, kept unused until removed) |
| Restore | `FIT_RANGE` | 8 studs | R1 server range check |
| Restore | `MIN_CONDITION` | 2 Worn (existing) | refuse Rusty |
| Restore | `MAX_CARS` | 20 | R3 list cap |
| Restore | `HALL_SLOTS` | 4 | R3 display pads |
| Restore | `PRICE_MULT` | 2.2 (existing) | sale value unchanged |
| Restore | `SELL_CONFIRM_ABOVE` | 0 (always confirm) | R3 sale cannot be undone |
| Build | `MAX_PIECES` | 300 | B4 |
| Build | `MAX_LIGHTS` | 20 | B4 |
| Build | `SIGN_MAX_CHARS` | 20 | B2 |
| Build | `SIGN_COOLDOWN` | 5 s per player | B2 |
| Social | `LIKE_PER_VISITOR_PER_DAY` | 1 | B3 |
| Social | `LIKE_BADGES` | 10, 100, 1000 | B3 |
| Completion | `TITLE_AT` | 100 percent | C1 |

### X2. Edge cases (the server decides every one)
| Case | Rule |
|---|---|
| Two players fit the same slot in the same frame | The first request that finds the slot empty wins; the second is refused and its part stays in the player's hands. Slot check and move are in one step with no yield between. |
| Part is fitted and the owner leaves | The job is in `data.restore`, saved with the profile; the part is no longer in the world records, so it cannot be picked up twice. |
| Frame placed while a job exists | Refused, "Finish or cancel your current restoration". One job per player. |
| Fitting a part for a slot of the wrong class | Refused with the slot name; the part is untouched. |
| Part is in someone else's bed or pile | Refused; only the owner's parts, or the owner's parts carried by a trusted friend (A1). |
| Friend is removed from trusted while holding the owner's part | The fit request is refused at the moment of the request; nothing is moved. |
| Cancel with a full stash | Parts that do not fit stay on the bench, shown as "Stash full: make room" and the cancel is rejected without losing any part. |
| Start her up with a missing slot | Refused; the button is only shown when every NEEDS slot is filled and re-checked on the server. |
| First Start fires twice (double click or lag) | The first clears `data.restore` and creates one car record; the second finds no job and does nothing. One car, one badge, one Codex entry. |
| 21st restored car | Start is refused with "Garage full: sell a car first" before the job is cleared. |
| Selling a car that is also displayed in the Restore Hall | The sale removes it from the hall list in the same step. |
| Sale amount | Recomputed on the server from the stored parts; the client sends only the car id. Paid with Ledger.source kind `restore`; a failed payment leaves the car in place. |
| Old-format job migration | `step` is ignored; every id in `parts` is matched to the first empty slot with that id; extras go to the stash. Run twice gives the same result (idempotent). |
| Sign text | Filtered on the server for each viewer; empty text or over 20 characters is refused; the remote is rate limited 1 per 5 s (RateLimit entry `BuildAction` already exists). |
| Like spam or own yard | Refused on the server by key `visitorId:yardOwnerId:utcDate`; the total only grows when the key is new. |
| 301st piece or 21st lamp | Refused with the counter message; no materials taken. |
| Removing a piece that holds a part | The part returns to the owner's stash first; if the stash is full the removal is refused. |

### X3. Save schema versions
Bump `schemaVersion` once for Update 2 with these migrations, each with a test in `tests/test_game_data.luau`:
1. `restore`: old `{ class, step, parts }` to `{ class, frame, fitted, painted }`.
2. `cars`: new list, default `{}`.
3. `pieces`: numbers to `{ code, paint }`.
4. `yardLikes`: default 0.
Rule: a migration never deletes data it does not understand; unknown fields are kept.

### X4. Test list additions (for R9)
- Two fit requests for one slot: exactly one succeeds.
- First Start twice: one car.
- Cancel with full stash: nothing lost.
- 20 cars then a 21st job completes: refused, job intact.
- Migration run twice: same result.
- Sale of a displayed car: hall list updated, money paid once.

### X5. Open questions for the owner
1. Should a restored car be allowed on the toll bridge (tier 3)? Proposed: yes, it is only a car.
2. Should the Restore Hall pads be visible to all visitors or only trusted players? Proposed: all visitors, as in R3.
