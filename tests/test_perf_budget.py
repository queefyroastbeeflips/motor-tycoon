"""C22: the perf budget script passes on the current Config and fails when a limit is raised."""
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import perf_budget  # noqa: E402


class PerfBudget(unittest.TestCase):
    def test_current_config_within_budget(self):
        self.assertEqual(perf_budget.main([]), 0)

    def test_parses_all_remotes(self):
        self.assertGreaterEqual(len(perf_budget.limits()), 28)

    def test_over_budget_is_caught(self):
        orig = perf_budget.limits
        perf_budget.limits = lambda: {"Spam": (100.0, 5.0)}
        try:
            self.assertEqual(perf_budget.main([]), 1)
        finally:
            perf_budget.limits = orig


if __name__ == "__main__":
    unittest.main()
