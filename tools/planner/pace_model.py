"""MOTOR TYCOON pace model (planner, 2026-12-08). Desk estimate from Config values; the [Pace] log on a real run wins.
Run: python tools/planner/pace_model.py      Write-up: docs/ECONOMY_CHECK.md
Numbers are copied by hand from src/shared/Config on 2026-12-08: update them here when Config changes.
"""
# ---- Config values copied from src/shared/Config (2026-12-08) ----
MAT = {  # value, weight
    "MixedScrap": (2, 2), "SteelSheet": (5, 5), "CopperWire": (9, 3),
    "ChromeTrim": (60, 1), "GoldWire": (140, 1), "VintageBadge": (400, 1),
    # proposed region materials (not in code yet, docs/ECONOMY_CHECK.md E3)
    "Aluminium": (8, 3), "Brass": (14, 3), "CatConverter": (60, 4), "BatteryCells": (120, 6),
}
OBJ = {  # stages, respawn s, common rewards (avg units), rares (chance)
    "Appliance": (3, 180, {"SteelSheet": 3, "CopperWire": 1.5}, {"ChromeTrim": .01, "GoldWire": .003}),
    "MetalCrate": (2, 120, {"MixedScrap": 4.5}, {}),
    "ElectricalCabinet": (3, 240, {"CopperWire": 3.5, "MixedScrap": 2}, {"ChromeTrim": .01, "GoldWire": .003}),
    "CarWreck": (4, 300, {"SteelSheet": 10, "CopperWire": 3, "MixedScrap": 6}, {"ChromeTrim": .03, "GoldWire": .01, "VintageBadge": .002}),
}
RUNGS = [("Hands", 0, 1, 0, 0), ("CuttingTorch", 1, 1, 150, 0), ("PlasmaCutter", 1, 1.25, 2500, 1),
         ("HydraulicShear", 2, 1.5, 40000, 2), ("DemolitionRig", 2, 2, 300000, 3),
         ("IndustrialShredder", 3, 3, 600000, 4), ("WreckingCrane", 3, 4.5, 2000000, 5)]
TIERS = [0, 1500, 60000, 300000, 800000, 2500000]
LOOT = {
    "Westfield": {"Appliance": 40, "MetalCrate": 45, "ElectricalCabinet": 12, "CarWreck": 3},
    "Ironworks": {"Appliance": 15, "MetalCrate": 35, "ElectricalCabinet": 35, "CarWreck": 15},
    "PineRidge": {"Appliance": 10, "MetalCrate": 20, "ElectricalCabinet": 10, "CarWreck": 60},
    "CrusherQuarry": {"Appliance": 5, "MetalCrate": 40, "ElectricalCabinet": 20, "CarWreck": 35},
    "OldSmokey": {"Appliance": 5, "MetalCrate": 30, "ElectricalCabinet": 40, "CarWreck": 25},
    "Dustbowl": {"Appliance": 10, "MetalCrate": 20, "ElectricalCabinet": 5, "CarWreck": 65},
    "Bogwater": {"Appliance": 25, "MetalCrate": 20, "ElectricalCabinet": 10, "CarWreck": 45},
}
# ---- assumptions (say them out loud; measure them in Studio and correct) ----
STEP_S = 1.2        # one dismantle step incl. hold (not found in code; ProximityPrompt hold assumed ~1 s)
WALK_S = {"CarWreck": 12, "other": 7}  # moving to the next object
SELL_S = 20


def obj_value_mass(o, y, bonus, rich=1.0):
    """Tool yield multiplies car wrecks only (SalvageService, the scaleCommon call); region richness multiplies all."""
    st, rs, rew, rare = OBJ[o]
    y = (y if o == "CarWreck" else 1.0) * rich
    rew = dict(rew)
    for m, n in bonus.get(o, {}).items():
        rew[m] = rew.get(m, 0) + n
    v = sum(MAT[m][0] * n * y for m, n in rew.items()) + sum(MAT[m][0] * c for m, c in rare.items())
    w = sum(MAT[m][1] * n * y for m, n in rew.items()) + sum(MAT[m][1] * c for m, c in rare.items())
    return v, w


def trip_rate(region, rung, cap, drive_s, bonus=None, rich=1.0):
    """Coins per minute for one player: strip until the bed is full, drive, sell."""
    bonus = bonus or {}
    _, off, y, _, _ = rung
    mix = LOOT[region]
    tot = sum(mix.values())
    v = w = t = 0.0
    for o, wt in mix.items():
        p = wt / tot
        ov, ow = obj_value_mass(o, y, bonus, rich)
        steps = max(2, OBJ[o][0] - off) if off else OBJ[o][0]
        v += p * ov
        w += p * ow
        t += p * (steps * STEP_S + WALK_S["CarWreck" if o == "CarWreck" else "other"])
    n = cap / w
    secs = n * t + drive_s + SELL_S
    return cap * v / w / secs * 60, v / w, n


def supply_cap_current(y):
    """Today's world: 14 small objects (cycling 3 kinds) + 4 wrecks around the Westfield field, shared by the server."""
    per_min = 0
    for o in ("Appliance", "MetalCrate", "ElectricalCabinet"):
        n = 14 / 3
        v, _ = obj_value_mass(o, y, {})
        per_min += n * 60 / OBJ[o][1] * v
    v, _ = obj_value_mass("CarWreck", y, {})
    per_min += 4 * 60 / 300 * v
    return per_min


print("=== TODAY: whole-server salvage supply (coins/min the world can produce at all) ===")
for r in RUNGS:
    print(f"  {r[0]:<18} yield {r[2]:<4} -> {supply_cap_current(r[2]):7.0f} coins/min for the WHOLE server")
print("  (all players share this. Events, night/storm wrecks and contracts add some on top.)")
s = supply_cap_current
mins = 1500 / s(1) + (60000 - 1500) / s(1.25) + (300000 - 60000) / s(1.5) + (800000 - 300000) / s(2) + (2500000 - 800000) / s(3)
print(f"  Solo player, harvesting everything, buying each tool on time: tier 5 after ~{mins / 60:.0f} h (target 25-30 h)")
print(f"  With 4 players sharing: ~{4 * mins / 60:.0f} h")

# ---- Proposal (docs/ECONOMY_CHECK.md): region spawners, region materials, region richness, beacons, late capacity ----
TARGET = {0: 127, 1: 660, 2: 925, 3: 1295, 4: 1810, 5: 2535}  # coins/min: T0 ~125, then +40% per tier
LOADOUT = [  # tier, region, rung index, capacity kg, drive s round trip (outbound by beacon from tier 2: half + 15 s)
    (0, "Westfield", 1, 600, 30),
    (1, "Ironworks", 2, 2600, 90),
    (2, "PineRidge", 3, 2600, 150 / 2 + 15),
    (3, "OldSmokey", 4, 3800, 180 / 2 + 15),
    (4, "Dustbowl", 5, 5000, 240 / 2 + 15),
    (5, "Bogwater", 6, 5000, 300 / 2 + 15),
]
BONUS = {  # extra region materials per object stripped there (avg units)
    "PineRidge": {"CarWreck": {"Aluminium": 3}, "Appliance": {"Aluminium": 1}},
    "OldSmokey": {"CarWreck": {"Brass": 3}, "ElectricalCabinet": {"Brass": 2}},
    "CrusherQuarry": {"CarWreck": {"Brass": 2}},
    "Dustbowl": {"CarWreck": {"CatConverter": 1.5, "Brass": 3}, "Appliance": {"Brass": 1}},
    "Bogwater": {"CarWreck": {"CatConverter": 2, "BatteryCells": 1.5}, "ElectricalCabinet": {"BatteryCells": 0.5}},
}


def trip_rate_r(region, rung, cap, drive_s, bonus, rich):
    return trip_rate(region, rung, cap, drive_s, bonus, rich)


def solve(tier, reg, ri, cap, drive):
    """Richness (multiplier on common rewards in that region) that hits TARGET[tier]."""
    lo, hi = 0.2, 30.0
    for _ in range(60):
        mid = (lo + hi) / 2
        r, _, _ = trip_rate_r(reg, RUNGS[ri], cap, drive, BONUS.get(reg), mid)
        lo, hi = (mid, hi) if r < TARGET[tier] else (lo, mid)
    r, d, n = trip_rate_r(reg, RUNGS[ri], cap, drive, BONUS.get(reg), hi)
    return hi, r, n, d


print("\n=== PROPOSAL: richness each region needs to hit the target curve ===")
print(f"{'tier':<5}{'region':<14}{'cap':>6}{'drive s':>8}{'richness':>9}{'coins/min':>10}{'objs/trip':>10}")
sol = {}
for row in LOADOUT:
    rich, r, n, d = solve(*row)
    sol[row[0]] = r
    print(f"{row[0]:<5}{row[1]:<14}{row[3]:>6}{row[4]:>8.0f}{rich:>9.2f}{r:>10.0f}{n:>10.1f}")
print("  Big rungs in hours of income at their tier:")
for name, off, y, price, tier in RUNGS[2:]:
    print(f"    {name:<19} ${price:>9,}: {price / sol[tier] / 60:4.1f} h")


def tier_times(th, rates):
    cum, out = 0, []
    for t in range(1, 6):
        cum += (th[t] - th[t - 1]) / rates[t - 1]
        out.append(cum / 60)
    return out


for label, th in (("today 1.5k/60k/300k/800k/2.5M", TIERS),
                  ("proposed 1.5k/35k/200k/700k/2.5M", [0, 1500, 35000, 200000, 700000, 2500000])):
    print(f"\n{label}: " + ", ".join(f"T{i + 1} {h:.1f} h" for i, h in enumerate(tier_times(th, sol))))
print("  bible section 3 targets: T1 0.2-0.25 h, T2 ~1 h, T3 3.5-4 h, T4 ~10 h, T5 25-30 h")

print("\n=== Spawner supply needed (objects per minute per active player, at the target rates) ===")
for tier, reg, ri, cap, drive in LOADOUT:
    rich, r, objs, dens = solve(tier, reg, ri, cap, drive)
    need = objs * r / (cap * dens)
    mix = LOOT[reg]
    tot = sum(mix.values())
    avg_rs = sum(mix[o] / tot * (180 if o == "CarWreck" else 120) for o in mix)
    print(f"  {reg:<14} {need:5.1f} objects/min per player -> about {4 * need * avg_rs / 60:3.0f} spots for 4 players"
          f" (respawn ~{avg_rs:.0f} s)")
