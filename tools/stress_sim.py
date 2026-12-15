#!/usr/bin/env python3
"""C43 economy stress sim v3: 30-day curves for 3 play styles, fixed seed. Reuses tools/balance_sim.py's Model.

A day flags when end-of-day cash is over 5x the cheapest sink the player could still buy (a pile with nothing
to spend it on), or when no sink is left at all. Sinks here are the shop tool ladder and the Heavy Pickup, the
same ones balance_sim buys; cosmetics, yard machines and parts are NOT modelled, so a flag is a prompt to
check those, not proof. Advisory only: nothing here edits Config.

  python tools/stress_sim.py [--seed N] [--days 30] [--json]
"""
import argparse
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import balance_sim as bs  # noqa: E402

# hours played per day. Casual: short sessions, some days off. Regular: about 1.5 h. Grinder: 4 h daily.
STYLES = {
    "casual": [0.5, 0.5, 0.0, 0.5, 0.75, 1.0, 0.0],
    "regular": [1.0, 1.5, 1.5, 1.0, 2.0, 2.0, 1.5],
    "grinder": [4.0] * 7,
}
FLAG_RATIO = 5.0
HEAVY = 4000


def simulate(style, seed, days):
    m = bs.Model()
    A = m.A
    rng = random.Random(seed)
    thr = m.tiers
    coins = float(A["start_coins"])
    earned = 0.0
    tier = 0
    owned = set()
    truck = False
    log = []
    for d in range(days):
        budget = STYLES[style][d % 7] * 3600
        t = 0.0
        day_earned = day_spent = 0.0
        while t < budget:
            region = A["best_region_by_tier"][tier]
            veh = A["truck_by_tier"][tier] if (tier < 1 or truck) else "StarterPickup"
            value, secs, _ = m.trip(rng, region, m.rung_for(owned), bs.bed(veh), A["round_trip_drive_s_by_tier"][tier])
            t += secs
            coins += value
            earned += value
            day_earned += value
            for k, e in thr.items():
                if earned >= e and tier < k:
                    tier = k
            if tier >= 1 and not truck and coins >= HEAVY:
                coins -= HEAVY
                day_spent += HEAVY
                truck = True
            for rid, _, _ in m.ladder:
                if rid in owned or rid not in m.tools:
                    continue
                price, need = m.tools[rid]
                if tier >= need and coins >= price:
                    coins -= price
                    day_spent += price
                    owned.add(rid)
                break
        left = [(m.tools[r[0]][0], m.tools[r[0]][1]) for r in m.ladder if r[0] not in owned and r[0] in m.tools]
        if not truck:
            left.append((HEAVY, 1))
        open_now = [p for p, need in left if tier >= need]
        flag = None
        if not left:
            flag = "no sink left"
        elif open_now and coins > FLAG_RATIO * min(open_now):
            flag = f"cash {round(coins)} is {coins / min(open_now):.1f}x the cheapest open sink ({min(open_now)})"
        elif not open_now and coins > FLAG_RATIO * min(p for p, _ in left):
            flag = f"cash {round(coins)} with every sink tier-locked (cheapest {min(p for p, _ in left)})"
        log.append({"day": d + 1, "tier": tier, "earned": round(day_earned), "spent": round(day_spent), "cash": round(coins), "flag": flag})
    return log


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=20261215)
    ap.add_argument("--days", type=int, default=30)
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args(argv)
    out = {s: simulate(s, a.seed, a.days) for s in STYLES}
    if a.json:
        print(json.dumps(out, indent=1, sort_keys=True))
        return 0
    for s, log in out.items():
        flagged = [r for r in log if r["flag"]]
        print(f"{s}: end tier {log[-1]['tier']}, cash {log[-1]['cash']}, flagged days {len(flagged)}")
        for r in flagged[:3]:
            print(f"  day {r['day']} tier {r['tier']}: {r['flag']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
