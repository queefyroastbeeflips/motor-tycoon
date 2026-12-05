# Motor Tycoon: test session sheet (2026-12-05)

## Setting it up (Parker)
Easiest, nothing published: the tester sits at this PC.
1. Run tools\open_studio.ps1 and check the Rojo panel says connected to MotorTycoon.
2. For a brand new player, paste in the command bar before Play:
   game.ServerStorage:SetAttribute("FreshProfile", true)
   Nothing from that run is saved. Set it to nil afterwards.
3. Press Play, make the game view big, then hand over. Do not explain anything.

To test on their own phone or PC, the private TEST place has to be published and the tester given access.
That is Parker's call; no build run publishes without a yes. A published server ignores FreshProfile.

## Tell the tester only this
"Make as much money as you can. Say out loud when you are not sure what to do."

## Controls
- PC: WASD move, Space jump, hold Shift to run, hold E (or the letter shown) to use things, M for the map.
- Phone: thumbstick, jump button, RUN button (tap on, tap off), hold the round button that appears on things.
- Truck: collect it at the Starter Garage, walk into the driver seat, jump to get out.

## What they should manage in 20 minutes
1. Take apart a crate.
2. Sell at the Local Scrap Dealer.
3. Buy the Sorting Conveyor at Ironworks, place it in the yard, process scrap.
4. Get the truck, drive beside a Car Wreck, strip it (hold again for each step), sell the load.

## Write down
- The time of the first sale and the first purchase (targets: under 5 and under 8 minutes).
- Every "what do I do now?" and where they were standing.
- Anything stuck, overlapping, unreadable or silently doing nothing.
- Whether they wanted to keep playing.

## Already known
- Placeholder block art.
- The truck engine sound does not load (the audio asset is not approved for this game).
- Auction house, building and other unfinished features are switched off.
