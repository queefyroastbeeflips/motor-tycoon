"""Motor Tycoon offline balance sim (claude lane, C2). Reads the REAL Luau Config; no config edits.

Run: python tools/balance_sim.py [--seed N] [--json]      Report: docs/ECONOMY_CHECK.md (section "C2")
Same seed gives byte-identical output (checked by running twice and diffing).

From Config (parsed, so a price change shows up on the next run): Progression tier thresholds, Shops tool prices
and unlockTier, ToolLadder yield/stepsOff, Materials rawValue/weight, SalvageObjects stages/rewards/rare chances,
RegionLoot mixes, RegionEconomy richness and extras, Vehicles bed weight.
ASSUMED (not in Config; change here, measure in Studio): the ASSUMPTIONS block below. The [Pace] log wins.
Model: one player strips objects until the bed is full, drives, sells at rawValue, repeats. Tool yield scales
car wrecks only; region richness scales all common rewards (as RegionEconomy documents). Lifetime earned sets tier.
"""

import argparse
import json
import random
import re
import sys
from pathlib import Path

CFG = Path(__file__).resolve().parent.parent / "src" / "shared" / "Config"

# ---- ASSUMPTIONS (not in Config) ----
ASSUMPTIONS = {
    "step_s": 1.2,  # one dismantle step incl. prompt hold
    "walk_s_wreck": 12,  # moving to the next wreck
    "walk_s_small": 7,  # moving to the next small object
    "sell_s": 20,  # unload and sell
    "best_region_by_tier": ["Westfield", "Ironworks", "PineRidge", "OldSmokey", "Dustbowl", "Bogwater"],
    "round_trip_drive_s_by_tier": [30, 90, 150, 180, 240, 300],
    "truck_by_tier": ["StarterPickup", "HeavyPickup", "HeavyPickup", "HeavyPickup", "HeavyPickup", "HeavyPickup"],
    "start_coins": 0,
    "max_hours": 400,
}
# Bible section 3 targets, hours to reach tier N (low, high).
BIBLE = {1: (0.15, 0.25), 2: (0.9, 1.1), 3: (3.5, 4.0), 4: (9.0, 11.0), 5: (25.0, 30.0)}


def read(name):
    return (CFG / name).read_text(encoding="utf-8")


def tiers():
    s = read("Progression.luau")
    return {int(t): int(e) for t, e in re.findall(r"tier = (\d+),\s*earned = (\d+)", s)}


def shop_tools():
    out = {}
    for m in re.finditer(r'itemId = "(\w+)", kind = "Tool", price = (\d+)(?:, stock = "\w+", unlockTier = (\d+))?', re.sub(r"\s+", " ", read("Shops.luau"))):
        out[m.group(1)] = (int(m.group(2)), int(m.group(3) or 0))
    # multi-line entries (formatted by stylua) carry unlockTier on later lines
    flat = re.sub(r"\s+", " ", read("Shops.luau"))
    for m in re.finditer(r'itemId = "(\w+)", kind = "Tool", price = (\d+), stock = "\w+", unlockTier = (\d+)', flat):
        out[m.group(1)] = (int(m.group(2)), int(m.group(3)))
    return out


def ladder():
    s = read("ToolLadder.luau")
    return [(i, int(so), float(y)) for i, so, y in re.findall(r'id = "(\w+)", stepsOff = (\d+), yield = ([\d.]+)', s)]


def materials():
    flat = re.sub(r"\s+", " ", read("Materials.luau"))
    out = {}
    for m in re.finditer(r'id = "(\w+)", displayName = "[^"]*", category = "\w+", weight = (\d+), rawValue = (\d+)', flat):
        out[m.group(1)] = (int(m.group(3)), int(m.group(2)))
    return out


def objects():
    flat = re.sub(r"\s+", " ", read("SalvageObjects.luau"))
    rare_sets = {}
    for name in ("WRECK_RARE", "SMALL_RARE"):
        b = re.search(name + r" = \{(.*?)\} local", flat)
        rare_sets[name] = [(m, float(c)) for m, c in re.findall(r'material = "(\w+)", chance = ([\d.]+)', b.group(1))]
    out = {}
    for oid in ("Appliance", "MetalCrate", "ElectricalCabinet", "CarWreck"):
        b = re.search(r"\b" + oid + r" = \{ id = .*?(?= (?:Appliance|MetalCrate|ElectricalCabinet|CarWreck|PileupWreck) = \{ id|\} return)", flat)
        if not b:
            b = re.search(r"\b" + oid + r" = \{ id = .*", flat)
        txt = b.group(0)
        stages = int(re.search(r"stages = (\d+)", txt).group(1))
        resp = int(re.search(r"respawnSeconds = (\d+)", txt).group(1))
        rewards = [(m, int(a), int(z)) for m, a, z in re.findall(r'material = "(\w+)", min = (\d+), max = (\d+)', txt.split("respawnSeconds")[1])]
        rare = rare_sets["WRECK_RARE"] if "rareChances = WRECK_RARE" in txt else rare_sets["SMALL_RARE"] if "rareChances = SMALL_RARE" in txt else []
        out[oid] = {"stages": stages, "respawn": resp, "rewards": rewards, "rare": rare}
    return out


def loot():
    s = read("RegionLoot.luau")
    out = {}
    for name, body in re.findall(r"(\w+) = \{ ((?:\w+ = \d+,? ?)+)\}", re.sub(r"\s+", " ", s)):
        out[name] = {k: int(v) for k, v in re.findall(r"(\w+) = (\d+)", body)}
    return out


def richness():
    s = read("RegionEconomy.luau")
    block = s.split("RegionEconomy.RICHNESS = {")[1].split("}")[0]
    return {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", block)}


def extras():
    s = re.sub(r"\s+", " ", read("RegionEconomy.luau"))
    block = s.split("RegionEconomy.EXTRAS = {")[1].split("} :: ")[0]
    out = {}
    for region, body in re.findall(r"(\w+) = \{ (.*?) \} ,? ?(?=\w+ = \{|$)", block + " "):
        out[region] = {}
        for obj, mat, lo, hi in re.findall(r"(\w+) = \{ (\w+) = \{ (\d+), (\d+) \} \}", body):
            out[region].setdefault(obj, []).append((mat, int(lo), int(hi)))
    return out


def bed(vehicle):
    flat = re.sub(r"\s+", " ", read("Vehicles.luau"))
    m = re.search(r'id = "' + vehicle + r'".*?maxCargoWeight = (\d+)', flat)
    return int(m.group(1))


class Model:
    def __init__(self):
        self.tiers = tiers()
        self.tools = shop_tools()
        self.ladder = ladder()
        self.mat = materials()
        self.obj = objects()
        self.loot = loot()
        self.rich = richness()
        self.extras = extras()
        self.A = ASSUMPTIONS

    def rung_for(self, owned):
        best = (None, 0, 1.0)
        for r in self.ladder:
            if r[0] in owned:
                best = r
        return best

    def trip(self, rng, region, rung, cap, drive_s):
        """One haul: returns (coins, seconds, objects)."""
        mix = self.loot[region]
        kinds = sorted(mix)
        weights = [mix[k] for k in kinds]
        rich = self.rich.get(region, 1.0)
        _, off, yld = rung
        weight = value = 0.0
        secs = 0.0
        n = 0
        while True:
            kind = rng.choices(kinds, weights)[0]
            o = self.obj[kind]
            y = (yld if kind == "CarWreck" else 1.0) * rich
            haul = {}
            for mat, lo, hi in o["rewards"]:
                haul[mat] = haul.get(mat, 0) + rng.randint(lo, hi) * y
            for mat, lo, hi in self.extras.get(region, {}).get(kind, []):
                haul[mat] = haul.get(mat, 0) + rng.randint(lo, hi)
            for mat, chance in o["rare"]:
                if rng.random() < chance:
                    haul[mat] = haul.get(mat, 0) + 1
            w = sum(self.mat[m][1] * q for m, q in haul.items())
            v = sum(self.mat[m][0] * q for m, q in haul.items())
            steps = max(2, o["stages"] - off) if off else o["stages"]
            secs += steps * self.A["step_s"] + (self.A["walk_s_wreck"] if kind == "CarWreck" else self.A["walk_s_small"])
            n += 1
            if weight + w > cap:  # the last object only partly fits: take the share that fits
                share = max(0.0, (cap - weight) / w) if w else 0
                value += v * share
                weight = cap
                break
            weight += w
            value += v
        return value, secs + drive_s + self.A["sell_s"], n

    def run(self, seed):
        rng = random.Random(seed)
        A = self.A
        thr = self.tiers
        coins = float(A["start_coins"])
        earned = 0.0
        tier = 0
        t = 0.0
        owned = set()
        tier_at, buy_at = {}, {}
        truck_bought = False
        rate_log = {}
        while t < A["max_hours"] * 3600 and tier < max(thr):
            region = A["best_region_by_tier"][tier]
            truck = A["truck_by_tier"][tier] if (tier < 1 or truck_bought) else "StarterPickup"
            cap = bed(truck) * getattr(self, "bed_mult", 1.0)
            value, secs, n = self.trip(rng, region, self.rung_for(owned), cap, A["round_trip_drive_s_by_tier"][tier])
            t += secs
            coins += value
            earned += value
            rate_log.setdefault(tier, []).append(value / secs * 60)
            for k, e in thr.items():
                if earned >= e and tier < k:
                    tier = k
                    tier_at[k] = t / 3600
            # buy: HeavyPickup first at tier 1, then the next rung whenever unlocked and affordable
            if tier >= 1 and not truck_bought and coins >= 4000:
                coins -= 4000
                truck_bought = True
                buy_at["HeavyPickup"] = t / 3600
            for rid, _, _ in self.ladder:
                if rid in owned or rid not in self.tools:
                    continue
                price, need = self.tools[rid]
                if tier >= need and coins >= price:
                    coins -= price
                    owned.add(rid)
                    buy_at[rid] = t / 3600
                break  # one rung at a time, in ladder order
        per_tier = {k: sum(v) / len(v) for k, v in rate_log.items()}
        return tier_at, buy_at, per_tier


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=20261215)
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--bed-mult", type=float, default=1.0, help="sensitivity: scale every truck bed weight")
    ap.add_argument("--tiers", default="", help="override earned thresholds, e.g. 2=25000,3=90000,4=250000,5=600000 (copy only, no Config edit)")
    ap.add_argument("--runs", type=int, default=25, help="seeds seed..seed+runs-1, medians reported")
    args = ap.parse_args(argv)
    m = Model()
    m.bed_mult = args.bed_mult
    for part in filter(None, args.tiers.split(",")):
        k, v = part.split("=")
        m.tiers[int(k)] = int(v)
    results = [m.run(args.seed + i) for i in range(args.runs)]

    def med(xs):
        xs = sorted(xs)
        return xs[len(xs) // 2] if xs else None

    out = {"bed_mult": args.bed_mult, "seed": args.seed, "runs": args.runs, "assumptions": ASSUMPTIONS, "tier_hours": {}, "buy_hours": {}, "coins_per_min": {}, "outliers": []}
    for k in sorted(m.tiers):
        out["tier_hours"][k] = med([r[0][k] for r in results if k in r[0]])
    for rid in ["HeavyPickup"] + [r[0] for r in m.ladder]:
        out["buy_hours"][rid] = med([r[1][rid] for r in results if rid in r[1]])
    for k in range(len(ASSUMPTIONS["best_region_by_tier"])):
        out["coins_per_min"][k] = med([r[2][k] for r in results if k in r[2]])
    for k, (lo, hi) in BIBLE.items():
        h = out["tier_hours"].get(k)
        if h is None:
            out["outliers"].append(f"T{k} never reached in {ASSUMPTIONS['max_hours']} h (bible {lo}-{hi} h)")
        elif h < lo * 0.7 or h > hi * 1.3:
            out["outliers"].append(f"T{k} {h:.2f} h vs bible {lo}-{hi} h ({'fast' if h < lo else 'slow'} by x{(lo / h if h < lo else h / hi):.1f})")
    if args.json:
        print(json.dumps(out, indent=1, sort_keys=True))
        return 0
    print(f"seed {args.seed}, {args.runs} runs, medians, bed x{args.bed_mult}")
    print("tier  hours   bible       coins/min while at the tier")
    for k in sorted(m.tiers):
        h = out["tier_hours"][k]
        lo, hi = BIBLE[k]
        c = out["coins_per_min"].get(k - 1)
        print(f"T{k}    {h if h is None else round(h, 2):<7} {lo}-{hi:<8} {c if c is None else round(c)} (tier {k - 1} loop)")
    print("buys (hours, median):")
    for rid, h in out["buy_hours"].items():
        print(f"  {rid:<20} {h if h is None else round(h, 2)}")
    print("coins/min per tier loop:", {k: (None if v is None else round(v)) for k, v in out["coins_per_min"].items()})
    print("outliers:" if out["outliers"] else "outliers: none")
    for o in out["outliers"]:
        print("  -", o)
    return 0


if __name__ == "__main__":
    sys.exit(main())
