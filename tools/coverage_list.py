#!/usr/bin/env python3
"""Service coverage listing (claude C24). A service counts as covered when some test loads it by name
(`"Name"` in a tests/*.luau file) or mentions it. Also lists tests with no check( call or only constant-true checks.

  python tools/coverage_list.py [--strict]   --strict exits 1 on a test that cannot fail
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def report():
    tests = {p.name: p.read_text(encoding="utf-8", errors="replace") for p in (ROOT / "tests").glob("test_*.luau")}
    blob = "\n".join(tests.values())
    services = sorted(p.stem for p in (ROOT / "src/server/Services").glob("*.luau"))
    rows = []
    for s in services:
        n = sum(1 for t in tests.values() if re.search(rf"\b{s}\b", t))
        rows.append((s, n))
    weak = []
    for name, t in tests.items():
        checks = re.findall(r"check\(([^\n]*)", t)
        if not checks:
            weak.append((name, "no check( call"))
        elif all(re.match(r"\s*true\s*,", c) for c in checks):
            weak.append((name, "only constant-true checks"))
    return rows, weak, blob


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    rows, weak, _ = report()
    unc = [s for s, n in rows if n == 0]
    print(f"{len(rows)} services, {len(rows) - len(unc)} mentioned by a test, {len(unc)} not")
    for s in unc:
        print("  untested:", s)
    print("tests that cannot fail:" if weak else "tests that cannot fail: none")
    for n, why in weak:
        print("  -", n, why)
    return 1 if (weak and "--strict" in argv) else 0


if __name__ == "__main__":
    sys.exit(main())
