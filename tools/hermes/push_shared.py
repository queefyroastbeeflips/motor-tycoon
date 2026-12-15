"""Commit and push only the shared log files, even from a stale scratch worktree.

Usage: python tools/hermes/push_shared.py "message"
Fixes the Manager failure "non-fast-forward / remote-tip check failed": it commits first,
then fetch + rebase onto origin/main (conflicts in shared logs keep the Manager's version),
then pushes HEAD:main. Retries 3 times. Prints one line.
"""
import os
import subprocess
import sys

SHARED = [
    "docs/BOARD.md", "docs/HANDOFF.md", "docs/QUOTA_STATUS.md", "docs/tickets/MANAGER_READY.md",
    "docs/BACKLOG.md", "docs/OWNER_TODO.md",
]
ENV = dict(os.environ, GIT_EDITOR="true")


def git(*a, check=False):
    r = subprocess.run(["git", "-c", "push.negotiate=true", *a], capture_output=True, text=True, env=ENV)
    if check and r.returncode:
        raise SystemExit("git %s failed: %s" % (" ".join(a), (r.stderr or r.stdout).strip()[:300]))
    return r


def main():
    msg = sys.argv[1] if len(sys.argv) > 1 else "Manager: shared logs"
    msg += "\n\nCo-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
    existing = [p for p in SHARED if os.path.exists(p)]
    git("add", "--", *existing)
    if git("diff", "--cached", "--quiet").returncode == 0:
        print("nothing to push")
        return
    git("-c", "user.name=Motor Tycoon AI", "-c", "user.email=ai@local", "commit", "-q", "-m", msg, check=True)
    for attempt in range(3):
        git("fetch", "-q", "origin")
        r = git("rebase", "origin/main")
        if r.returncode:
            bad = git("diff", "--name-only", "--diff-filter=U").stdout.split()
            for f in bad:
                git("checkout", "--theirs", "--", f)  # during rebase, theirs = our commit
                git("add", "--", f)
            r = git("-c", "user.name=Motor Tycoon AI", "-c", "user.email=ai@local", "rebase", "--continue")
            if r.returncode:
                git("rebase", "--abort")
                continue
        p = git("push", "-q", "origin", "HEAD:main")
        if p.returncode == 0:
            print("pushed " + git("rev-parse", "--short", "HEAD").stdout.strip())
            return
    raise SystemExit("push_shared failed after 3 tries: " + (p.stderr or "").strip()[:200])


if __name__ == "__main__":
    import time as _t, traceback as _tb
    for _i in range(3):
        try:
            main()
            break
        except SystemExit:
            raise
        except Exception:
            # usually a git lock or a file another lane is writing right now: wait and retry, keep the last line short
            _err = _tb.format_exc().strip().splitlines()[-1]
            if _i == 2:
                raise SystemExit("push_shared error after 3 tries: " + _err[:200])
            _t.sleep(8)
