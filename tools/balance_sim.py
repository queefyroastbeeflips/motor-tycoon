"""Motor Tycoon balance model (map lane, 2026-12-02). Run: python3 tools/balance_sim.py

SUPERSEDED 2026-12-08 for pacing: it assumes every region pays BASE x index, but only the Westfield field has
regular salvage in the code. Use tools/planner/pace_model.py and docs/ECONOMY_CHECK.md.
Placeholders, NOT playtest data. Prices come from src/shared/Config (Vehicles, Machines, Shops).
Income is BASE coins per minute in Westfield (docs/ECONOMY.md says 60 to 90) times a region index.
Change the numbers below and re-run. docs/MAP_LAUNCH_PLAN.md explains every table.
"""

BASE = 75.0

REGION_INDEX = {"Westfield": 1.0, "Lake": 1.4, "Ironworks": 2.5, "PineRidge": 2.5, "Smokey": 4.5}

CURRENT_ITEMS = [  # (id, price, unlock tier)
    ("UtilityTrailer", 350, 0), ("CuttingTorch", 150, 0), ("HandCart", 120, 0), ("MetalDetector", 200, 0),
    ("SortingConveyor", 400, 0), ("MetalPress", 900, 0), ("DismantleBay", 1500, 0), ("HeavyPickup", 1800, 1),
    ("Offroad4x4", 3200, 1), ("TowTruck", 4500, 1), ("Forklift", 5200, 2), ("Flatbed", 7000, 2),
    ("MudCrawler", 9500, 2), ("YardExpand1", 2000, 0), ("YardExpand2", 5000, 1),
]
LATE_ITEMS = [  # backlog placeholders
    ("AdvancedMachine", 15000, 2), ("BigTrailer", 20000, 2), ("YardExpand3", 30000, 2),
    ("HeavyDutyPress", 45000, 3), ("GuildHall", 60000, 3), ("MegaTrailer", 80000, 3),
]


def hours(m):
    return "never" if m is None else f"{m / 60:.1f}h"


def run(tiers, items, smokey_tier=3, smokey_idx=4.5, toll=0.12, minutes=3000):
    coins, earned, owned, tier, tier_t, done = 100.0, 0.0, set(), 0, {}, None
    for t in range(minutes):
        regs = [("Westfield", REGION_INDEX["Westfield"])]
        if earned >= 300:
            regs.append(("Lake", REGION_INDEX["Lake"]))
        if tier >= 1:
            regs += [("Ironworks", REGION_INDEX["Ironworks"]), ("PineRidge", REGION_INDEX["PineRidge"])]
        if tier >= smokey_tier:
            regs.append(("Smokey", smokey_idx * (1 - toll)))
        idx = max(r[1] for r in regs)
        coins += BASE * idx
        earned += BASE * idx
        for n, th in tiers:
            if earned >= th and tier < n:
                tier, tier_t[n] = n, t
        for n, p, ut in sorted(items, key=lambda x: x[1]):
            if n not in owned and ut <= tier and coins >= p:
                coins -= p
                owned.add(n)
        if len(owned) == len(items) and done is None:
            done = t
    return tier_t, done, coins


def scale(items, mult):
    return [(n, int(p * (mult if ut >= 2 else 1)), ut) for n, p, ut in items]


def main():
    print("== Toll vs the 1.5x trip rule (best closer region index 2.5)")
    for idx in (4.0, 4.5):
        print(" index", idx, [f"{int(t * 100)}%->{idx * (1 - t) / 2.5:.2f}x" for t in (0.08, 0.10, 0.12, 0.15, 0.20)])
    print("\n== Progression scenarios")
    scenarios = {
        "A current prices, tiers 1500/6000/20000": ([(1, 1500), (2, 6000), (3, 20000)], CURRENT_ITEMS),
        "B tiers 1500/12000/60000, tier2+ x3 + late": ([(1, 1500), (2, 12000), (3, 60000)], scale(CURRENT_ITEMS, 3) + LATE_ITEMS),
        "C tiers 1500/10000/40000, tier2+ x2.5 + late (RECOMMENDED)": ([(1, 1500), (2, 10000), (3, 40000)], scale(CURRENT_ITEMS, 2.5) + LATE_ITEMS),
    }
    for name, (tiers, items) in scenarios.items():
        tt, done, banked = run(tiers, items)
        print(f" {name}\n   tiers {{{', '.join(f'{k}: {hours(v)}' for k, v in tt.items())}}} all content: {hours(done)} "
              f"banked after 50h: {banked:,.0f} total cost {sum(p for _, p, _ in items):,}")
    print("\n== Ending perk (average income boost = perk x share of time in Guild convoys)")
    for perk in (5, 10):
        print(f" +{perk}%:", [f"{int(s * 100)}% convoy -> {perk * s:.2f}%" for s in (0.05, 0.15, 0.30)])
    print("\n== Daily login as % of a 2 hour casual week (minutes of current income per week / 120)")
    for label, mins in (("first draft 6x1.5 + 5", 14.0), ("recommended 6x0.5 + 3", 6.0)):
        print(f" {label}: {mins / 120 * 100:.1f}%")
    print("\n== Late income and sinks (index 4.5, 12% toll)")
    inc = BASE * 4.5 * 0.88
    print(f" {inc:.0f} coins/min, {inc * 60:,.0f}/hour")
    for proj in (5000, 15000, 40000, 100000, 955000):
        print(f"  sink {proj:>8,}: {proj / inc / 60:.1f} h of late income")


if __name__ == "__main__":
    main()
