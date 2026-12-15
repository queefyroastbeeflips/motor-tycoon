# Patch notes draft for this build (claude, 2026-12-15)
Draft only. Nothing is published. Each line is tagged with the flag that controls it. Delete every line whose flag is still OFF on launch day, and re-check with `src/server/Flags.luau` and HANDOFF.md.

## New
- Two new tow vehicles: Recovery Buggy and Heavy Wrecker. (always on)
- Winch cables: three strengths, and a call-back for a wreck you left behind. (always on)
- Wreck stories: strip a car wreck and read where it came from. (flag `wreckStories`)
- Radio hints now point you toward a wreck by direction. (flag `radioClues`)
- Town reputation: sell scrap in Westfield, Ironworks and Pine Ridge to earn favors and small bonuses. (flag `townRep`)
- Come-back bonus: back after 3 days and your daily reward is doubled. (flag `retention`)
- Bring truck now has a small fee and a short wait. (flag `recallFee`)
- Storm weather strains winch ropes more. (flag `ropeStrain`)
- Report and block menu for other players. (flag `moderation`)
- Optional guide beam in Settings, off by default. (always on, player toggle)
- Faster winch reel for upgraded cables. (flag `winchTiers`)

## Economy
- New one-time bonuses are small (town favors up to $1,200 per town, wreck story $150). The bring-truck fee is 25 plus 10 per 100 studs, at most 400. No change to selling prices or tier prices in this build.

## Not in this build (do not mention)
- Trading and the auction house (off, with a kill switch). Weekly rescue and haul boards (no reader screen yet). Vehicle wear.

## Fixes
- Save safety and sell-flow hardening, first-minute tips for first sale and first tow.
