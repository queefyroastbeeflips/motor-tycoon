"""Offline regression coverage for provider errors returned with exit code zero."""
import contextlib
import importlib.util
import io
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "hermes_lane", Path(__file__).resolve().parents[1] / "tools/hermes/lane.py"
)
lane = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lane)


class LaneResultTests(unittest.TestCase):
    def run_result(self, response):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            prompt = root / "task.txt"
            prompt.write_text("Offline task", encoding="utf-8")
            result = subprocess.CompletedProcess(
                [], 0, json.dumps(response), ""
            )
            with (
                patch.object(lane, "STATE", str(root / "sessions.json")),
                patch.object(lane, "build", return_value=["offline"]),
                patch.object(lane.subprocess, "run", return_value=result),
                patch.object(lane.sys, "argv", [
                    "lane.py", "claude", str(prompt), "--repo", directory
                ]),
                contextlib.redirect_stdout(io.StringIO()),
            ):
                exit_code = 0
                try:
                    lane.main()
                except SystemExit as error:
                    exit_code = error.code
            return (
                exit_code,
                (root / "docs/BOARD.md").read_text(encoding="utf-8"),
                (root / "sessions.json").exists(),
            )

    def test_quota_error_with_zero_exit_is_cooldown(self):
        code, board, saved = self.run_result(
            {"is_error": True, "result": "HTTP 429 usage limit", "session_id": "bad"}
        )
        self.assertEqual(code, 75)
        self.assertIn("BLOCKED, quota", board)
        self.assertNotIn("DONE", board)
        self.assertFalse(saved)

    def test_provider_error_with_zero_exit_fails(self):
        code, board, saved = self.run_result(
            {"is_error": True, "result": "Session is invalid", "session_id": "bad"}
        )
        self.assertEqual(code, 1)
        self.assertIn("FAILED", board)
        self.assertNotIn("DONE", board)
        self.assertFalse(saved)

    def test_timeout_is_held_across_scheduled_runs(self):
        with tempfile.TemporaryDirectory() as directory:
            with (
                patch.object(lane, "STATE", str(Path(directory) / "sessions.json")),
                patch.object(lane.sys, "argv", ["lane.py", "claude", "task.txt"]),
                patch.object(lane, "run_task", side_effect=subprocess.TimeoutExpired(
                    "worker", 2700
                )) as worker,
                contextlib.redirect_stdout(io.StringIO()),
            ):
                with self.assertRaises(SystemExit) as first:
                    lane.main()
                self.assertEqual(first.exception.code, 124)
                with self.assertRaises(SystemExit) as second:
                    lane.main()
                self.assertEqual(second.exception.code, 75)
                self.assertEqual(worker.call_count, 1)

    def test_success_can_discuss_quota(self):
        code, board, saved = self.run_result(
            {"is_error": False, "result": "Fixed quota reporting", "session_id": "ok"}
        )
        self.assertEqual(code, 0)
        self.assertIn("DONE", board)
        self.assertTrue(saved)


if __name__ == "__main__":
    unittest.main()
