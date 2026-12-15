"""Ledger completeness (claude C13): every literal kind used at a Ledger.source/sink call site in src/ must be in
Ledger.KINDS, in the offline kind list of tests/test_ledger.luau, and named in docs/REVIEWS.md. Run:
python -m unittest tests/test_ledger_kinds.py (or python tests/test_ledger_kinds.py)."""

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CALL = re.compile(r"Ledger\.(?:source|sink)\(\s*[^,()]+,\s*\"([A-Za-z_]+)\"")


def text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def used_kinds() -> set:
    out = set()
    for f in (ROOT / "src").rglob("*.luau"):
        out.update(CALL.findall(text(f)))
    return out


def declared_kinds() -> set:
    src = text(ROOT / "src/server/Services/Ledger.luau")
    block = src.split("Ledger.KINDS = {", 1)[1].split("} ::", 1)[0]
    return set(re.findall(r"^\s*([a-z_]+)\s*=", block, re.M))


class LedgerKinds(unittest.TestCase):
    def test_found_call_sites(self):
        self.assertGreaterEqual(len(used_kinds()), 15, "call-site scan found too few kinds; regex stale?")

    def test_every_used_kind_is_declared(self):
        self.assertEqual(sorted(used_kinds() - declared_kinds()), [])

    def test_every_declared_kind_is_in_the_ledger_test(self):
        body = text(ROOT / "tests/test_ledger.luau")
        missing = [k for k in sorted(used_kinds()) if f'"{k}"' not in body]
        self.assertEqual(missing, [], "add these kinds to the list in tests/test_ledger.luau")

    def test_every_used_kind_is_in_reviews(self):
        body = text(ROOT / "docs/REVIEWS.md")
        missing = [k for k in sorted(used_kinds()) if not re.search(rf"\b{k}\b", body)]
        self.assertEqual(missing, [], "name these kinds in docs/REVIEWS.md (C6 section)")


if __name__ == "__main__":
    unittest.main()
