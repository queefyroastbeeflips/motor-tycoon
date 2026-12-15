"""Build the simple Motor Tycoon update page.
Usage: python tools/report/make_report.py --summary summary.txt --out report/index.html
summary.txt is written by hand in plain words, no numbers or commit ids:
    # Section name
    - one short plain sentence
Images come from assets/ui/*_sheet.jpg and, when present, assets/previews/*.png|jpg."""
import argparse, base64, datetime, html, io, os
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("--summary", required=True)
ap.add_argument("--out", default="report/index.html")
a = ap.parse_args()
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
os.chdir(root)


def uri(path, width=820, q=78):
    im = Image.open(path).convert("RGB")
    if im.width > width:
        im = im.resize((width, int(im.height * width / im.width)))
    b = io.BytesIO()
    im.save(b, "JPEG", quality=q)
    return "data:image/jpeg;base64," + base64.b64encode(b.getvalue()).decode()


sections, cur = [], None
for line in open(a.summary, encoding="utf-8"):
    line = line.rstrip()
    if line.startswith("# "):
        cur = (line[2:].strip(), [])
        sections.append(cur)
    elif line.startswith("- ") and cur:
        cur[1].append(line[2:].strip())
e = html.escape
H = ['<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Motor Tycoon update</title>'
     '<meta name="claude:search" content="Short plain-language update on the Motor Tycoon Roblox game: what was added and changed recently, with a few pictures of the new art and models.">'
     '<style>body{margin:0;background:#14161a;color:#eceae4;font:17px/1.55 system-ui,Segoe UI,Roboto,sans-serif}main{max-width:640px;margin:0 auto;padding:22px 16px 50px}'
     'h1{font-size:25px;margin:0}.d{color:#9a9a94;font-size:14px;margin:2px 0 18px}h2{font-size:18px;color:#d4af37;margin:26px 0 6px}ul{margin:0;padding-left:20px}li{margin:6px 0}'
     'figure{margin:14px 0}img{width:100%;border-radius:10px;background:#fff}figcaption{color:#9a9a94;font-size:14px;margin-top:4px}'
     '.grid{display:grid;grid-template-columns:1fr 1fr;gap:8px}</style></head><body><main>']
H.append("<h1>Motor Tycoon update</h1><div class=\"d\">" + datetime.datetime.now().strftime("%b %d, %I:%M %p").replace(" 0", " ") + " (server time)</div>")
for t, items in sections:
    H.append("<h2>" + e(t) + "</h2><ul>" + "".join("<li>" + e(i) + "</li>" for i in items) + "</ul>")
pics = [("New icons", "assets/ui/icons/icons_sheet.jpg"), ("New badges", "assets/ui/badges/badges_sheet.jpg")]
H.append("<h2>Pictures</h2>")
for cap, p in pics:
    if os.path.exists(p):
        H.append(f'<figure><img src="{uri(p)}" alt="{e(cap)}"><figcaption>{e(cap)}</figcaption></figure>')
pv = sorted(f for f in (os.listdir("assets/previews") if os.path.isdir("assets/previews") else []) if f.lower().endswith((".png", ".jpg")))
if pv:
    H.append('<div class="grid">' + "".join(f'<figure><img src="{uri("assets/previews/" + f, 420, 80)}" alt=""><figcaption>{e(os.path.splitext(f)[0].replace("_", " "))}</figcaption></figure>' for f in pv[:8]) + "</div>")
else:
    H.append('<p class="d">Model pictures are coming: Gemini is set to render a picture of every car, part and prop.</p>')
H.append("</main></body></html>")
os.makedirs(os.path.dirname(a.out) or ".", exist_ok=True)
open(a.out, "w", encoding="utf-8").write("\n".join(H))
print("wrote", a.out, os.path.getsize(a.out) // 1024, "KB")
