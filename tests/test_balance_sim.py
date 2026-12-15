"""Economy drift guard (claude C27): the balance sim with a fixed seed must give identical output twice."""
import subprocess
import sys
import unittest
from pathlib import Path

SIM = Path(__file__).resolve().parent.parent / "tools" / "balance_sim.py"


def run(*args):
    r = subprocess.run([sys.executable, str(SIM), "--seed", "20261215", *args], capture_output=True, text=True, timeout=240)
    return r.returncode, r.stdout


class BalanceSimDeterministic(unittest.TestCase):
    def test_same_seed_same_output(self):
        a, b = run(), run()
        self.assertEqual(a[0], 0)
        self.assertTrue(a[1].strip())
        self.assertEqual(a, b)

    def test_tiers_override_changes_output(self):
        base = run()[1]
        alt = run("--tiers", "2=25000,3=90000,4=250000,5=500000")[1]
        self.assertNotEqual(base, alt)


if __name__ == "__main__":
    unittest.main()
