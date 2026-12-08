# UPDATE1_SPECS: "Cars are the Trees", build-ready (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md is the source of truth (section 27.2 lists Update 1). SYSTEMS_SPEC sections 37-39 describe
the systems; docs/DESIGN/PHYSICAL_PARTS_TECH.md is the tech design. This doc says what is already built (checked in
code 2026-12-08), what is missing, the order to turn things on, and specs for the smaller Update 1 features.
Same rules as LAUNCH_SPECS (remotes audited, Ledger only, schema bumps with defaults, HANDOFF VERIFIED / NOT verified).

**Update 1 = headline (physical parts, part rarity, wreck classes, Crusher Quarry) + Sell Pad show, crusher
cinematic, daily jobs, leaderboards, rare wreck announcements.** Nothing else (scope rule 27.1).

---

## U0. What exists and what is missing
| System | Code | State | Missing for Update 1 |
|---|---|---|---|
| Part rarity and condition | PartRollService, Config/PartCatalog | built, flag `partRarity` off | pity is per server visit, spec says saved per player (U2) |
| Physical parts | PartWorldService, PartStash, PartVisuals, Sell Pad in Westfield | built, flag `physicalParts` off | lost & found auto-sells at half value (LAUNCH_SPECS L8 changes it); acceptance run (U1) |
| Wreck classes | WreckClassService, Config/WreckClasses | built, flag `wreckClasses` off | the class name on the wreck prompt ("Sedan, 4 steps") |
| Car Crusher | CrushService | built, does nothing without physical parts | shop hides it until the flag (decision 14), cinematic (U4) |
| Crusher Quarry | World/CrusherQuarry, RegionLoot.CrusherQuarry | built, hidden by flag `frontier` | the frontier flag opens ALL unfinished areas at once (U6) |
| Sell Pad tally | PartWorldService (Parts Sell Pad) | adds up the bed | the show (U3) |
| Daily jobs | none (DailyService is the streak only) | not built | all of U5 |
| Leaderboards | none (no OrderedDataStore) | not built | all of U7 |
| Rare wreck announcements | none | not built | U8 (needs the launch "rare wreck glint" first) |

## U1. Turn-on order and tests (do not skip)
1. **TEST place, all three flags on** (`partRarity`, `physicalParts`, `wreckClasses`), `frontier` still off.
2. Run the acceptance from bible decision 7 and SYSTEMS_SPEC 38, and write the results in HANDOFF:
   - a stranger strips, hauls and sells a Sedan in under 4 minutes;
   - no dupes in 30 trials (pick up / drop / load / leave / rejoin / server shutdown in the middle);
   - pay within 20% of the numeric loop on the same run ([Pace] log, 20 minutes each way);
   - 60 fps on a mid phone with 20 loose parts; 30 fps with 8 players each with a full bed;
   - every flag back off: the old loop works and no saved part is lost (parts stay in the stash).
3. **Two-player test** (Gate 4 style): two players strip the same wreck, swap loads, one leaves mid-haul. Nobody gets
   the other's parts; the leaver finds theirs in the stash on rejoin.
4. Only then: publish with the flags on, on the update day. If anything goes wrong live: flags off, publish, and every
   part waits safely in stashes.
Optional early data: `partRarity` alone is pay-neutral (it scales material pay). It may go live in week 2 with a
"Rare find!" toast to start the buzz, if the build lane has time. It is not required.

## U2. Saved pity
- Profile field `rarityPity: { [sourceTier]: number }` (schema bump, default {}). PartRollService reads and writes it
  instead of the per-visit counter.
- Rule (SYSTEMS_SPEC 37): 25 strips without Rare or better raise the Rare chance by half until one drops; then reset.
- **Done when:** 20 strips, rejoin, 5 more strips still triggers the raised odds (DevHook to print the counter).

## U3. Sell Pad show
- Drive onto the pad. A magnet crane arm (prop) swings over the bed and lifts the parts out in groups (max 6 lifts,
  so a big bed still finishes in about 5 s; the rest pop out in a burst).
- Each lift: the parts fly to the scale, the total ticks up with a coin pop, and the part name and rarity flash in
  its rarity colour and icon. Rare or better: a bigger pop and the rarity sting sound.
- End: the big number with "ka-ching", then the FULL LOAD stamp if it applies (LAUNCH_SPECS L2), then the money flies
  to the HUD.
- **The money is decided on the server before the show starts** (PartWorldService already adds it up). The show is
  display only; leaving mid-show changes nothing (already paid).
- Skippable: tap anywhere to jump to the total. Reduced motion: no crane, just the tally list.
- **Done when:** a 12-part bed shows in 5-6 s, skip works, and money arrives once even if the player leaves at once.

## U4. Crusher cinematic
- After the shell is accepted (CrushService), a 3 s camera shot: the camera moves to the side of the press, the
  press slams down twice (thump, dust, camera shake), and the cube rolls out onto the pad with a clank.
- Only for the owner; other players see the press move normally. Skippable by any input; reduced motion: no shake,
  a 1 s version.
- Display only; the cube is created by CrushService exactly as now.

## U5. Daily jobs (Mayor Cho's board)
- **Where:** a board outside the Yard Office (also a "Jobs" tab in the HUD dock).
- **Jobs:** 3 a day per player from the DETAILS_BOOK section 6 pool, plus "Drive 2 miles" (Car Dealership Tycoon
  style, counted by the server from the truck's distance; it pays only the job reward, never per mile). Pick by
  hash(UTC day, user id). Never offer a job the player cannot do at their tier, or a storm job on a dry day.
- **Progress:** counted on the server from events the services already raise (strip, sell, machine batch, contract,
  convoy, tow, rare found, region entered, Stunt Park and Speedway results). New `JobService` listens; no new
  client input except claiming.
- **Claim:** remote `JobAction` {"claim", jobIndex} or {"reroll", jobIndex}. Pay through Ledger kind "daily" times
  the tier scale (x1, x3, x8, x20, x50). One free reroll a day.
- **Save:** `jobs = { day, list = { {id, target, progress, claimed} }, rerolled }` (schema bump). A new UTC day
  replaces unclaimed jobs; unclaimed rewards are NOT lost: a completed but unclaimed job is auto-claimed when the day
  rolls over (pillar: never lose earned rewards).
- **Done when:** three jobs show, progress moves on the right actions, claim pays once, reroll works once, a completed
  job left unclaimed pays at the day change.

## U6. Open the Crusher Quarry (and fix the all-or-nothing frontier)
- Today `frontier` opens every unfinished area at once (MapScreen FRONTIER_* lists, World/Frontier).
- Change: a per-area open list in Config/Regions (`open = true/false` per area: CrusherQuarry, OldSmokey, Dustbowl,
  Bogwater...). World/Frontier and MapScreen read the list. `frontier` stays as a master switch (off = everything in
  the list stays closed).
- Update 1 opens only CrusherQuarry. Old Smokey opens in Update 2, Dustbowl in Season 1 (section 27).
- Map lane signs off that the Quarry is finished (MapAudit clean, MapDrive passes, the drive down is fun).

## U7. Leaderboards
- Boards and prizes: DETAILS_BOOK section 9 (Haul of the Week, Best Lap, Longest Jump, Collector).
- One OrderedDataStore per board per week (`Haul_W<weeknumber>`), so a weekly reset is a new key, never a wipe.
- Write a player's value when it improves, at most once every 2 minutes per player per board; read the top 50 every
  2 minutes per server. Budget check: stay well inside the DataStore request limits with 8 players.
- Values only from the server: kg from the Ledger sell path; lap and jump from server-measured times and positions.
- Physical boards in Town Square (top 10 with avatars) and a Leaderboards tab in the Stats panel (top 50, "you are
  #312", a "this server" view).
- Prizes are cosmetic and given on the first join after the week ends.

## U8. Rare wreck announcements
- Needs the launch rare glint (1 in 40 spawns, ×4 value) first.
- When a rare wreck spawns, every player in the server gets a toast plus a minimap gold dot: "A rare '57 Classic was
  spotted near Pine Ridge!" (region name from Config/Regions).
- Rule: the first player to finish stripping it gets the strip; everyone who did at least one step gets a 15% share
  paid by the game (not taken from the finisher). Stops "I did all the work and someone stole the last step" rage.
- At most one rare announcement per 10 minutes per server so it stays special.

## U9. Telemetry for Update 1
Log `part_spawned` (class, rarity), `rare_found` (rarity, source), `sellpad_sale` (parts, value, fullLoad),
`job_claimed` (id), `stash_full`, `lostfound_added`. Read them in week 1 after the update: rare drop rates match
Config/PartCatalog odds within 10%, and stash_full stays rare (if not, the stash is too small).

## U10. Release day checklist (Update 1)
- [ ] U1 acceptance written in HANDOFF, all green.
- [ ] Flags on in Flags.luau: partRarity, physicalParts, wreckClasses; area list: CrusherQuarry open.
- [ ] Patch notes and a Radio Rosa line ready (LAUNCH_KIT style).
- [ ] Rollback plan tested: flags off returns the old loop and keeps stashes.
- [ ] Watch for 1 hour after publish: save failures, wallet jumps, the Ledger "sell" totals per hour.
