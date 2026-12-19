"""Persistent worker backoff and exclusive probes, shared by scheduled invocations."""
import sqlite3
import time
import uuid
from pathlib import Path

RUN_SECONDS = 45 * 60


class Recovery:
    def __init__(self, path):
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        self.db = sqlite3.connect(path, timeout=10)
        self.db.execute("""CREATE TABLE IF NOT EXISTS workers (
            provider TEXT PRIMARY KEY, failures INTEGER NOT NULL DEFAULT 0,
            retry_at REAL NOT NULL DEFAULT 0, token TEXT,
            lease_until REAL NOT NULL DEFAULT 0,
            blocked INTEGER NOT NULL DEFAULT 0)""")
        self.db.commit()

    def claim(self, provider):
        current = time.time()
        token = uuid.uuid4().hex
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            self.db.execute(
                "INSERT OR IGNORE INTO workers(provider) VALUES (?)", (provider,)
            )
            failures, retry_at, active, lease_until, blocked = self.db.execute(
                """SELECT failures, retry_at, token, lease_until, blocked
                   FROM workers WHERE provider = ?""", (provider,)
            ).fetchone()
            if blocked or (active and lease_until <= current):
                return None, "needs host recovery after an interrupted or timed-out run"
            if active:
                return None, "another run or recovery probe is active"
            if retry_at > current:
                return None, "backoff until " + time.strftime(
                    "%Y-%m-%d %H:%M UTC", time.gmtime(retry_at)
                )
            self.db.execute(
                "UPDATE workers SET token = ?, lease_until = ? WHERE provider = ?",
                (token, current + RUN_SECONDS + 60, provider)
            )
        return token, ""

    def finish(self, provider, token, code):
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            row = self.db.execute(
                "SELECT failures FROM workers WHERE provider = ? AND token = ?",
                (provider, token)
            ).fetchone()
            if row is None:
                return
            failures = 0 if code == 0 else row[0] + 1
            delay = 0 if code == 0 else min(3600, 300 * 2 ** min(failures - 1, 4))
            if code == 75:
                delay = max(delay, 1800)
            self.db.execute(
                """UPDATE workers SET failures = ?, retry_at = ?, token = NULL,
                   lease_until = 0, blocked = ? WHERE provider = ? AND token = ?""",
                (failures, time.time() + delay, int(code == 124), provider, token)
            )

    def close(self):
        self.db.close()


if __name__ == "__main__":
    import argparse
    import json
    import os

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["status", "reset"])
    parser.add_argument("provider", nargs="?", choices=["claude", "codex", "gemini"])
    parser.add_argument("--processes-stopped", action="store_true")
    args = parser.parse_args()
    if args.action == "reset" and (not args.provider or not args.processes_stopped):
        parser.error("reset requires a provider and --processes-stopped after host cleanup")
    directory = Path(os.environ.get("LOCALAPPDATA", Path.home())) / "hermes"
    recovery = Recovery(directory / "worker_health.sqlite3")
    try:
        if args.action == "reset":
            with recovery.db:
                recovery.db.execute("BEGIN IMMEDIATE")
                row = recovery.db.execute(
                    "SELECT token, lease_until FROM workers WHERE provider = ?",
                    (args.provider,)
                ).fetchone()
                if row and row[0] and row[1] > time.time():
                    parser.error("active lease still exists; wait for its deadline")
                recovery.db.execute(
                    """UPDATE workers SET failures = 0, retry_at = 0, token = NULL,
                       lease_until = 0, blocked = 0 WHERE provider = ?""",
                    (args.provider,)
                )
        recovery.db.row_factory = sqlite3.Row
        print(json.dumps([dict(row) for row in recovery.db.execute(
            "SELECT * FROM workers ORDER BY provider"
        )], indent=2))
    finally:
        recovery.close()
