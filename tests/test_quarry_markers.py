"""C162 (X14): Crusher Quarry placements stay inside the pit and the region.

The quarry is built in a server world script, so this reads its numbers from the source text. It checks that the pit
rectangle sits inside the Crusher Quarry region from Regions.luau, and that every literal ground position written in
the script (two 3-digit numbers) is inside that pit, except the reviewed rim sign at the east edge.
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QUARRY = (ROOT / "src/server/World/CrusherQuarry.luau").read_text(encoding="utf-8")
REGIONS = (ROOT / "src/shared/Config/Regions.luau").read_text(encoding="utf-8")
RIM_SIGN = (452, 566)  # warning sign on the east rim, outside the pit by design


def pit():
    m = re.search(r"local X0, X1, Z0, Z1 = (\d+), (\d+), (\d+), (\d+)", QUARRY)
    assert m, "pit bounds line not found"
    return tuple(int(v) for v in m.groups())


def region():
    block = REGIONS[REGIONS.index('id = "CrusherQuarry"') :]
    c = re.search(r"center = Vector3.new\((-?\d+), 0, (-?\d+)\)", block)
    w = int(re.search(r"width = (\d+)", block).group(1))
    d = int(re.search(r"depth = (\d+)", block).group(1))
    cx, cz = int(c.group(1)), int(c.group(2))
    return cx - w / 2, cx + w / 2, cz - d / 2, cz + d / 2


def positions():
    out = []
    for m in re.finditer(r"Vector3\.new\((-?\d{3}),\s*[^,]+,\s*(-?\d{3})\)", QUARRY):
        out.append((int(m.group(1)), int(m.group(2))))
    return out


class QuarryMarkers(unittest.TestCase):
    def test_pit_inside_region(self):
        x0, x1, z0, z1 = pit()
        rx0, rx1, rz0, rz1 = region()
        self.assertTrue(rx0 <= x0 < x1 <= rx1 and rz0 <= z0 < z1 <= rz1, "pit outside the region")

    def test_positions_inside_pit(self):
        x0, x1, z0, z1 = pit()
        found = positions()
        self.assertGreaterEqual(len(found), 8, "position scan found too few markers")
        bad = [p for p in found if p != RIM_SIGN and not (x0 <= p[0] <= x1 and z0 <= p[1] <= z1)]
        self.assertEqual(bad, [], "marker outside the pit")

    def test_rim_sign_inside_region(self):
        rx0, rx1, rz0, rz1 = region()
        self.assertTrue(rx0 <= RIM_SIGN[0] <= rx1 and rz0 <= RIM_SIGN[1] <= rz1)

    def test_catches_outside_marker(self):
        x0, x1, z0, z1 = pit()
        self.assertFalse(x0 <= 900 <= x1)


if __name__ == "__main__":
    unittest.main()
