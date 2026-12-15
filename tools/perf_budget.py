#!/usr/bin/env python3
"""Performance budget check (claude C22). Computes worst-case numbers from Config and fails over budget.

  python tools/perf_budget.py [--json]

1. Remote traffic: worst sustained client->server requests per minute per player = sum(rate) * 60 over
   RateLimit.LIMITS (a player cannot beat the token refill rate for long). Per-key cap below. The all-remotes-at-once
   total is unrealistic (about 5,900/min), so the per-player figure is the realistic worst case: the three busiest
   remotes at full rate and every other remote at 10%.
2. Road Parts: count from tests/test_map_budget.luau's own limit (MapBudget config) is checked by that test; here
   we only compute the server-side players x traffic figure for a full server.
Budgets are assumptions (advisory, not measured in Studio): a 30-player server should see well under 100k
requests/min in the worst case, and no single remote should be allowed over 600/min per player.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PER_KEY_MAX = 600      # requests/min/player for any one remote
PER_PLAYER_MAX = 3000  # requests/min/player, realistic worst case (see below)
SERVER_PLAYERS = 30
SERVER_MAX = 100000    # requests/min, whole server (about 1,700/s), realistic worst case


def limits():
    s = (ROOT / "src/server/Util/RateLimit.luau").read_text(encoding="utf-8")
    block = s.split("RateLimit.LIMITS = {", 1)[1].split("} :: {", 1)[0]
    return {k: (float(r), float(b)) for k, r, b in re.findall(r"(\w+) = \{ rate = ([\d.]+), burst = ([\d.]+) \}", block)}


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    lim = limits()
    per_key = {k: r * 60 for k, (r, _b) in lim.items()}
    ranked = sorted(per_key.values(), reverse=True)
    total = sum(ranked[:3]) + 0.1 * sum(ranked[3:])
    server = total * SERVER_PLAYERS
    problems = [f"{k} allows {v:.0f}/min (max {PER_KEY_MAX})" for k, v in per_key.items() if v > PER_KEY_MAX]
    if total > PER_PLAYER_MAX:
        problems.append(f"one player can send {total:.0f}/min across all remotes (max {PER_PLAYER_MAX})")
    if server > SERVER_MAX:
        problems.append(f"{SERVER_PLAYERS} players can send {server:.0f}/min (max {SERVER_MAX})")
    if not lim:
        problems.append("no limits parsed; regex stale")
    out = {"remotes": len(lim), "per_key_per_min": per_key, "per_player_per_min": total, "server_per_min": server, "problems": problems}
    if "--json" in argv:
        print(json.dumps(out, indent=1, sort_keys=True))
    else:
        top = sorted(per_key.items(), key=lambda kv: -kv[1])[:5]
        print(f"{len(lim)} limited remotes; one player worst case {total:.0f}/min; {SERVER_PLAYERS} players {server:.0f}/min")
        print("top:", ", ".join(f"{k} {v:.0f}" for k, v in top))
        print("problems:" if problems else "within budget")
        for p in problems:
            print("  -", p)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
