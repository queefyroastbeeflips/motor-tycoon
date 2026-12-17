"""C166: the 30 plate spots in World/Plates.luau are well formed (server file, so read as text)."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = (ROOT / "src/server/World/Plates.luau").read_text(encoding="utf-8")
MAP = (-2400, 2400, -500, 3400)  # Regions.MAP


def spots():
    body = SRC[SRC.index("local SPOTS") :]
    out = []
    for block in re.split(r"\n\t\{\n", body)[1:]:
        block = block.split("\n\t},")[0]
        f = {k: v.strip('"') for k, v in re.findall(r"\t\t(\w+) = (.+),\r?$", block, re.M)}
        out.append(f)
    return out


class Plates(unittest.TestCase):
    def test_thirty_unique_ids_in_order(self):
        ids = [s["id"] for s in spots()]
        self.assertEqual(ids, [f"P{i:02d}" for i in range(1, 31)])

    def test_names_unique_and_hints_present(self):
        ss = spots()
        names = [s["name"] for s in ss]
        self.assertEqual(len(set(names)), len(names), "duplicate plate name")
        self.assertTrue(all(len(s["hint"]) > 8 for s in ss), "empty hint")

    def test_inside_map(self):
        for s in spots():
            x, z = float(s["x"]), float(s["z"])
            self.assertTrue(MAP[0] <= x <= MAP[1] and MAP[2] <= z <= MAP[3], s["id"] + " outside the map")

    def test_no_two_plates_on_one_spot(self):
        pts = [(float(s["x"]), float(s["z"])) for s in spots()]
        for i, a in enumerate(pts):
            for b in pts[i + 1 :]:
                self.assertGreater(abs(a[0] - b[0]) + abs(a[1] - b[1]), 10, "plates overlap")


if __name__ == "__main__":
    unittest.main()
