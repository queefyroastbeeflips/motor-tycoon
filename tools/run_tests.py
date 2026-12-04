#!/usr/bin/env python3
"""Offline checks, no Studio needed: compile every script, then run tests/*.luau against the real modules.

Needs the Luau command line tools (github.com/luau-lang/luau releases). Set LUAU_DIR or put them on PATH.
These use fake Roblox services, so they prove logic only, never that something works in a real server.
"""
import glob, os, pathlib, re, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent


def tool(name):
    d = os.environ.get("LUAU_DIR")
    found = shutil.which(name, path=d) if d else shutil.which(name)
    if not found:
        sys.exit(f"{name} not found. Set LUAU_DIR to the folder holding the Luau tools.")
    return found


def main():
    luau, compiler = tool("luau"), tool("luau-compile")
    sources = sorted(ROOT.glob("src/**/*.luau"))
    broken = 0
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
    for test in sorted(ROOT.glob("tests/test_*.luau")):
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
