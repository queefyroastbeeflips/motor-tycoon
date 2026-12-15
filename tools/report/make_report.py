"""Build one self-contained HTML progress report for Motor Tycoon from the repo itself.
Usage: python tools/report/make_report.py [--hours 12] [--out report/index.html]
Reads git history, docs/tickets/*/LATEST.md, HANDOFF Studio QA notes, and images under assets/ui and assets/previews."""
import argparse, base64, datetime, html, io, os, re, subprocess, sys
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("--hours", type=int, default=12)
ap.add_argument("--out", default="report/index.html")
a = ap.parse_args()
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


def sh(*args):
    return subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace").stdout


def data_uri(path, width=900, q=78):
    im = Image.open(path).convert("RGB")
    if im.width > width:
        im = im.resize((width, int(im.height * width / im.width)))
    b = io.BytesIO()
    im.save(b, "JPEG", quality=q)
    return "data:image/jpeg;base64," + base64.b64encode(b.getvalue()).decode()


since = f"{a.hours} hours ago"
log = [l.split("|", 3) for l in sh("git", "log", f"--since={since}", "--format=%h|%an|%cd|%s", "--date=format:%a %H:%M").splitlines() if l]
who = {}
for h, an, d, s in log:
    who.setdefault(an, []).append((h, d, s))
files = sh("git", "log", f"--since={since}", "--name-only", "--format=").split()
src = [f for f in set(files) if f.startswith("src/") or f.startswith("tests/")]
assets = [f for f in set(files) if f.startswith("assets/") or f.startswith("tools/art")]
docs = [f for f in set(files) if f.startswith("docs/")]
lane = {"Claude": "Claude (systems, tests, economy)", "Gemini": "Gemini (UI, art, models)"}


def esc(t):
    return html.escape(t)


def first_lines(path, n=40):
    try:
        t = open(path, encoding="utf-8", errors="replace").read().strip().splitlines()
        return "\n".join(t[:n])
    except Exception:
        return "(no report)"


studio = ""
try:
    ho = open("docs/HANDOFF.md", encoding="utf-8", errors="replace").read()
    m = re.findall(r"(## [^\n]*\[Studio QA\][^\n]*\n(?:.*\n){1,12}?)(?=\n## |\Z)", ho)
    studio = m[0] if m else ""
except Exception:
    pass

imgs = []
for title, p in (("UI icons (28)", "assets/ui/icons/icons_sheet.jpg"), ("Badges (28)", "assets/ui/badges/badges_sheet.jpg"), ("Minimap markers", "assets/ui/minimap/minimap_sheet.jpg")):
    if os.path.exists(p):
        imgs.append((title, data_uri(p), p))
prev = sorted(f for f in (os.listdir("assets/previews") if os.path.isdir("assets/previews") else []) if f.lower().endswith((".png", ".jpg")))
model_imgs = [(os.path.splitext(f)[0].replace("_", " "), data_uri("assets/previews/" + f, 560, 80)) for f in prev[:36]]

now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
H = []
H.append(f"""<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Motor Tycoon progress report</title><meta name="claude:search" content="Progress report for the Motor Tycoon Roblox game. Shows what each AI worker committed in the last hours, real Studio playtest results, galleries of UI icons, badges and minimap art, model preview renders when available, and the current work orders. Dark dashboard, phone friendly.">
<style>
:root{{--bg:#14161a;--card:#1d2026;--ink:#eceae4;--mute:#9a9a94;--gold:#d4af37;--line:#2c3037}}
*{{box-sizing:border-box}}body{{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 system-ui,Segoe UI,Roboto,sans-serif}}
main{{max-width:880px;margin:0 auto;padding:20px 14px 60px}}h1{{font-size:26px;margin:6px 0 2px}}h2{{font-size:19px;margin:30px 0 10px;border-bottom:2px solid var(--gold);padding-bottom:4px}}
.sub{{color:var(--mute);font-size:14px}}.stats{{display:grid;grid-template-columns:repeat(2,1fr);gap:10px;margin:16px 0}}
.stat{{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:12px}}.stat b{{display:block;font-size:26px;color:var(--gold)}}
.card{{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:12px 14px;margin:10px 0}}
li{{margin:3px 0}}code,pre{{font:13px ui-monospace,Consolas,monospace}}pre{{white-space:pre-wrap;color:#cfcdc6}}
img{{max-width:100%;border-radius:8px;border:1px solid var(--line);background:#fff}}.grid{{display:grid;grid-template-columns:repeat(2,1fr);gap:10px}}
figure{{margin:0}}figcaption{{font-size:13px;color:var(--mute);margin-top:4px}}details summary{{cursor:pointer;color:var(--gold)}}
@media(min-width:700px){{.stats{{grid-template-columns:repeat(4,1fr)}}.grid{{grid-template-columns:repeat(3,1fr)}}}}
</style></head><body><main>
<h1>Motor Tycoon: progress report</h1><div class="sub">Built {now} from the repo. Window: last {a.hours} hours. No publishing happens from any AI; releasing stays with Parker.</div>
<div class="stats"><div class="stat"><b>{len(log)}</b>commits landed</div><div class="stat"><b>{len(src)}</b>game and test files touched</div>
<div class="stat"><b>{len(assets)}</b>art and tool files</div><div class="stat"><b>{len(who)}</b>AI lanes active</div></div>""")
H.append("<h2>What each AI did</h2>")
for an, items in sorted(who.items(), key=lambda kv: -len(kv[1])):
    H.append(f'<div class="card"><b>{esc(lane.get(an, an))}</b> <span class="sub">{len(items)} commits</span><ul>')
    for h, d, s in items[:14]:
        H.append(f"<li><code>{h}</code> {esc(s)} <span class=\"sub\">{esc(d)}</span></li>")
    if len(items) > 14:
        H.append(f'<li class="sub">and {len(items) - 14} more</li>')
    H.append("</ul></div>")
if studio:
    H.append("<h2>Studio checks (real playtests)</h2><div class=\"card\"><pre>" + esc(studio) + "</pre></div>")
H.append("<h2>Polished art</h2>")
for t, uri, p in imgs:
    H.append(f'<figure class="card"><img src="{uri}" alt="{esc(t)}"><figcaption>{esc(t)} <span class="sub">({esc(p)})</span></figcaption></figure>')
if model_imgs:
    H.append("<h2>Models</h2><div class=\"grid\">" + "".join(f'<figure><img src="{u}" alt="{esc(t)}"><figcaption>{esc(t)}</figcaption></figure>' for t, u in model_imgs) + "</div>")
else:
    H.append('<h2>Models</h2><div class="card sub">No model preview renders yet. Gemini has a backlog item to render stills of every car, part, wreck and prop into assets/previews; they will show up here once it lands.</div>')
H.append("<h2>Lane reports and next orders</h2>")
for ln in ("claude", "codex", "gemini"):
    H.append(f"<details class=\"card\"><summary>{ln.capitalize()} latest run report</summary><pre>{esc(first_lines(f'docs/tickets/{ln}/LATEST.md', 45))}</pre></details>")
H.append("<details class=\"card\"><summary>Current orders (MANAGER_READY)</summary><pre>" + esc(first_lines("docs/tickets/MANAGER_READY.md", 70)) + "</pre></details>")
H.append("<details class=\"card\"><summary>Parker-only to-do</summary><pre>" + esc(first_lines("docs/OWNER_TODO.md", 40)) + "</pre></details>")
H.append("</main></body></html>")
os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True)
open(a.out, "w", encoding="utf-8").write("\n".join(H))
print("wrote", a.out, os.path.getsize(a.out) // 1024, "KB;", len(log), "commits;", len(model_imgs), "model images")
