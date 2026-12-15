#!/usr/bin/env python3
"""C44: Update 3 content table check. Lists gaps; never edits anything.
Checks: every vehicle in Config/Vehicles has an icon key (client/IconSheet), a shop entry or a documented reason,
a tow rating if it tows; every region has economy, loot, tagline and atmosphere rows; roster tow vehicles missing from Config.
Regex based on the file layout, so it is advisory."""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
C = ROOT / "src/shared/Config"


def read(p):
    return Path(p).read_text(encoding="utf-8")


def gaps():
    out = []
    veh = read(C / "Vehicles.luau")
    ids = re.findall(r'^\t([A-Za-z0-9]+) = \{\n\t\tid = "\1"', veh, re.M)
    icons = read(ROOT / "src/client/IconSheet.luau")
    shops = read(C / "Shops.luau")
    tow = read(C / "TowRules.luau")
    for v in ids:
        if not re.search(rf"\b{v} = \"", icons):
            out.append(f"vehicle {v}: no icon key in IconSheet")
        if f'itemId = "{v}"' not in shops and v != "StarterPickup":
            out.append(f"vehicle {v}: not sold in Shops")
        m = re.search(rf'\t{v} = \{{\n(.*?)\n\t\}},', veh, re.S)
        if m and "canTow = true" in m.group(1) and not re.search(rf"\b{v} = \d", tow):
            out.append(f"vehicle {v}: canTow but no TowRules hook range")
    regs = re.findall(r'^\t\tid = "([A-Za-z]+)",', read(C / "Regions.luau"), re.M)
    for fname in ("RegionEconomy", "RegionLoot", "RegionTaglines", "RegionAtmosphere"):
        txt = read(C / f"{fname}.luau")
        for r in regs:
            if not re.search(rf'\b{r}\b', txt):
                out.append(f"region {r}: missing from {fname}")
    roster = read(ROOT / "docs/DESIGN/VEHICLE_ROSTER.md")
    for line in roster.splitlines():
        cells = [c.strip() for c in line.strip("|").split("|")]
        if len(cells) >= 6 and cells[2].isdigit() and int(cells[2]) >= 4 and "tier" not in cells[0].lower():
            name = re.sub(r"\s*\(.*\)", "", cells[0]).replace(" ", "")
            if name and name not in ids:
                out.append(f"roster tow>=4 not in Config: {cells[0]} (tier {cells[5]})")
    return out, ids, regs


if __name__ == "__main__":
    g, ids, regs = gaps()
    print(f"{len(ids)} vehicles, {len(regs)} regions, {len(g)} gaps")
    for x in g:
        print(" -", x)
    sys.exit(0)
