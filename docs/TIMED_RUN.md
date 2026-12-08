# TIMED_RUN: how to measure the real pace (planner, 2026-12-08)

READ FIRST: GAME_BIBLE.md decision 4 and 16 and ECONOMY_CHECK.md wait on these runs. No price, threshold or richness
number changes until a run below is written in HANDOFF and in the results table at the bottom of this file.
Anyone with Studio can do Runs A and C today. Run B needs the region spawner (ECONOMY_CHECK E2) first.
Takes about 45 minutes for Run A. Studio only; nothing is published.

## What the game already gives you
- The [Pace] log: the server counts coins per minute for each way of earning. Print it any time from the Studio
  command bar (Server view):
  `game.ServerStorage.DevLedger:Fire(game.Players:GetPlayers()[1], "pace")`
  It also prints by itself when the player leaves.
- Bare hands for a test: `game.ServerStorage.DevTools:Fire(game.Players:GetPlayers()[1], "strip")` hides every owned
  tool; the same with `"restore"` gives them back.
- Note: in an unpublished Studio place the profile is in memory and starts with 5,000 test coins (DataService). That
  does not change coins per minute (the [Pace] log only counts earnings), but it does change "first purchase" time,
  which must be measured by a real new player (the stranger test, Gate 2).

## Run A: today's world, Westfield (do this now)
Goal: measure the two numbers the model guesses (time per strip step, walking time) and today's real income.
1. Open the place in Studio, press Play (one player). Run the DevTools "strip" line (bare hands).
2. **Step timer (3 minutes):** on a Car Wreck, time 5 strip steps with a phone stopwatch, from pressing the key to
   the step landing, and the gap before you can start the next. Do the same on 5 crate steps. Write the averages.
3. **Walking (2 minutes):** time walking from one finished object to the next nearest one, 5 times.
4. **Hands, 15 minutes:** play normally: strip everything you can reach, sell at the Dealer when hands are full.
   Then print [Pace]. Write: coins per minute for "materials", and how many times you stood waiting with nothing left
   to strip (count them).
5. **Torch and pickup, 15 minutes:** run DevTools "restore" (or buy the Cutting Torch with the test money), get the
   free pickup, play 15 minutes, print [Pace] again.
6. Leave (the log prints once more). Paste every [Pace] line into HANDOFF under "TIMED RUN A" with your stopwatch
   numbers.

## Run B: after the region spawner (ECONOMY_CHECK E2 and E3 are built)
1. Fresh session. 30 minutes in Westfield with the Torch and the pickup; print [Pace].
2. Give yourself the tier 1 kit with DevGrant or the test money (Plasma Cutter, Heavy-Duty Pickup, Utility Trailer);
   drive to Ironworks; 30 minutes there; print [Pace].
3. Compare with the model: Westfield about 125 coins per minute, Ironworks about 660. Within 25% is a pass
   (bible decision 16). Outside: send the numbers; the planner corrects the model and the richness.

## Run C: four players sharing (needs 3 friends or 4 Studio test clients)
1. Studio: Test tab, Clients and Servers, 4 players, Start. All four strip in Westfield for 15 minutes.
2. Each player counts the times they stood waiting with nothing to strip.
3. Print [Pace] for each (change the [1] in the command to [2], [3], [4]).
Pass: nobody waits more than 3 times in 15 minutes. Today this will fail (14 small objects and 4 wrecks for
everyone); after the spawner it must pass.

## Results (fill in; newest first)
| Date | Run | Who | Step time (wreck / crate) | Walk time | Coins/min (hands) | Coins/min (torch+pickup) | Ironworks coins/min | Waits | Notes |
|---|---|---|---|---|---|---|---|---|---|
| | | | | | | | | | |

## What the planner does with the numbers
1. Puts the step and walk times into tools/planner/pace_model.py (STEP_S, WALK_S) and runs it.
2. If Run A's hands income is far from the model's "today" line, finds out why (events? contracts?) before trusting
   the rest.
3. After Run B passes: decides the tier thresholds (ECONOMY_CHECK E4) in one commit and writes the reason in the
   patch notes "Economy" section (bible section 6 rule 5).
