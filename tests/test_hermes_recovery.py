"""Exercise recovery state across separate scheduler invocations without AI calls."""
import importlib.util
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "hermes_recovery",
    Path(__file__).resolve().parents[1] / "tools/hermes/recovery.py"
)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class RecoveryTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.path = str(Path(self.directory.name) / "health.sqlite3")
        self.recovery = module.Recovery(self.path)
        self.addCleanup(self.directory.cleanup)
        self.addCleanup(self.recovery.close)

    def test_only_one_probe_and_other_provider_stays_available(self):
        token, _ = self.recovery.claim("claude")
        other = module.Recovery(self.path)
        try:
            self.assertIsNone(other.claim("claude")[0])
            self.assertIsNotNone(other.claim("codex")[0])
        finally:
            other.close()
        self.recovery.finish("claude", token, 0)
        self.assertIsNotNone(self.recovery.claim("claude")[0])

    def test_quota_backoff_survives_new_process_and_recovery_resets(self):
        with patch.object(module.time, "time", return_value=1000):
            token, _ = self.recovery.claim("claude")
            self.recovery.finish("claude", token, 75)
        other = module.Recovery(self.path)
        try:
            with patch.object(module.time, "time", return_value=2799):
                self.assertIsNone(other.claim("claude")[0])
            with patch.object(module.time, "time", return_value=2800):
                token, _ = other.claim("claude")
                self.assertIsNotNone(token)
                other.finish("claude", token, 0)
            self.assertEqual(other.db.execute(
                "SELECT failures FROM workers WHERE provider = 'claude'"
            ).fetchone()[0], 0)
        finally:
            other.close()

    def test_repeated_failure_increases_delay(self):
        for current, expected in [(1000, 1300), (1300, 1900), (1900, 3100)]:
            with patch.object(module.time, "time", return_value=current):
                token, _ = self.recovery.claim("claude")
                self.recovery.finish("claude", token, 1)
            self.assertEqual(self.recovery.db.execute(
                "SELECT retry_at FROM workers WHERE provider = 'claude'"
            ).fetchone()[0], expected)

    def test_timeout_stays_blocked_and_other_work_can_continue(self):
        token, _ = self.recovery.claim("claude")
        self.recovery.finish("claude", token, 124)
        with patch.object(module.time, "time", return_value=10**12):
            self.assertIsNone(self.recovery.claim("claude")[0])
            self.assertIsNotNone(self.recovery.claim("codex")[0])

    def test_interrupted_lease_is_not_reassigned(self):
        with patch.object(module.time, "time", return_value=1000):
            self.recovery.claim("claude")
        with patch.object(module.time, "time", return_value=10000):
            token, reason = self.recovery.claim("claude")
            self.assertIsNone(token)
            self.assertIn("host recovery", reason)

    def test_old_result_cannot_overwrite_current_probe(self):
        token, _ = self.recovery.claim("claude")
        self.recovery.finish("claude", "old-token", 0)
        self.assertIsNone(self.recovery.claim("claude")[0])
        self.recovery.finish("claude", token, 0)
        self.assertIsNotNone(self.recovery.claim("claude")[0])


if __name__ == "__main__":
    unittest.main()
