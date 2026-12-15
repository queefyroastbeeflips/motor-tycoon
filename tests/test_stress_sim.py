"""C43: the stress sim is deterministic for a seed, covers 30 days for 3 styles, and a bigger grind never ends behind."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import stress_sim as ss  # noqa: E402


class StressSim(unittest.TestCase):
    def test_deterministic(self):
        self.assertEqual(ss.simulate("regular", 7, 10), ss.simulate("regular", 7, 10))

    def test_shape(self):
        for style in ss.STYLES:
            log = ss.simulate(style, 20261215, 30)
            self.assertEqual(len(log), 30)
            self.assertEqual([r["day"] for r in log], list(range(1, 31)))
            self.assertTrue(all(r["cash"] >= 0 for r in log))

    def test_more_play_never_ends_lower(self):
        end = {s: ss.simulate(s, 20261215, 30)[-1]["tier"] for s in ss.STYLES}
        self.assertLessEqual(end["casual"], end["regular"])
        self.assertLessEqual(end["regular"], end["grinder"])


if __name__ == "__main__":
    unittest.main()
