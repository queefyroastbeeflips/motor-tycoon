#!/usr/bin/env python3
"""Economy v2 check (planner). Compares coins per minute for the main loops by zone and vehicle.
All inputs are TEST VALUES from docs/DESIGN/*.md. Run: python3 tools/economy_v2_sim.py
Model: one trip = drive out, strip wrecks (limited by bed and cluster size), drive back, sell or refine.
"""
import math

RAR_MULT = [1, 1.8, 3.5, 8, 25]
COND_MULT = 0.8675  # expected condition multiplier
SRC = {  # rarity odds per source tier, percent
    "A": [80, 17, 2.7, 0.28, 0.02], "B": [68, 24, 6.5, 1.3, 0.2], "C": [55, 28, 13, 3.5, 0.5],
    "D": [20, 35, 30, 13, 2], "E": [50, 30, 15, 4.5, 0.5]}

def rar_ev(t):
    return sum(p / 100 * m for p, m in zip(SRC[t], RAR_MULT))

# wreck classes: base value of all parts, number of parts, weight, strip seconds, shell (cube) value, tow class
CLASS = {
    "Compact": dict(base=50, parts=6, weight=100, strip=30, shell=40),
    "Sedan": dict(base=70, parts=8, weight=145, strip=40, shell=60),
    "SUV": dict(base=114, parts=11, weight=220, strip=55, shell=90),
    "Pickup": dict(base=120, parts=8, weight=260, strip=55, shell=120),
    "Bus": dict(base=238, parts=10, weight=480, strip=80, shell=260),
    "Classic": dict(base=320, parts=7, weight=200, strip=70, shell=180),
    "Industrial": dict(base=190, parts=8, weight=400, strip=70, shell=150),
}

# zones: distance from base (studs), cluster size, source tier, class mix, hazard speed factor
ZONES = {
    "1 Westfield field": dict(d=150, cluster=3, tier="A", mix={"Compact": 1}, hazard=1.0, richness=1.0),
    "2 Open Country": dict(d=500, cluster=3, tier="A", mix={"Compact": .3, "Sedan": .4, "SUV": .3}, hazard=1.0, richness=1.0),
    "3 Ironworks": dict(d=1200, cluster=6, tier="B", mix={"Sedan": .3, "SUV": .35, "Pickup": .35}, hazard=0.95, richness=1.0),
    "4 Pine Ridge": dict(d=1700, cluster=3, tier="C", mix={"Pickup": .35, "SUV": .35, "Classic": .3}, hazard=0.7, richness=1.0),
    "5 Quarry": dict(d=2300, cluster=4, tier="C", mix={"Industrial": .6, "Pickup": .4}, hazard=0.8, richness=1.1),
    "6 Docks": dict(d=2700, cluster=3, tier="D", mix={"Classic": .4, "Bus": .2, "SUV": .4}, hazard=0.85, richness=1.0),
}
# vehicles: speed studs/s, cargo parts capacity (parts), weight capacity
VEH = {
    "Starter Pickup": dict(speed=55, parts=24, weight=600),
    "Hatchback": dict(speed=78, parts=18, weight=350),
    "Heavy Pickup": dict(speed=52, parts=36, weight=1000),
    "Flatbed": dict(speed=42, parts=60, weight=2000),
    "Cargo Van": dict(speed=50, parts=36, weight=1100),
    "Muscle": dict(speed=82, parts=18, weight=450),
}
VALUE_SCALE = 1.25  # global part value scale from calibration (see docs/DESIGN/ECONOMY_V2_CALIBRATION.md)
SELL_SECONDS = 20
WALK_BETWEEN = 10
EFFECTIVE = 0.6  # curves, loaded, stops

def wreck_ev(cls, tier, refine=False):
    c = CLASS[cls]
    ev = c["base"] * rar_ev(tier) * COND_MULT
    if refine:
        ev *= 1.0  # refining does not change rare value; common parts +25 percent, handled below
    return ev

def trip(zone, veh, torch=False, refine_bonus=0.0):
    z, v = ZONES[zone], VEH[veh]
    speed = v["speed"] * EFFECTIVE * z["hazard"]
    drive = 2 * z["d"] / speed
    # average wreck
    avg = {k: sum(CLASS[c][k] * w for c, w in z["mix"].items()) for k in ("base", "parts", "weight", "strip")}
    by_parts = v["parts"] // max(1, round(avg["parts"]))
    by_weight = int(v["weight"] // avg["weight"])
    n = max(1, min(z["cluster"], by_parts, by_weight))
    strip = n * avg["strip"] * (0.8 if torch else 1.0) + (n - 1) * WALK_BETWEEN
    coins = n * avg["base"] * VALUE_SCALE * z.get("richness", 1.0) * rar_ev(z["tier"]) * COND_MULT * (1 + refine_bonus)
    t = drive + strip + SELL_SECONDS
    return coins, t, n

def main():
    print("Coins per minute, strip and sell (no refine), by zone and vehicle\n")
    vehs = list(VEH)
    print(f"{'zone':22s}" + "".join(f"{v:>16s}" for v in vehs))
    best = {}
    for zn in ZONES:
        row = f"{zn:22s}"
        for vn in vehs:
            coins, t, n = trip(zn, vn)
            cpm = coins / t * 60
            best.setdefault(zn, []).append(cpm)
            row += f"{cpm:10.0f} ({n}w)  "
        print(row)
    print("\nBest vehicle per zone and ratio to zone 1 (Starter Pickup):")
    base = trip("1 Westfield field", "Starter Pickup")
    base_cpm = base[0] / base[1] * 60
    for zn in ZONES:
        b = max(best[zn])
        print(f"  {zn:22s} best {b:6.0f} coins/min  x{b / base_cpm:.2f} of zone 1")
    print("\nWith Cutting Torch (-20% strip) and 30% refine bonus on common metal (assume 40% of value is bulk metal):")
    for zn in ZONES:
        coins, t, n = trip(zn, "Starter Pickup", torch=True, refine_bonus=0.4 * 0.30)
        print(f"  {zn:22s} {coins / t * 60:6.0f} coins/min")
    print("\nCar crusher add-on, towing a shell home with a Tow Truck (speed 50), per shell:")
    for cls, c in CLASS.items():
        print(f"  {cls:11s} shell cube {c['shell']:4d}  vs strip value tier A {wreck_ev(cls, 'A'):6.1f}, D {wreck_ev(cls, 'D'):6.1f}")
    print("\nTimer check: trip length (s) vs a Normal 4-6 minute batch, Starter Pickup:")
    for zn in ZONES:
        coins, t, n = trip(zn, "Starter Pickup")
        wait = max(0, 300 - t)
        print(f"  {zn:22s} trip {t:5.0f}s ({t/60:.1f} min)  idle wait at base if Normal batch (5 min) {wait:4.0f}s")
    print("\nTier pacing (tier 1 at 1,500 earned, tier 2 at 10,000, tier 3 at 40,000), pickup, strip and sell only:")
    plan = [("1 Westfield field", 1500), ("2 Open Country", 10000), ("3 Ironworks", 40000)]
    total_min = 0
    for zn, target in plan:
        coins, t, n = trip(zn, "Starter Pickup", torch=True)
        cpm = coins / t * 60
        total_min += (target - (0 if zn.startswith("1") else plan[plan.index((zn, target)) - 1][1])) / cpm
        print(f"  to {target:6d} earned in zone '{zn}' at {cpm:5.0f}/min: cumulative about {total_min:5.0f} min")

if __name__ == "__main__":
    main()


# ---- progression sim: the player upgrades vehicle and zone as money and tiers allow ----
PRICES = {"Starter Pickup": 0, "Hatchback": 2500, "Heavy Pickup": 1800, "Flatbed": 7000, "Cargo Van": 5500, "Muscle": 8000}
ZONE_TIER = {"1 Westfield field": 0, "2 Open Country": 0, "3 Ironworks": 1, "4 Pine Ridge": 2, "5 Quarry": 3, "6 Docks": 3}
VEH_TIER = {"Starter Pickup": 0, "Hatchback": 1, "Heavy Pickup": 1, "Flatbed": 3, "Cargo Van": 2, "Muscle": 2}
OTHER_LOOPS = 1.35  # contracts, convoys, events, refine and crush add this much on top of strip and sell
TIERS = [(1, 1500), (2, 10000), (3, 40000)]


def progression(other=OTHER_LOOPS, thresholds=TIERS, minutes=900):
    earned = coins = 0.0
    owned = {"Starter Pickup"}
    tier = 0
    log = {}
    t = 0.0
    while t < minutes and tier < 3:
        for n, th in thresholds:
            if earned >= th and tier < n:
                tier = n
                log[n] = t
        # buy the best affordable vehicle available at this tier (cheapest first)
        for vn in sorted(PRICES, key=PRICES.get):
            if vn not in owned and VEH_TIER[vn] <= tier and coins >= PRICES[vn]:
                coins -= PRICES[vn]
                owned.add(vn)
        best = (0, None, None)
        for zn, zt in ZONE_TIER.items():
            if zt > tier:
                continue
            for vn in owned:
                c, tt, _ = trip(zn, vn, torch=True)
                cpm = c / tt * 60 * other
                if cpm > best[0]:
                    best = (cpm, zn, vn)
        gain = best[0] * 0.5  # step half a minute
        earned += gain
        coins += gain
        t += 0.5
    return log


def report():
    print("\nProgression sim (upgrades vehicle and zone as allowed), other loops x%.2f:" % OTHER_LOOPS)
    for label, th in (("current thresholds 1500/10000/40000", TIERS), ("proposed 1500/8000/30000", [(1, 1500), (2, 8000), (3, 30000)])):
        log = progression(thresholds=th)
        print(f"  {label}: " + ", ".join(f"tier {k} at {v:5.0f} min" for k, v in sorted(log.items())))

if __name__ == "__main__":
    report()
