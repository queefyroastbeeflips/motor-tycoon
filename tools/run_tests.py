#!/usr/bin/env python3
"""Offline checks, no Studio needed:
  1. every script compiles
  2. no NEW type-check messages compared with tools/analyze_baseline.txt (catches bad require paths, typos)
  3. tests/*.luau run against the real modules

Setup: bash tools/setup_tools.sh, then python3 tools/run_tests.py. Tools are looked up in .tools, LUAU_DIR, then PATH.
--require-types fails if the type checker is missing (CI). --update-baseline accepts the current messages.
--test test_guide.luau runs just that logic test, without the full compile and type checks.
Tests use fake Roblox services, so they prove logic only, never that something works in a real server.
"""
import argparse, glob, os, pathlib, re, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent


BASELINE = ROOT / "tools/analyze_baseline.txt"


def find(name):
    for d in (str(ROOT / ".tools"), os.environ.get("LUAU_DIR")):
        if d and shutil.which(name, path=d):
            return shutil.which(name, path=d)
    return shutil.which(name)


def tool(name):
    return find(name) or sys.exit(f"{name} not found. Run: bash tools/setup_tools.sh")


def require_cycles(root):
    """Files that require each other at the top level make Roblox error at startup. Requires inside functions are fine."""
    modules = {f.stem: f for f in root.glob("src/**/*.luau") if not f.name.endswith((".server.luau", ".client.luau"))}
    graph = {}
    for name, f in modules.items():
        # A top-level statement starts in column one; StyLua indents everything inside a function.
        text = re.sub(r"--[^\n]*", "", f.read_text(encoding="utf-8"))
        deps = set()
        for statement in re.findall(r"^(?:local [^\n=]+= *)?require\b((?:[^\n]*)(?:\n[\t )][^\n]*)*)", text, re.M):
            words = re.findall(r"[A-Za-z_]\w*", statement)
            deps |= {w for w in words if w in modules and w != name}
        graph[name] = deps
    cycles, done = set(), set()

    def walk(node, path):
        if node in path:
            loop = path[path.index(node):]
            start = loop.index(min(loop))
            cycles.add(" -> ".join(loop[start:] + loop[:start] + [loop[start]]))
            return
        if node in done:
            return
        for dep in sorted(graph[node]):
            walk(dep, path + [node])
        done.add(node)

    for node in sorted(graph):
        walk(node, [])
    return sorted(cycles)


def type_check(update, required):
    """Returns the number of failures. Line numbers are dropped so unrelated edits do not trip it."""
    lsp, rojo = find("luau-lsp"), find("rojo")
    types = ROOT / ".tools/globalTypes.d.luau"
    if not (lsp and rojo and types.exists()):
        print("types: SKIPPED (run bash tools/setup_tools.sh)")
        return 1 if required or update else 0
    with tempfile.TemporaryDirectory() as tmp:
        sourcemap = os.path.join(tmp, "sourcemap.json")
        subprocess.run([rojo, "sourcemap", "default.project.json", "-o", sourcemap], cwd=ROOT, check=True,
                       capture_output=True)
        r = subprocess.run([lsp, "analyze", f"--sourcemap={sourcemap}", f"--definitions={types}", "src"],
                           cwd=ROOT, capture_output=True, text=True, timeout=600)
    found = set()
    for line in (r.stdout + r.stderr).splitlines():
        # The Windows analyzer prints backslashes in paths. The baseline uses slashes.
        path, separator, diagnostic = line.partition(" [game/")
        if separator:
            line = path.replace("\\", "/") + separator + diagnostic
        m = re.match(r"(?:.*?/)?(src/[^ ]+) \[[^\]]*\]\(\d+,\d+\): (.*)", line)
        # The cycle notice names whichever modules were visited first, so it is not stable.
        if m and "Cyclic dependencies" not in m.group(2):
            found.add(m.group(1) + " | " + m.group(2).strip()[:160])
    if not found and r.returncode:
        print("types: the checker failed to run\n" + (r.stdout + r.stderr)[-2000:])
        return 1
    if update:
        BASELINE.write_text("\n".join(sorted(found)) + "\n", encoding="utf-8")
        print(f"types: baseline written, {len(found)} known messages")
        return 0
    new = sorted(found - set(BASELINE.read_text(encoding="utf-8").splitlines()))
    for n in new:
        print("NEW TYPE MESSAGE", n)
    print(f"types: {len(new)} new")
    return len(new)


def main():
    tests = sorted(ROOT.glob("tests/test_*.luau"))
    parser = argparse.ArgumentParser()
    parser.add_argument("--test", action="append", choices=[test.name for test in tests])
    parser.add_argument("--require-types", action="store_true")
    parser.add_argument("--update-baseline", action="store_true")
    args = parser.parse_args()
    if args.test and (args.require_types or args.update_baseline):
        parser.error("--test runs logic only and cannot be combined with type-check options")
    luau = tool("luau")
    sources = sorted(ROOT.glob("src/**/*.luau"))
    broken = 0
    if not args.test:
        compiler = tool("luau-compile")
        for f in sources:
            r = subprocess.run([compiler, "--null", str(f)], capture_output=True, text=True)
            if r.returncode:
                broken += 1
                print("COMPILE FAIL", f.relative_to(ROOT), r.stdout + r.stderr)
        print(f"compile: {len(sources) - broken} ok, {broken} failed")

    # The CLI cannot read files, so every module is wrapped in a function and glued in front of each test.
    modules = []
    for f in sources:
        if f.name.endswith((".server.luau", ".client.luau")):
            continue
        body = re.sub(r"^export type", "type", f.read_text(encoding="utf-8"), flags=re.M)
        body = re.sub(r"^--!.*$", "", body, flags=re.M)
        modules.append(f'SOURCES["{f.stem}"] = function(require, game, script)\n{body}\nend\n')
    prelude = "local SOURCES = {}\n" + "".join(modules) + (ROOT / "tests/harness.luau").read_text()

    failed = broken
    if args.test:
        tests = [test for test in tests if test.name in args.test]
    else:
        loops = require_cycles(ROOT)
        for loop in loops:
            print("REQUIRE CYCLE", loop)
        print(f"require cycles: {len(loops)}")
        failed += len(loops) + type_check(args.update_baseline, args.require_types)
    for test in tests:
        with tempfile.TemporaryDirectory() as tmp:
            path = pathlib.Path(tmp) / test.name
            path.write_text(prelude + test.read_text(), encoding="utf-8")
            r = subprocess.run([luau, str(path)], capture_output=True, text=True, timeout=60)
        ok = r.returncode == 0
        failed += not ok
        print(("PASS " if ok else "FAIL ") + test.name)
        if not ok:
            print((r.stdout + r.stderr)[-3000:])
    sys.exit(1 if failed else 0)


main()
