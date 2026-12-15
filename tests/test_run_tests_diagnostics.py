"""Offline check of the type-diagnostic parser in tools/run_tests.py.

Run: python tests/test_run_tests_diagnostics.py   (or pytest)
"""

import importlib.util
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("run_tests", ROOT / "tools/run_tests.py")
run_tests = importlib.util.module_from_spec(spec)
sys.modules["run_tests"] = run_tests
spec.loader.exec_module(run_tests)  # main() is guarded, so this does not run the suite

LINUX = "/home/ci/work/src/server/Services/BarnService.luau [TypeError](10,5): TypeError: Value of type 'Part?' could be nil"
WIN = r"C:\Users\Parker\Documents\Motor Tycoon\src\server\Services\BarnService.luau [TypeError](99,1): TypeError: Value of type 'Part?' could be nil"
REL = r"src\server\Services\BarnService.luau [TypeError](3,2): TypeError: Value of type 'Part?' could be nil"
EXPECTED = "src/server/Services/BarnService.luau | TypeError: Value of type 'Part?' could be nil"
CYCLE = "src/shared/A.luau [TypeError](1,1): TypeError: Cyclic dependencies detected"


def test_linux_and_windows_agree():
    for sample in (LINUX, WIN, REL):
        found, unparsed, seen = run_tests.parse_diagnostics(sample)
        assert unparsed == [] and seen == 1, sample
        assert found == {EXPECTED}, found


def test_baseline_match_and_new_diagnostic():
    baseline = {EXPECTED}
    found, _, _ = run_tests.parse_diagnostics(WIN)
    assert found - baseline == set()
    other = WIN.replace("could be nil", "is wrong")
    found, _, _ = run_tests.parse_diagnostics(other)
    assert len(found - baseline) == 1


def test_cycle_notice_ignored_but_counted():
    found, unparsed, seen = run_tests.parse_diagnostics(CYCLE)
    assert found == set() and unparsed == [] and seen == 1


def test_non_src_path_is_reported_not_dropped():
    found, unparsed, seen = run_tests.parse_diagnostics(r"C:\other\Foo.luau [TypeError](1,1): TypeError: boom")
    assert found == set() and len(unparsed) == 1 and seen == 1


def test_checker_execution_failure_has_no_diagnostics():
    found, unparsed, seen = run_tests.parse_diagnostics("error: could not load sourcemap\r\nProcess exited 1")
    assert (found, unparsed, seen) == (set(), [], 0)


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
            print("PASS", name)
