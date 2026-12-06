"""Motor Tycoon pace model for the tool ladder (build lane, 2026-12-05). Run: python tools/pace_model.py

A model, NOT playtest data. It answers one question: with the numbers in src/shared/Config, how long does a player
who strips wrecks and buys the next rung of Config/NextUpgrade take to reach each tier and each rung?
Change the PARAMETERS and re-run. Compare with the targets printed at the end.

How it works: each strip cycle is walking plus strip steps plus a share of the sell trip. Value per cycle is the Car
Wreck loot (docs: 10 steel x 5, 3 copper x 9, 6 scrap x 2 = 89 coins) times the region index times the tool's yield.
WALK is chosen so that bare hands in Westfield earn about 75 coins a minute (docs/ECONOMY.md).
"""

import re
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent

# ---- PARAMETERS ------------------------------------------------------------------------------------------------
WRECK_VALUE = 89.0  # coins of loot per Car Wreck, bare hands
WRECK_STEPS = 4
STEP_SECONDS = 2.0  # one dismantle step including the hold
SELL_SHARE = 8.0  # seconds per wreck of the sell trips
WALK = 55.0  # seconds of walking per wreck (calibrated below)
TIERS = [(1, 1500), (2, 60000), (3, 300000), (4, 800000), (5, 2500000)]  # lifetime earnings, Config/Progression
REGION = {0: 1.0, 1: 2.5, 2: 2.5, 3: 4.5 * 0.88, 4: 4.5 * 0.88, 5: 4.5 * 0.88}  # region index by tier, tools/balance_sim.py (Smokey after the toll)
LAKE_AFTER = 300  # lifetime earnings that open the Lake region (index 1.4) at tier 0
# rung id, price, tier needed, steps saved, yield  (read from the Config files below so it cannot drift)


def rungs():
    ladder = (ROOT / "src/shared/Config/ToolLadder.luau").read_text()
    out = {}
    for m in re.finditer(r'id = "(\w+)", stepsOff = (\d+), yield = ([\d.]+)', ladder):
        out[m.group(1)] = (int(m.group(2)), float(m.group(3)))
    shops = (ROOT / "src/shared/Config/Shops.luau").read_text()
    nxt = (ROOT / "src/shared/Config/NextUpgrade.luau").read_text()
    steps = []
    for m in re.finditer(r'item = "(\w+)",\s*name = "[^"]+",\s*shopName = "[^"]+",\s*shop = "\w+",\s*price = (\d+),\s*tier = (\d)', nxt):
        steps.append((m.group(1), int(m.group(2)), int(m.group(3))))
    return out, steps


def per_minute(tool, tier, earned):
    saved, yld = tool
    idx = REGION[tier]
    if tier == 0 and earned >= LAKE_AFTER:
        idx = 1.4
    steps = max(2, WRECK_STEPS - saved)
    seconds = WALK + SELL_SHARE + steps * STEP_SECONDS
    return WRECK_VALUE * yld * idx / seconds * 60


def calibrate():
    global WALK
    WALK = 55.0
    base = WRECK_VALUE / (WALK + SELL_SHARE + WRECK_STEPS * STEP_SECONDS) * 60
    WALK = WALK * (base / 75.0) - SELL_SHARE - WRECK_STEPS * STEP_SECONDS * (base / 75.0) + WALK * 0  # keep simple
    WALK = max(10.0, WALK)


def main():
    tools, ladder = rungs()
    coins, earned, tier, owned = 100.0, 0.0, 0, {}
    tool = (0, 1.0)
    log, tier_at = [], {}
    # Real WALK so bare hands in Westfield is 75 coins per minute.
    target = 75.0
    global WALK
    WALK = WRECK_VALUE * 60 / target - SELL_SHARE - WRECK_STEPS * STEP_SECONDS
    for minute in range(1, 60 * 40):
        gain = per_minute(tool, tier, earned)
        coins += gain
        earned += gain
        for n, threshold in TIERS:
            if earned >= threshold and tier < n:
                tier = n
                tier_at[n] = minute
        # buy the next rung when affordable and unlocked
        for item, price, need in ladder:
            if item in owned:
                continue
            if need <= tier and coins >= price:
                coins -= price
                owned[item] = minute
                if item in tools:
                    tool = max(tool, tools[item], key=lambda t: (t[1], t[0]))
                log.append((minute, item, price, gain))
            break
        if len(owned) == len(ladder):
            break
    print(f"bare hands, Westfield: {per_minute((0, 1.0), 0, 0):.0f} coins/min (target 75)")
    for n, m in tier_at.items():
        print(f"tier {n} reached after {m} min ({m / 60:.1f} h)")
    for minute, item, price, gain in log:
        print(f"{item:15s} ${price:>6,} bought at minute {minute:>5} ({minute / 60:.1f} h), income then {gain:.0f}/min")
    print()
    print("Targets (first sessions are short; each rung should be a visible, reachable goal):")
    print("  tier 1 within about 25 minutes, Plasma Cutter within about 40 minutes")
    print("  tier 2 and the Hydraulic Shear within about 4-5 hours (long game, owner wants countless hours)")
    print("  tier 3 about 18 h, Rig about 20 h, tier 4 and 5 beyond (30 h+)")


if __name__ == "__main__":
    main()
