"""Lane dispatcher for Hermes. Sends one task to one AI CLI, keeps that lane's session so it
remembers earlier work, logs to docs/BOARD.md and flags quota errors in docs/QUOTA_STATUS.md.

Usage:  python tools/hermes/lane.py <claude|codex|gemini|gemini-app> <prompt-file|--list> [--repo PATH] [--new]   (gemini = Antigravity, agy.exe)
Exit codes: 0 ok, 75 unavailable (inspect health before transferring), 124 timeout, 1 other error.
The prompt goes in a FILE (quotes break on the command line). Result text is printed to stdout.
"""
import datetime, json, os, re, shutil, subprocess, sys, uuid

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from recovery import Recovery, RUN_SECONDS

QUOTA = re.compile(r"\b429\b|rate.?limit|usage limit|quota|overloaded|resource.?exhausted|too many requests", re.I)
STATE = os.path.join(os.environ.get("LOCALAPPDATA", os.path.expanduser("~")), "hermes", "lane_sessions.json")
ORDER = ["claude", "codex", "gemini"]


def now():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")


def load():
    try:
        with open(STATE, encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {}


def save(d):
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=2)


def append(path, line):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "a", encoding="utf-8") as f:
        f.write(line + "\n")


def agy_path():
    local = os.path.join(os.environ.get("LOCALAPPDATA", ""), "agy", "bin", "agy.exe")
    return shutil.which("agy") or (local if os.path.exists(local) else None)


def build(lane, sid, new, pfile=""):
    exe = agy_path() if lane == "gemini" else shutil.which(lane)
    if not exe:
        sys.exit("CLI not found: " + lane)
    if lane == "claude":
        cmd = [exe, "-p", "--output-format", "json", "--permission-mode", "bypassPermissions"]
        if sid and not new:
            cmd += ["--resume", sid]
        return cmd
    if lane == "codex":
        base = [exe, "exec"]
        if sid and not new:
            base += ["resume", sid]
        return base + ["--skip-git-repo-check", "-c", 'approval_policy="never"', "-c", 'sandbox_mode="danger-full-access"', "-"]
    if lane == "gemini":
        # Gemini CLI is replaced by Antigravity (agy). It ignores stdin, so it reads the prompt from the file.
        # Headless agy cannot ask for permission, so it auto-denies shell commands unless they are allowed here.
        # Wide list so unattended runs never stall. No-publish / no-spend / no-Studio rules are enforced by the prompts, not by this list.
        allow = ["command(git *)", "command(python *)", "command(python3 *)", "command(stylua *)", "command(selene *)",
                 "command(luau *)", "command(luau-compile *)", "command(rojo *)", "command(dir *)", "command(type *)", "command(node *)", "command(npm *)", "command(pip *)", "command(gh *)",
                 "command(powershell *)", "command(cmd *)", "command(copy *)", "command(move *)", "command(mkdir *)", "command(echo *)"]
        cmd = [exe, "--output-format", "json", "--mode", "accept-edits", "--add-dir", os.path.dirname(os.path.abspath(pfile)),
               "--settings", json.dumps({"permissions": {"allow": allow}})]
        if sid and not new:
            cmd += ["--resume", sid]
        return cmd + ["--print=Read the file " + os.path.abspath(pfile) + " and do exactly what it says."]
    sys.exit("unknown lane " + lane)


def parse(lane, out):
    if lane == "claude":
        try:
            j = json.loads(out.strip().splitlines()[-1])
            return j.get("session_id"), j.get("result", out)
        except Exception:
            return None, out
    if lane == "codex":
        m = re.search(r"session id:\s*([0-9a-f-]{36})", out)
        return (m.group(1) if m else None), out
    try:
        j = json.loads(out.strip().splitlines()[-1])
        return j.get("conversation_id"), j.get("response", out)
    except Exception:
        return None, out


def queue_app(pfile, repo):
    """gemini-app lane: the Antigravity desktop app has no automation hook, so the ticket is left in a folder
    and Parker tells the app 'go'. Results come back as files in DONE. Use --list to see the state."""
    base = os.path.join(repo, "docs", "tickets", "gemini")
    op, dn = os.path.join(base, "OPEN"), os.path.join(base, "DONE")
    os.makedirs(op, exist_ok=True)
    os.makedirs(dn, exist_ok=True)
    board = os.path.join(repo, "docs", "BOARD.md")
    if pfile == "--list":
        opens = sorted(f for f in os.listdir(op) if f.startswith("T-"))
        results = sorted(f for f in os.listdir(dn) if f.endswith(".result.md"))
        print("OPEN: %d %s" % (len(opens), opens))
        print("DONE: %d %s" % (len(results), results))
        return
    with open(pfile, encoding="utf-8") as f:
        text = f.read()
    tid = "T-" + datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    title = re.sub(r"\s+", " ", text.strip().splitlines()[0])[:80] if text.strip() else "ticket"
    with open(os.path.join(op, tid + ".md"), "w", encoding="utf-8") as f:
        f.write("# " + tid + "\nCreated: " + now() + "\nStatus: OPEN\n\n" + text)
    append(board, f"- {now()} [gemini-app] QUEUED {tid}: {title}")
    print(f"QUEUED {tid} (waiting for Parker to say go in the Antigravity app)")


def run_task():
    args = sys.argv[1:]
    if len(args) < 2:
        sys.exit(__doc__)
    lane, pfile = args[0], args[1]
    repo = args[args.index("--repo") + 1] if "--repo" in args else os.getcwd()
    if lane == "gemini-app":
        return queue_app(pfile, repo)
    new = "--new" in args
    status = os.path.join(repo, "docs", "QUOTA_STATUS.md")
    board = os.path.join(repo, "docs", "BOARD.md")
    state = load()
    sid = state.get(lane, {}).get("session")
    with open(pfile, encoding="utf-8") as f:
        prompt = f.read()
    p = subprocess.run(build(lane, sid, new, pfile), input=prompt, capture_output=True, text=True, cwd=repo, encoding="utf-8", errors="replace", timeout=RUN_SECONDS)
    out = (p.stdout or "") + ("\n" + p.stderr if p.stderr else "")
    new_sid, text = parse(lane, p.stdout or out)
    if lane == "codex" and not new_sid:
        new_sid = parse(lane, out)[0]  # codex prints its session id on stderr
    title = re.sub(r"\s+", " ", prompt.strip().splitlines()[0])[:80] if prompt.strip() else "task"
    log_dir = os.path.join(os.path.dirname(STATE), "lane_logs")
    os.makedirs(log_dir, exist_ok=True)
    with open(os.path.join(log_dir, lane + "-" + datetime.datetime.now().strftime("%Y%m%d-%H%M%S") + ".log"), "w", encoding="utf-8") as lf:
        lf.write("exit=%s\n--- stdout\n%s\n--- stderr\n%s\n" % (p.returncode, p.stdout, p.stderr))
    provider_error = False
    if lane == "claude":
        try:
            result = json.loads((p.stdout or "").strip().splitlines()[-1])
            provider_error = isinstance(result, dict) and result.get("is_error") is True
        except (ValueError, IndexError):
            pass
    failed = p.returncode != 0 or provider_error
    if failed and QUOTA.search(out):
        append(status, f"- {now()} {lane}: COOLDOWN (quota or rate limit). Ticket not done: {title}")
        append(board, f"- {now()} [{lane}] BLOCKED, quota. Re-route: {title}")
        print(f"COOLDOWN {lane}")
        sys.exit(75)
    bad = failed
    why = "provider error" if provider_error else "exit %s" % p.returncode
    if not bad and not (text or "").strip():
        bad, why = True, "empty reply"
    if not bad and lane == "gemini" and "auto-denied" in out:
        bad, why = True, "agy permission denied (add an allow rule)"
    if not bad and lane == "gemini":
        try:
            if json.loads((p.stdout or "").strip().splitlines()[-1]).get("status") != "SUCCESS":
                bad, why = True, "agy status not SUCCESS"
        except Exception:
            bad, why = True, "agy output not JSON"
    if bad:
        append(board, f"- {now()} [{lane}] FAILED ({why}): {title}")
        print(out)
        sys.exit(1)
    if new_sid:
        state[lane] = {"session": new_sid, "updated": now()}
        save(state)
    append(status, f"- {now()} {lane}: OK")
    append(board, f"- {now()} [{lane}] DONE: {title}")
    print(text)


def main():
    args = sys.argv[1:]
    if len(args) < 2 or args[0] == "gemini-app":
        return run_task()
    provider = args[0]
    if provider not in ORDER:
        sys.exit("unknown lane " + provider)
    recovery = Recovery(os.path.join(os.path.dirname(STATE), "worker_health.sqlite3"))
    try:
        token, reason = recovery.claim(provider)
        if token is None:
            print("SKIPPED " + provider + ": " + reason)
            sys.exit(75)
        code = 1
        try:
            result = run_task()
            code = 0
            return result
        except subprocess.TimeoutExpired:
            code = 124
            print("BLOCKED " + provider + ": timed out; host must confirm child processes stopped")
            sys.exit(code)
        except KeyboardInterrupt:
            code = 124
            raise
        except SystemExit as error:
            code = error.code if isinstance(error.code, int) else 1
            raise
        finally:
            recovery.finish(provider, token, code)
    finally:
        recovery.close()


if __name__ == "__main__":
    main()
