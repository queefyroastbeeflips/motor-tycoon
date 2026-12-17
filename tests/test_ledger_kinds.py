"""C177: every literal kind passed to Ledger.source / Ledger.sink in src is listed in Ledger.KINDS."""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class LedgerKindsTest(unittest.TestCase):
    def test_kinds_listed(self):
        led = open(os.path.join(ROOT, "src", "server", "Services", "Ledger.luau"), encoding="utf-8").read()
        block = led[led.index("Ledger.KINDS = {"):]
        block = block[: block.index("\n}")]
        known = set(re.findall(r"^\s*(\w+) = ", block, re.M))
        self.assertGreater(len(known), 10)
        used = {}
        for p in glob.glob(os.path.join(ROOT, "src", "**", "*.luau"), recursive=True):
            for m in re.finditer(r'Ledger\.(?:source|sink)\(\s*[\w.]+,\s*"(\w+)"', open(p, encoding="utf-8").read()):
                used.setdefault(m.group(1), os.path.basename(p))
        self.assertGreater(len(used), 5)
        missing = {k: v for k, v in used.items() if k not in known}
        self.assertEqual(missing, {}, "Ledger kinds used but not in KINDS")


if __name__ == "__main__":
    unittest.main()
