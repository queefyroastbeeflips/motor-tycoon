# Motor Tycoon QA checklist (planner, 2026-12-02)

**2026-12-22 15:49 UTC scheduled Studio QA:** Fresh-profile spawn, DevQA (17/17) and MapAudit (572/572) verified. Startup sound asset types failed. The five queued gameplay checks remain untested; private published persistence remains blocked. See `docs/tickets/studio/LATEST.md`.

**Studio QA, 2026-12-22 12:50 UTC:** DevQA passed 17/17 in Studio Play on gameplay revision `8ef2c34`. First sale, first purchase, paint selection, adjacency, and weekly earnings refresh remain unverified end to end. See `docs/tickets/studio/LATEST.md`.

**Studio QA, 2026-12-15:** Daily Streak day-3/day-7 HUD and toast plus the gold pickup plate verified; garage application and clean Output not confirmed. X1 spawn, marker totals and quarry center support verified; full launch-region drive remains open. Checks 51–54 remain open (client viewport `1×1`); convoy receipt and jobs board were absent from the loaded snapshot. G5 local sheets opened; visual acceptance remains open. See `HANDOFF.md` for evidence.

Everything the build lane marked "NOT verified" in HANDOFF.md, turned into steps you can follow. Tick a box, write what
you saw, and tell the planner chat (or put it in docs/QA_RESULTS.md). One failed box becomes a fix in the build queue.

How to read it: [S] solo in Studio, [P] needs the private published test place (docs/LAUNCH.md Phase 1, never the live
game), [2] needs two players, [M] phone or controller, [EYE] a look-and-feel check no script can do.
Prompt keys: hold E is the main action, F, G, H, R, T, V are the extra prompts. If a prompt does nothing, say which and where
you stood. "Nothing happens" near big shop blocks is a known risk (the +6 distance slack may be too tight).

Rules while testing: never publish the real game, never press Ctrl+S in a fresh place, test money only in Studio.

## Session 1: solo in Studio (about 40 minutes)  [S]
Start fresh. Walk, do not use dev hooks unless a step says so.
1. [ ] Tutorial goals 3 to 7 complete in order by playing normally. Note any goal that never completes. [S]
2. [ ] Hold E on a Metal Crate, Appliance, Electrical Cabinet: strip steps run, loot goes to you, prompt returns after respawn.
3. [ ] Drive the starter pickup empty, then fully loaded. Is the loaded truck clearly slower? Does the day/night look right? [EYE]
4. [ ] Buy the Heavy Pickup at Westfield Motors by hand (needs tier 1). Prompt appears, price right, truck at the garage is green with CargoCapacity 800.
5. [ ] Buy a Tow Truck, Flatbed, Mud Crawler (use DevGrant for money and tier). Garage F "Swap truck" cycles them. Each drives. Note speed feel and how each body looks. [EYE]
6. [ ] Mud: drive across South Pond, West Bog and Far Wallow with the pickup and with the Mud Crawler. Pickup slows a lot, crawler barely. HUD mud indicator shows. Report the unidentified obstacle near (45, 49) if you hit it.
7. [ ] Shop panel: prices read correctly after you buy and pick up machines (price scaling). List overflow scrolls when many items exist.
8. [ ] Place a Sorting Conveyor and a Metal Press, feed them. Lamp and fan return to idle after the job ends. Two machines of the same type: do both show busy? (known quirk)
9. [ ] Chain a Press next to a Smelter-type neighbour: arrow look and direction. Chain three in a row.
10. [ ] Expand the yard with F. Machines, ghost bounds and the pad all still fit. Pad edge against the neighbouring slot, any overlap?
11. [ ] Contract Board: panel opens by the real prompt, a contract fills, Deliver goes green when you can, delivery replaces the contract with a new one.
12. [ ] Salvage a Car Wreck with the Cutting Torch and without. Fewer steps with the torch. Hand Cart carries 100.
13. [ ] Codex: open it, check every group row and the new rare rows. Sell a rare item (Chrome Trim) by the generic path: does it pay its value?
14. [ ] Garage G: change paint (all 9) and plate text. Plate with 11+ characters is cut to 10. Plate readable on the truck. Trailer is not painted (known).
15. [ ] Weather: wait or force Rain and Storm. Rain particles visible enough? Toast text on change. [EYE]
16. [ ] Night: wait for 20:00 game time (24 minute day). Night Wrecks spawn on their own. Dismantle one in the dark on foot, is the UI readable? Two wrecks do not overlap a daytime wreck.
17. [ ] Mutations: find a Sun-Bleached, Chrome-Plated, Flood-Soaked (Rain), Frosted (Storm). Particles and skins look right. Loot is higher by the stated factor.
18. [ ] Sinister: use the dev hook if natural spawns are too rare. First pays $1500, second $300, fourth in a day pays 0 with the daily-limit toast.
19. [ ] Scrap Rush: force the Saturday slot. HUD RUSH timer shows, rush rare rate looks higher, Rush Orange refuses before claiming.
20. [ ] Buried Cadillac and Metal Detector: buy it, find a signal, hold E to dig.
21. [ ] Radio static (Tune prompt) and the Ghost Car: toast length fits, the car follows at night on foot, Spectral Chrome sells for 0 (known).
22. [ ] Barn: E and F prompts by hand, barn is clear of yards and mud by eye, display survives the pickup.
23. [ ] Bundles: crate appears from the press. Hold E to carry (speed drops, jump off), E to drop, load into the truck bed while carrying. Bump a loose crate with the truck: it settles and is not launched.
24. [ ] Tow: R on a Car Wreck with a Tow Truck. Wreck follows, truck slows. R to unhook. Back into your Dismantle Bay: it strips with the +25 percent. Steer in by hand (drifts about 17 studs over 190). Then try hooking and driving 600+ studs: does the wreck stay attached? (streaming check)
25. [ ] Repair: crash into a wall at full speed on a real client. Health drops, HUD bar turns yellow then red with the damaged text. G at the garage repairs. Starter pickup repair is free. Partial repair when money is short.
26. [ ] Daily chip appears on join with the day. Daily Teal shows in the Paint panel after day 3. Gold plate after day 7 (use the dev offset hook).
27. [ ] Titles and stats panel: open, select a title, tag appears over your head, tag does not flicker badly when it rebuilds each minute.
28. [ ] Bulletin board H prompt: board face reads from the Contract Board, font fits, nothing overlaps the board on the map.
29. [ ] Visit prompts (V and T): three stacked prompts do not overlap on screen (offsets 70/140/210).
30. [ ] Showroom/Trophy wall and decor panel: mounts look right up close (only tail fins seen so far), Tow Truck beacon placement, lamps light at night.
31. [ ] Run every prompt once and watch the Output window for rate-limit drops or errors. Any prompt that does nothing after the E2 wrapper? Write it down.

## Session 2: private published test place, one player  [P]
(First create the private "Motor Tycoon TEST" experience, enable Studio API services. See docs/LAUNCH.md Phase 1. Studio uses
the _TEST store, so a published place opened in Studio with API access never touches live saves.)
32. [ ] Leave and rejoin: money, owned vehicles and tools, paint, plate, codex, yard layout, placed machines (they should rebuild), trophy and decor, titles, daily streak, vehicle health (hp keys) all persist.
33. [ ] Tutorial: tutorial.done persists, goals do not replay.
34. [ ] Old save from before schema v4 loads (use a copy of an early save if you have one).
35. [ ] A real leave and a real server shutdown: stop the server from the dashboard, rejoin, nothing lost (BindToClose).
36. [ ] Deliberately rejoin fast (leave, rejoin inside 10 seconds). Expect the "Loading your save" wait if the lock retry exists; never an empty profile.
37. [ ] Analytics: with API access, the economy and funnel events show in the Creator Dashboard after a few minutes. Funnel steps 1 to 5 fire in order.
38. [ ] Chain job survives a rejoin (job saved with machineUid, finishes when you return).
39. [ ] Natural rates, sampled: do 100 dismantles and count rare drops, Sinister, mutations. Compare to the targets in HANDOFF. Use real play, not dev rolls.
40. [ ] Weather cycle over 30 minutes: odds near 70/25/5, cycle 6 to 10 minutes.
41. [ ] Rush at the real Saturday slot (2 pm US Central, 20:00 UTC) if you can be there. Write down what time the event actually started.

## Session 3: two players  [2]  (you plus a friend or a second client)
42. [ ] Two players get different yard slots. Leaving releases the slot. Other players cannot enter your yard or use your machines.
43. [ ] Convoy contract: both contribute, shares sum to the reward (700 and 350 style split), board text updates, the completion toast shows. A contributor who leaves before the end is skipped without errors.
44. [ ] Crate by hand: the other player sees your crate welded in front of you, and cannot pick it up.
45. [ ] Tow: second player cannot hook your wreck or strip a wreck in your bay. Leaving while towing returns the wreck home. Hooking the same wreck at the same time is refused for one of you.
46. [ ] Contract scaling for two players, three players.
47. [ ] Titles: your tag is visible to the other player and fades at the set distance.
48. [ ] Visit a friend's yard (V): teleport lands outside the pad and not inside scenery, guests see the Showroom shelves, cannot touch machines, owner toggle refuses visits.
49. [ ] Sinister, Night Wrecks and events are shared by both and the second player sees the same wreck state.
50. [ ] Server hop: two different servers, same account, the lock holds. A save from one server cannot overwrite the other.

## Session 4: phone and controller  [M]
51. [ ] Every panel (shop, codex, stats, paint, decor, board, contracts) fits a small phone screen. Note any cut off buttons. The decor panel (540 x 470) is the likely trouble.
52. [ ] Touch controls: the ghost placement for machines works with a finger. The three stacked prompts are reachable.
53. [ ] Controller: open and close each panel, select, buy.
54. [ ] Frame rate stays playable on a low-end device or the mobile emulator (target 30+ fps) in the busiest spot (yard with machines, Pine Ridge forest).

## planner-dev batch (run in the TEST place before merging)

55. [ ] Start a job on a placed machine, press it again: "Still working" and no material is taken. It works again after it finishes.
56. [ ] A three-machine chain still runs through on one batch of scrap.
57. [ ] Load the pickup, wait 70 s, stop the server without leaving cleanly: after rejoin the load is on the next truck, once.
58. [ ] [2] Both add to a convoy, one leaves, rejoins: gets "Convoy share from last visit" once.
59. [ ] [2] With `friendsBonus` on, two friends sell for 5% more. With it off, prices are unchanged.
60. [ ] Fill the truck, then "Unload": only your carry limit comes off, the rest stays and the crates still show.
61. [ ] Park by the dealer, "Sell all": hands and truck are both paid. Park far away: only hands are paid.
62. [ ] With empty hands and a loaded truck parked close: a machine runs, a contract delivers, the convoy takes it.
63. [ ] Leave with a loaded truck, rejoin, get the truck: same load, nothing in your hands. Same after the garage respawn.

64. [ ] HUD: walk to and from a loaded truck; "in reach" appears and disappears, and fits on a phone screen.
65. [ ] Leave 6+ bundle crates unclaimed with a small carry limit: hands stop at the limit, the rest is on the truck.

66. [ ] With both parts flags on, buy a Shredder, place it, drop two Common parts beside it, hold R: they vanish, a timer
    shows, and the materials arrive when it ends. With the flags off the shop does not list it and it has no E prompt.
67. [ ] Put a Rare or better part beside it: the first press only warns, a second press within 6 seconds shreds.
68. [ ] Start a batch, leave, rejoin after it should be done: the materials arrive once.

69. [ ] Sit in your truck beside the Yard Office and use "Go to my yard" and "Visit a yard": both say to get out of your
    seat, and nothing moves. On foot both work.

70. [ ] Flag sprint on: hold Shift and move, you run faster and the bar drains; empty means walking until it refills a bit.
71. [ ] While running, pick up a crate, then a part, then drop each: speed always returns to the normal walk, never faster.
72. [ ] Phone: RUN toggles, does not cover the jump button or anything else, and is gone with the flag off.

73. [ ] With parts on, buy a Car Crusher, strip a wreck: a see-through shell stays. Hook it with the Tow Truck and back
    onto your pad, hold E: a press comes down, the shell disappears at once and a cube appears.
74. [ ] Park a wreck with parts still on it over the Crusher and press E: "Strip it first."
75. [ ] Strip a wreck and leave the shell: after the normal respawn time it is a whole wreck again, at its own spot.

76. [ ] Two players, flag plotAccess on: Block the other player; they are put out of your yard within a second, in a
    truck too, and cannot get back in or "Visit" it. Undo; they can walk in again.
77. [ ] Trust them: they can drive your truck. Remove trust while they sit: they are put out. A visitor cannot sit.
78. [ ] Rejoin: both lists are still there. The panel and its prompt fit on a phone.

79. [ ] Loose parts lying by the Shredder: "Pick up" (E) and "Shred parts" (R) both show from any side.
80. [ ] Run a conveyor job big enough to pass your carry limit: hands stop at the limit, the rest shows on the truck, a
    chained press still starts.

81. [ ] Flags partRarity, physicalParts, recipes on. At the Starter Garage press "Truck parts": two upgrades from parts
    show on top. With 6 Steel Bundles and your truck parked there with 2 doors, build Bigger Bed: doors and bundles go
    once, the truck's capacity rises by a quarter, and it is still there after you swap trucks and rejoin.
82. [ ] Tier 2, 6,000 coins, one engine made Rare (DevParts "rare"): build the Apex Engine, it is fitted, the engine
    is gone. Without the engine or the money nothing is taken. The panel fits a phone.

83. [ ] Flag building on, 20 Steel Sheet, 2 bundles and 8 scrap with you. A Build button shows beside Yard. Place a
    wall, corner, floor, roof and fence; the materials go down each time. A red ghost cannot be placed, and neither can
    anything through a machine. A machine cannot be put through a wall.
84. [ ] Remove mode: the piece under the pointer turns red; taking it down returns its materials. With hands full and
    no truck near, it stays. Rejoin: your pieces are back. Flag off: pieces and the button are gone, and come back when
    it is on again.
85. [ ] On a phone: Build, tap to aim, Place, Turn, Level, Remove, Done all work and nothing covers them. A yard with
    400 pieces (DevBuild "fill") appears within 3 seconds of joining on a mid phone.

86. [ ] Flags building, partRarity, physicalParts on. "More" shows Ramp, Window, Door, Garage. A ramp can be driven
    and walked up, and rises the way you turned it. Window, Door and Garage need car glass, a car door, a car hood
    with you; without one nothing is taken.
87. [ ] Open and close a door and a garage door; you can walk and drive through when open. Take each down: the part is
    in the Parts Stash. Rejoin first once: it is still in the piece. Another player cannot open your door.
88. [ ] With your truck out and full, finish a big machine job: the truck stays at its capacity and the rest stays in
    your hands. The garage prompt says "Get your truck". In build mode only the build bar and goal banner remain.
89. [ ] Flags partRarity, physicalParts and wreckClasses on. The four road wrecks change into different sizes with
    their own names (Compact, SUV, Van, Pickup, Bus, Industrial, or plain Car Wreck), sitting on the ground. Strip one
    of each you see: it takes 3 to 7 steps and the parts are named for that class.
90. [ ] Tow a stripped Van or Bus shell home and crush it: the cube is a Van or Bus cube. The wreck neither jumps nor
    sinks while hooked, in the Dismantle Bay or on the Crusher. Turn wreckClasses off: untouched wrecks are Sedans again.
91. [ ] Flags partRarity, physicalParts and restore on, tier 2. Ironworks Equipment sells the Restoration Bench for
    $2,500. Place it, bring a car frame (Van, Pickup or Classic) and one car's parts, all Worn or better. Press R once:
    it says the stars and price. Press again: the parts go and a grey car appears. With parts missing it names them.
92. [ ] Do the five steps (about 10 seconds each); walking away pauses the step. The car turns blue; sell it and the
    money matches the price shown. Start another and press T before finishing: every part is in the Parts Stash.
    Leave and rejoin mid-job: the job and its step are still there.
93. [ ] Flags partRarity, physicalParts and barnKeys on, tier 3. Strip road wrecks until a key message shows (the 25th
    strip is certain). The locked garage in the hidden barn opens with R, parts appear, one key is used. Try again: it
    says how many hours to wait. Below tier 3 or without a key it refuses and takes nothing.
94. [ ] Get your truck with a trailer owned: the gauge shows truck plus trailer at once (for example /1800). Without
    a trailer, load more than a small truck holds, swap to it and press E: it refuses, names a bigger truck, and no
    truck appears.
95. [ ] Flag sprint on: Shift sprints and does not turn on shift lock. Flag off: shift lock works again.
96. [ ] Studio, flag rolls on. Command bar (server): DevRolls:Fire(player,"give",50), then "odds","Parts" (percentages
    shown), then "roll","Parts": 5 Bolts go and one part is in the Parts Stash. With the flag off nothing happens.
97. [ ] Flag rolls on: a Rolls button appears. It opens the Parts Crate with every percentage readable before the Roll
    button, on desktop and on a phone. Roll: 5 Bolts go and the result names the part. With too few Bolts or a full
    Stash it says why and charges nothing. Flag off: the button goes away.
98. [ ] Flag rolls on: the Rolls screen has Parts and Paint tabs. Roll a paint: 3 Bolts go and it names the colour.
    In the Paint menu the rolled colour applies to the truck; an unrolled Crate colour is refused. Rejoin: still owned.
    Flag off: no Crate swatches in the Paint menu.

- 2026-12-18T23:39Z Studio QA (`ec565c2`, Rojo `34880`): server bootstrap failed at `ReplicatedStorage.Shared.Config.Parts:5: attempt to index nil with 'STOCK_CARGO_SLOWDOWN'`. Studio `_TEST` save/rejoin, fresh-profile gameplay and device checks remain open; no publish or live data access. Studio returned to Edit and the lock was released.
99. [ ] Flag winch on: buy a Winch Rope at Miller's. Park in mud, stand by the truck, press WINCH (Z), then REEL (C).
    Rest before the bar fills. The truck comes out in under 30 s and is not lifted or flung. Try it seated, with the
    trailer, and from a side-on angle.
100. [ ] Flag winch on: at the orange post by each stranded truck, hook and reel it in. It pays once, then returns
    minutes later. A load too heavy for your cable snaps it in about 2 s and Miller's sells it again. Walking away
    from the post lets go and pays nothing. Flag off: posts, trucks, buttons and cables in the shop are gone.
101. [ ] Play normally for 30 minutes using at least two ways of earning, then in the server command bar run
    game.ServerStorage.DevLedger:Fire(game.Players:GetPlayers()[1],"pace") and send the [Pace] lines.

102. [ ] Auction, two accounts on a published TEST place (needs your yes to publish): turn the flag on, one lists a part,
    the other buys it, the seller presses Collect. Check money (10% kept), that only the buyer has the part, and both
    still match after rejoining.
103. [ ] Auction on a phone: open it, list something (type a price), take it back. Nothing should overlap or be cut off.

104. [ ] Brand new player on a REAL phone (someone who has not seen the game): follow only the goal text and the yellow
    marker up to the car wreck goal. Write down every moment of 'what do I do now', and the time of the first sale and
    first purchase. In Studio, a fresh profile: command bar before Play:
    game.ServerStorage:SetAttribute("FreshProfile", true)   (set to nil afterwards)

## What to send back
For each failure: step number, what you did, what you expected, what happened, a screenshot if you can. Anything weird that is
not on this list goes under "other". The planner will turn each into a numbered fix in QUESTIONS.md for the build lane.
83. Tow rating (flag towRating, off by default): with DevFlag("towRating") on, the Tow Truck still hooks every wreck class. Only the Tow Truck can hook today, so this is a no-change check until other vehicles can tow. At the rating the truck runs at 65 percent speed (via TowLoad), applied when the flag is on.
84. Car meshes (flag carMeshes, off, and no ids yet): with the flag on and no ids in Config/CarMeshes.IDS the Tow Truck looks exactly as before. After the owner imports the TowTruck OBJs and ids are added: the mesh body shows, paint recolours it, a bad id falls back to the plain body, nothing collides or slows the truck.
85. Plot backups (flag plotBackups, on): build a few pieces, wait 10 minutes or rejoin twice, then read your record in the TEST store and check plotBackups has up to 3 snapshots, each with your pieces. Wipe the plot with a dev command and save: a snapshot of the old plot must exist at once. Needs Studio and a published TEST place; not run.
86. Wheel meshes (flag wheelMeshes, off, no ids yet): with the flag on and no ids in Config/WheelMeshes.IDS every wheel looks as before. After the owner imports part_Tyre, part_Rim and part_Brake and sets the ids, drive with DevFlag("wheelMeshes"): all four wheels show tread and five-spoke rims facing outward on both sides, spin and steer with the vehicle, and nothing sinks into the ground. Needs Studio; not run.
87. Headroom (carMeshes on, once meshes are imported): sit in each road vehicle. The head must stay inside the roof and windows, no head or shoulders through the body, and the legs should not show through the floor from outside. Seat spots live in CarMeshes.SEAT (y -0.7, z per car); change z or SEAT_Y if a car is off. Open vehicles (Roadster, DuneBuggy, UTV) are meant to show the driver.

## Studio QA — 2026-12-22 09:51 UTC

- **VERIFIED — First spawn:** Goal 1/16 “Hold E on a crate to strip it”; E/Dismantle/Metal Crate prompt; $150, Tier 0, Carry 0/60.
- **NOT TESTED — First sale:** No sale performed during the brief spawn smoke test.
- **NOT TESTED — First purchase:** No purchase performed.
- **NOT TESTED — Paint selection:** No paint selection performed.
- **NOT TESTED — Adjacency arrows:** No machine placement or adjacency interaction performed.
- **NOT TESTED — Weekly earnings refresh:** Empty baseline observed; no qualifying earnings event or refresh exercised.

DevQA: 17/17 passed. Sampled Studio source matched `8ef2c34` via Rojo `34880`; parked modules were absent. The prior `STOCK_CARGO_SLOWDOWN` startup error did not recur. FreshProfile was in-memory in the authorized development window (place `104536036654705`, universe `10780541589`); returned to Edit and restored the attribute to unset. No publishing, live data access, device QA, or persistence QA. No separate private universe was verified.

Queue totals: 1 verified, 0 failed, 5 not tested.
