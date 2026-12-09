# Owner setup: the things only Parker can do (planner, 2026-12-09)

Everything here is ready in code; each item just needs a value pasted in, or a decision. Nothing below is done by
the lanes, because it needs your Roblox account, costs Robux, or is your call. Check Creator Hub for current fees:
Roblox changes them, and some items (badges past the free daily amount, creating a group) may cost Robux.

## 1. Badges (Creator Hub > your experience > Associated Items > Badges)
Create these 25 now (all are hooked in the code). Paste each new badge's id into `src/shared/Config/Badges.luau`
next to its key, or send the list of ids to any lane. Until an id is pasted, that badge is simply skipped.

| Key in Badges.luau | Badge name | Description to paste |
|---|---|---|
| welcome | Welcome to Westfield | Rolled into Westfield for the first time. |
| first_paycheck | First Paycheck | Sold your first load of scrap. |
| wheels | Wheels | Got your first truck. |
| tool_time | Tool Time | Bought your first tool. |
| open_for_business | Open for Business | Placed your first machine in your yard. |
| tier_1 | Tier 1 | Reached Tier 1. |
| tier_2 | Tier 2 | Reached Tier 2. |
| tier_3 | Tier 3 | Reached Tier 3. |
| tier_4 | Tier 4 | Reached Tier 4. |
| tier_5 | Tier 5 | Reached Tier 5, the top of the scrap business. |
| tow_pro | Tow Pro | Towed a whole wreck into your Dismantle Bay. |
| night_shift | Night Shift | Stripped a glowing Night Wreck. |
| storm_chaser | Storm Chaser | Stripped a Storm Wreck in the rain. |
| i_believe | I Believe | Found the Ghost Car's wreck. |
| tuned_in | Tuned In | Followed the radio static to the abandoned car. |
| grave_digger | Grave Digger | Dug up the Buried Cadillac. |
| barn_finder | Barn Finder | Found the hidden barn. |
| team_player | Team Player | Finished a convoy contract. |
| week_warrior | Week Warrior | Kept a 7-day daily streak. |
| rush_hour | Rush Hour | Stripped scrap during a Scrap Rush. |
| bookworm | Bookworm | Completed a Codex group. |
| full_load | Full Load | Sold a truck that was 90% full or more. |
| combo_king | Combo King | Hit a x10 strip combo. |
| sky_high | Sky High | Jumped 150 studs at the Stunt Park. |

Later, not yet: lucky_find (Lucky Find), purple_haze (Purple Haze), gold_rush (Gold Rush) with Update 1 rarity, and
last_hauler (Last Hauler) with the Season 2 story. Badge icons: DETAILS_BOOK section 5 style (the art lane can draw
them; you upload them).

## 2. Roblox group (Crew Member plate frame)
Create the game's group, then paste its id (the number in the group's web address) into
`src/shared/Config/Community.luau` as `GROUP_ID`. Members then get a gold frame around their truck's plate. While it
is 0 nobody is checked.

## 3. Codes (Settings > Codes in game)
Ready now, in `src/shared/Config/Codes.luau`:
- **LAUNCH**: unlocks the Launch Silver paint. Ends 2027-06-01.
- **SCRAPPY**: $500. Ends 2027-03-01.
Post them in the group and Discord at launch. To add a code: copy a line, change the name, reward and end date
(Unix time; ask any lane). Rewards stay small (under about 10 minutes of starter income, never power).

## 4. Horn sound
Paste an approved horn sound id into `src/shared/Config/Audio.luau` (`horn = "rbxassetid://..."`). The horn (H key,
controller X, a Horn button on phones) switches on by itself once the id is there. Until then it is hidden.

## 5. Decision: load squat (truck sags with a full bed)
The trucks have no springs, so a real squat means adding suspension to every truck (a physics change that can make
handling worse). **Planner recommendation: skip it for launch**; the full bed already shows (cargo visuals, slower
truck, lower engine note). Say "do the squat" if you want it anyway.

## 6. Studio checks and play tests
HANDOFF lists a NOT verified line for every build. The most useful 45 minutes: docs/TIMED_RUN.md Run A. Then the
release gates in READY_TO_RELEASE.md (a stranger's first 10 minutes, a phone, a controller, two players).

## Decision log
- Load squat: DECIDED, skip for launch (per Parker, following the recommendation). Revisit after launch only if players ask.
