#!/usr/bin/env python3
"""One command for every release check, same steps as .github/workflows/check.yml.

  python tools/check_all.py            run everything, print a summary, exit 1 if any step failed
  python tools/check_all.py --quick    skip the slow logic tests (format, lint, build, audits only)
  python tools/check_all.py --verbose  print each step's output as it runs

A tool that is not installed is reported as SKIP (not a pass); --strict turns SKIP into a failure.
Works on Windows and Linux. Output files go to a temp folder, never into the repo.
"""
import argparse
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def run(cmd, timeout=900):
    try:
        p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=timeout)
        return p.returncode, (p.stdout or "") + (p.stderr or "")
    except FileNotFoundError:
        return None, f"{cmd[0]} not found"
    except subprocess.TimeoutExpired:
        return 124, f"timed out after {timeout}s"


def tool(name):
    return shutil.which(name)


def step_stylua():
    if not tool("stylua"):
        return None, "stylua not installed (rokit install)"
    return run(["stylua", "--check", "src"])


def step_selene():
    if not tool("selene"):
        return None, "selene not installed (rokit install)"
    if not (ROOT / "roblox.yml").exists():
        code, out = run(["selene", "generate-roblox-std"])
        if code != 0:
            return code, out
    return run(["selene", "src"])


def step_rojo():
    if not tool("rojo"):
        return None, "rojo not installed (rokit install)"
    out_file = Path(tempfile.gettempdir()) / "MotorTycoon_check_all.rbxlx"
    code, out = run(["rojo", "build", "default.project.json", "-o", str(out_file)])
    out_file.unlink(missing_ok=True)
    return code, out


def step_remote_audit():
    """Every file that handles OnServerEvent must use RateLimit."""
    bad = []
    for f in (ROOT / "src" / "server").rglob("*.luau"):
        text = f.read_text(encoding="utf-8", errors="replace")
        if "OnServerEvent" in text and "RateLimit" not in text:
            bad.append(str(f.relative_to(ROOT)))
    return (1, "no RateLimit in: " + ", ".join(bad)) if bad else (0, "ok")


def step_money_audit():
    """data.money may only change in Ledger (Studio-only hooks in DataService and WorldService are allowed)."""
    pat = re.compile(r"\.money *[+-]?= ")
    allowed = {"Ledger.luau", "DataService.luau", "WorldService.luau"}
    hits = []
    for f in (ROOT / "src").rglob("*.luau"):
        if f.name in allowed:
            continue
        for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if pat.search(line):
                hits.append(f"{f.relative_to(ROOT)}:{n}: {line.strip()}")
    return (1, "money changed outside Ledger:\n" + "\n".join(hits)) if hits else (0, "ok")


def step_remotes_doc():
    """C77: every name in Remotes.NAMES is in docs/REMOTES.md, and none is named like a debug tool."""
    names = re.findall(r'^\t"(\w+)",', (ROOT / "src/shared/Remotes.luau").read_text(encoding="utf-8"), re.M)
    doc = (ROOT / "docs/REMOTES.md").read_text(encoding="utf-8")
    bad = [n for n in names if n not in doc]
    dev = [n for n in names if re.search(r"debug|dev|admin|cheat|give", n, re.I)]
    out = []
    if bad:
        out.append("remotes missing from docs/REMOTES.md: " + ", ".join(bad))
    if dev:
        out.append("debug-looking remote names: " + ", ".join(dev))
    return (1, "\n".join(out)) if out else (0, f"ok ({len(names)} remotes)")


def step_remote_coverage():
    """C138: every client to server remote has a RateLimit key, a REMOTES.md table row, a RateLimit.allow call and a test."""
    server = ROOT / "src" / "server"
    handled = set()
    allowed = set()
    for f in server.rglob("*.luau"):
        text = f.read_text(encoding="utf-8", errors="replace")
        handled.update(re.findall(r'get\("(\w+)"\)\s*\.OnServer(?:Event|Invoke)', text))
        allowed.update(re.findall(r'RateLimit\.allow\(\s*\w+,\s*"(\w+)"', text))
    limits = set(re.findall(r"^\s+(\w+) = \{ rate", (server / "Util/RateLimit.luau").read_text(encoding="utf-8"), re.M))
    rows = set(re.findall(r"^\| (\w+) \|", (ROOT / "docs/REMOTES.md").read_text(encoding="utf-8"), re.M))
    tests = chr(10).join(p.read_text(encoding="utf-8", errors="replace") for p in (ROOT / "tests").glob("*.luau"))
    out = []
    for name in sorted(handled):
        gaps = []
        if name not in limits:
            gaps.append("no RateLimit.LIMITS key")
        if name not in allowed:
            gaps.append("no RateLimit.allow call")
        if name not in rows:
            gaps.append("no docs/REMOTES.md row")
        if name not in tests:
            gaps.append("not named in any test")
        if gaps:
            out.append(f"{name}: " + ", ".join(gaps))
    return (1, chr(10).join(out)) if out else (0, f"ok ({len(handled)} remotes)")


def step_flags_doc():
    """C139: every flag in Flags.luau is named in docs/LAUNCH.md."""
    src = (ROOT / "src/server/Flags.luau").read_text(encoding="utf-8")
    start = src.index("boolean } = {")
    body = src[start : src.index(chr(10) + "}", start)]
    names = re.findall(r"^\s+(\w+) = (?:true|false)", body, re.M)
    doc = (ROOT / "docs/LAUNCH.md").read_text(encoding="utf-8")
    missing = [n for n in names if f"`{n}`" not in doc]
    return (1, "flags missing from docs/LAUNCH.md: " + ", ".join(missing)) if missing else (0, f"ok ({len(names)} flags)")


def step_py_tests():
    """C162/C165: the source-reading python tests (quarry markers, service loop budget)."""
    return run([sys.executable, "-m", "unittest", "tests.test_quarry_markers", "tests.test_service_loops", "tests.test_plates", "tests.test_reduced_motion", "tests.test_remote_use", "tests.test_print_tags", "tests.test_flag_use", "tests.test_docs_remotes", "tests.test_ledger_kinds"])


def step_tests():
    return run([sys.executable, "tools/run_tests.py", "--require-types"], timeout=1500)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--quick", action="store_true", help="skip the logic tests")
    ap.add_argument("--strict", action="store_true", help="a missing tool counts as a failure")
    ap.add_argument("--verbose", action="store_true")
    args = ap.parse_args()

    steps = [
        ("stylua format", step_stylua),
        ("selene lint", step_selene),
        ("rojo build", step_rojo),
        ("remote rate-limit audit", step_remote_audit),
        ("money only via Ledger", step_money_audit),
        ("remotes documented", step_remotes_doc),
        ("remote coverage", step_remote_coverage),
        ("flags in launch plan", step_flags_doc),
        ("source-reading tests", step_py_tests),
    ]
    if not args.quick:
        steps.append(("compile + types + tests", step_tests))

    results = []
    for name, fn in steps:
        code, out = fn()
        status = "SKIP" if code is None else ("PASS" if code == 0 else "FAIL")
        results.append((name, status, code, out))
        print(f"[{status}] {name}", flush=True)
        if args.verbose or status == "FAIL":
            tail = "\n".join(out.strip().splitlines()[-25:])
            if tail:
                print("      " + tail.replace("\n", "\n      "))

    failed = [r for r in results if r[1] == "FAIL"]
    skipped = [r for r in results if r[1] == "SKIP"]
    print(f"\n{len(results) - len(failed) - len(skipped)} passed, {len(failed)} failed, {len(skipped)} skipped")
    sys.exit(1 if failed or (args.strict and skipped) else 0)


if __name__ == "__main__":
    main()
