"""C165: loop budget for server services. No per-frame hooks, and every `while` loop waits at least 1 second.

A sweep that runs more often than once a second, or on every frame, would eat server time as players grow.
Allowlisted files keep an older, reviewed loop.
"""
import re
import unittest
from pathlib import Path

SERVICES = Path(__file__).resolve().parent.parent / "src" / "server" / "Services"
FRAME_HOOKS = re.compile(r"\b(Heartbeat|RenderStepped|PreSimulation|PostSimulation|Stepped)\b")
WAIT = re.compile(r"(?:task[.])?wait[(][ ]*([A-Za-z_0-9.]*)[ ]*[)]|:Wait[(][)]")
ALLOW_FRAME = {"VehicleService.luau"}  # reviewed: seat input must run every Heartbeat
# `while true do` loops that end by break (bounded by data), not by waiting.
ALLOW_NOWAIT = {"LegendQuestService.luau"}
ALLOW_FAST = {  # reviewed older loops under 1 s; none are Season 1 services
    "WorldService.luau",  # 0.5 s stat mirror per player
    "LightingService.luau",  # 0.5 s clock
    "TowService.luau",  # 0.5 s tow step
    "PlotService.luau",  # 0.15 s fan spin on working machines: the heaviest, first candidate if profiling shows load
}


class ServiceLoops(unittest.TestCase):
    def test_no_frame_hooks(self):
        bad = [p.name for p in SERVICES.glob("*.luau") if p.name not in ALLOW_FRAME and FRAME_HOOKS.search(p.read_text(encoding="utf-8"))]
        self.assertEqual(bad, [], "per-frame hook in server service")

    def test_while_loops_wait_a_second(self):
        bad = []
        for p in SERVICES.glob("*.luau"):
            lines = p.read_text(encoding="utf-8").splitlines()
            for i, line in enumerate(lines):
                if re.match(r"[ 	]*while (true|[A-Za-z_.]+[.]Parent) do", line) and p.name not in ALLOW_NOWAIT | ALLOW_FAST:
                    indent = line[: len(line) - len(line.lstrip())]
                    stop = i + 40
                    for j in range(i + 1, len(lines)):
                        if lines[j].rstrip() == indent + "end":
                            stop = j
                            break
                    body = "\n".join(lines[i : stop + 1])
                    waits = [m.group(1) for m in WAIT.finditer(body)]
                    if not waits:
                        bad.append(f"{p.name}:{i + 1} no wait")
                    elif all(re.fullmatch(r"[0-9.]+", w or "") is not None and float(w) < 1 for w in waits):
                        bad.append(f"{p.name}:{i + 1} wait under 1s")
        self.assertEqual(bad, [], "busy loop in server service")

    def test_season1_sweeps_are_slow(self):
        """C165: Season 1 sweeps (crew wages, car show board, happenings, legend contract) wait 5 s or more per pass."""
        names = ["YardCrewService", "CarShowService", "HappeningsService", "LegendContractService", "TimeTrialService", "CosmeticTrackService"]
        bad = []
        for name in names:
            lines = (SERVICES / (name + ".luau")).read_text(encoding="utf-8").splitlines()
            for i, line in enumerate(lines):
                if re.match(r"[ 	]*while true do", line):
                    body = chr(10).join(lines[i : i + 30])
                    nums = [float(m.group(1)) for m in re.finditer(r"wait[(]([0-9.]+)[)]", body)]
                    if not nums or max(nums) < 5:
                        bad.append(f"{name}:{i + 1}")
        self.assertEqual(bad, [], "Season 1 sweep waits under 5 s")

    def test_checker_catches_busy_loop(self):
        body = "while true do\n  x = x + 1\nend"
        self.assertEqual([m.group(1) for m in WAIT.finditer(body)], [])


if __name__ == "__main__":
    unittest.main()
