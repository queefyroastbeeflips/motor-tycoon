"""Generate Motor Tycoon paint finish swatches, decal overlays, number plates, contact sheet, and manifest.

Matches docs/DESIGN/VEHICLE_SKINS.md and src/shared/Config/VehicleSkins.luau.
Usage: python tools/art/make_skin_textures.py [OUTDIR] [--force]
"""
import argparse
import hashlib
import inspect
import json
import math
import os
import random
import sys
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DEFAULT_OUT = os.path.join(REPO_ROOT, "assets", "ui", "skins")

RARITY_NAMES = {
    0: "Base/Earned",
    1: "Common",
    2: "Uncommon",
    3: "Rare",
    4: "Epic",
    5: "Legendary",
    6: "Mythic",
}

RARITY_BORDER = {
    0: (95, 105, 125),
    1: (130, 140, 155),
    2: (65, 175, 95),
    3: (60, 130, 230),
    4: (170, 90, 230),
    5: (255, 170, 30),
    6: (255, 80, 120),
}

SKINS = [
    ("base_red", "Fire Red", "base", 0, (190, 45, 45), "gloss", None, None),
    ("base_blue", "Ocean Blue", "base", 0, (45, 95, 180), "gloss", None, None),
    ("base_green", "Forest Green", "base", 0, (50, 130, 70), "gloss", None, None),
    ("base_yellow", "Sun Yellow", "base", 0, (230, 190, 50), "gloss", None, None),
    ("base_midnight", "Midnight", "base", 0, (40, 42, 55), "gloss", None, None),
    ("base_pearl", "Pearl White", "base", 0, (225, 225, 230), "gloss", None, None),
    ("earn_rush", "Rush Orange", "earned", 0, (255, 120, 20), "gloss", None, None),
    ("earn_teal", "Daily Teal", "earned", 0, (30, 170, 160), "gloss", None, None),
    ("earn_tailfin", "Tailfin Pink", "earned", 0, (240, 150, 180), "gloss", None, None),
    ("earn_gold", "Collector Gold", "earned", 0, (212, 175, 55), "metallic", None, None),
    ("c_sandstorm", "Sandstorm", "crate", 1, (196, 170, 120), "matte", None, None),
    ("c_olive", "Matte Olive", "crate", 1, (94, 104, 60), "matte", None, None),
    ("c_primer", "Primer Grey", "crate", 1, (120, 122, 126), "matte", None, None),
    ("c_barn", "Barn Red", "crate", 1, (140, 40, 30), "matte", None, None),
    ("u_candy", "Candy Apple", "crate", 2, (215, 10, 55), "gloss", None, None),
    ("u_teal", "Ocean Teal", "crate", 2, (20, 120, 130), "metallic", None, None),
    ("u_hazard", "Hazard Orange", "crate", 2, (240, 130, 20), "gloss", (30, 30, 32), None),
    ("r_racing", "Racing Stripe", "crate", 3, (20, 60, 140), "gloss", (235, 232, 220), (60, 130, 230)),
    ("r_twotone", "Two-Tone Roof", "crate", 3, (170, 60, 40), "gloss", (235, 232, 220), (60, 130, 230)),
    ("r_guild", "Guild Livery", "crate", 3, (40, 90, 60), "gloss", (212, 175, 55), (60, 130, 230)),
    ("e_chrome", "Chrome", "crate", 4, (205, 212, 220), "chrome", None, (170, 90, 230)),
    ("e_pearl", "Pearl Shift", "crate", 4, (225, 225, 235), "shift", None, (170, 90, 230)),
    ("e_night", "Night Wreck", "crate", 4, (28, 28, 34), "matte", (255, 160, 40), (170, 90, 230)),
    ("l_hubcap", "Gold Hubcap", "crate", 5, (212, 175, 55), "metallic", (255, 235, 150), (255, 170, 30)),
    ("l_ghostneon", "Neon Ghost", "crate", 5, (30, 34, 44), "glow", (60, 255, 200), (255, 170, 30)),
    ("m_gold", "Solid Gold", "crate", 6, (235, 190, 60), "chrome", (255, 245, 180), (255, 80, 120)),
    ("m_aurora", "Aurora", "crate", 6, (60, 200, 150), "shift", (150, 90, 240), (255, 80, 120)),
    ("m_blackhole", "Black Hole", "crate", 6, (10, 8, 14), "matte", (170, 90, 240), (255, 80, 120)),
    ("m_lava", "Lava Flow", "crate", 6, (48, 38, 36), "glow", (255, 110, 20), (255, 80, 120)),
    ("m_galaxy", "Galaxy", "crate", 6, (18, 24, 70), "glow", (235, 232, 220), (255, 80, 120)),
    ("m_glass", "Glass Ghost", "crate", 6, (190, 225, 235), "glass", None, (255, 80, 120)),
    ("founder", "Founder's Edition", "earned", 0, (24, 28, 36), "metallic", (255, 205, 60), (255, 205, 60)),
]

DECALS = [
    ("decal_racing_double", "Dual Racing Stripes"),
    ("decal_hazard_chevron", "Safety Hazard Chevron"),
    ("decal_twotone_roof", "Two-Tone Contrast Roof"),
    ("decal_guild_emblem", "Salvage Guild Crest"),
    ("decal_star_sprinkle", "Starburst Specks"),
    ("decal_crack_ember", "Molten Crack Overlay"),
    ("decal_flames_side", "Side Flame Graphics"),
    ("decal_number_roundel", "Speedway Number Roundel"),
]

PLATES = [
    ("plate_westfield", "Westfield Plate", "WF-0100", "SALVAGE", (236, 232, 216), (36, 54, 110)),
    ("plate_ironworks", "Ironworks Plate", "IW-404", "HEAVY", (215, 108, 36), (26, 28, 34)),
    ("plate_pineridge", "Pine Ridge Plate", "PR-772", "TIMBER", (52, 92, 54), (242, 236, 214)),
    ("plate_gold", "Collector Gold Plate", "GOLD-1", "CODEX", (212, 175, 55), (28, 24, 16)),
    ("plate_founder", "Founder Plate", "LNCH-1", "LAUNCH", (24, 28, 36), (255, 205, 60)),
]


def load_font(size, bold=True):
    candidates = [
        r"C:\Windows\Fonts\arialbd.ttf" if bold else r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\segoeuib.ttf" if bold else r"C:\Windows\Fonts\segoeui.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return ImageFont.load_default()


def clamp_rgb(r, g, b):
    return (max(0, min(255, int(r))), max(0, min(255, int(g))), max(0, min(255, int(b))))


def render_swatch(skin_tuple, out_dir):
    sid, name, group, rarity, rgb, finish, stripe, glow = skin_tuple
    size = 256
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    body = Image.new("RGBA", (size, size), (*rgb, 255))
    px = body.load()

    rng = random.Random(sid)
    for y in range(size):
        ny = y / (size - 1)
        for x in range(size):
            nx = x / (size - 1)
            r, g, b = rgb
            if finish == "gloss":
                spec = max(0.0, 1.0 - abs((nx + ny) * 0.72 - 0.45) * 4.5) * 70
                shade = (0.5 - ny) * 26
                r, g, b = r + spec + shade, g + spec + shade, b + spec + shade
            elif finish == "matte":
                noise = rng.randint(-8, 8)
                shade = (0.4 - ny) * 14 + noise
                r, g, b = r + shade, g + shade, b + shade
            elif finish == "metallic":
                band = math.sin((nx * 1.4 + ny * 0.8) * math.pi) * 38
                sparkle = 28 if rng.random() > 0.98 else 0
                r, g, b = r + band + sparkle, g + band + sparkle, b + band + sparkle
            elif finish == "chrome":
                horizon = -abs(ny - 0.48) * 190 + (55 if 0.35 < ny < 0.46 else 0)
                sky = 65 * max(0.0, 1.0 - ny * 2.0)
                r, g, b = r + horizon + sky, g + horizon + sky, b + horizon + sky
            elif finish == "shift":
                t = (nx + ny) * 0.5
                r = rgb[0] * (1 - t) + 150 * t + 30 * (1 - abs(t - 0.5) * 2)
                g = rgb[1] * (1 - t) + 90 * t
                b = rgb[2] * (1 - t) + 235 * t
            elif finish == "glow":
                edge = max(abs(nx - 0.5), abs(ny - 0.5)) * 2.0
                pulse = (edge ** 2.2) * 85
                gc = stripe or glow or (120, 220, 255)
                r, g, b = r + pulse * (gc[0] / 255.0), g + pulse * (gc[1] / 255.0), b + pulse * (gc[2] / 255.0)
            elif finish == "glass":
                edge = max(abs(nx - 0.5), abs(ny - 0.5)) * 2.0
                alpha = int(125 + 115 * min(1.0, edge ** 2))
                r, g, b = clamp_rgb(r + 25 * (1 - ny), g + 25 * (1 - ny), b + 30 * (1 - ny))
                px[x, y] = (r, g, b, alpha)
                continue
            px[x, y] = (*clamp_rgb(r, g, b), 255)

    d = ImageDraw.Draw(body)
    if sid == "m_galaxy":
        for _ in range(42):
            sx, sy = rng.randint(24, 232), rng.randint(24, 232)
            sr = rng.choice([1, 2, 3])
            d.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=(245, 248, 255, 240))
    elif sid == "m_lava":
        for _ in range(6):
            pts = [(rng.randint(24, 232), rng.randint(24, 232)) for _ in range(4)]
            d.line(pts, fill=(255, 115, 25, 235), width=4)
    elif stripe:
        # Clean diagonal racing/accent stripe
        d.polygon([(142, 0), (186, 0), (114, size), (70, size)], fill=(*stripe, 240))

    # Rounded mask + rarity border ring
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([14, 14, size - 14, size - 14], radius=34, fill=255)
    im.paste(body, (0, 0), mask)

    border_col = glow or RARITY_BORDER[rarity]
    od = ImageDraw.Draw(im)
    od.rounded_rectangle([14, 14, size - 14, size - 14], radius=34, outline=(*border_col, 255), width=7)

    # Bottom finish tag pill
    font = load_font(18, bold=True)
    tag = finish.upper()
    tw = od.textlength(tag, font=font)
    px0 = int(size * 0.5 - tw * 0.5 - 12)
    px1 = int(size * 0.5 + tw * 0.5 + 12)
    od.rounded_rectangle([px0, size - 52, px1, size - 24], radius=10, fill=(20, 24, 32, 215))
    od.text((size * 0.5, size - 38), tag, font=font, fill=(246, 246, 240, 255), anchor="mm")

    fname = f"swatch_{sid}.png"
    im.save(os.path.join(out_dir, fname))
    return fname, im


def render_decal(did, label, out_dir):
    size = 256
    im = Image.new("RGBA", (size, size), (28, 32, 42, 255))
    d = ImageDraw.Draw(im)
    if did == "decal_racing_double":
        d.rectangle([86, 18, 118, size - 18], fill=(242, 240, 230, 255))
        d.rectangle([138, 18, 170, size - 18], fill=(242, 240, 230, 255))
    elif did == "decal_hazard_chevron":
        for offset in range(-size, size * 2, 48):
            pts = [(offset, 0), (offset + 24, 0), (offset - 120, size), (offset - 144, size)]
            d.polygon(pts, fill=(255, 195, 35, 255))
    elif did == "decal_twotone_roof":
        d.rounded_rectangle([32, 32, size - 32, size - 32], radius=24, fill=(240, 236, 224, 255))
        d.rounded_rectangle([54, 54, size - 54, size - 54], radius=16, fill=(170, 60, 40, 255))
    elif did == "decal_guild_emblem":
        d.polygon([(128, 34), (206, 70), (190, 166), (128, 222), (66, 166), (50, 70)], fill=(40, 90, 60, 255), outline=(212, 175, 55, 255), width=8)
        d.ellipse([96, 94, 160, 158], fill=(255, 205, 60, 255))
    elif did == "decal_star_sprinkle":
        rng = random.Random(did)
        for _ in range(40):
            x, y = rng.randint(24, size - 24), rng.randint(24, size - 24)
            r = rng.choice([2, 3, 5])
            d.ellipse([x - r, y - r, x + r, y + r], fill=(160, 235, 255, 245))
    elif did == "decal_crack_ember":
        d.line([(28, 42), (96, 110), (74, 170), (144, 224)], fill=(255, 110, 20, 255), width=10)
        d.line([(160, 32), (132, 98), (202, 152), (220, 212)], fill=(255, 185, 55, 255), width=6)
    elif did == "decal_flames_side":
        s = 4
        hi = Image.new("RGBA", (size * s, size * s), (0, 0, 0, 0))
        hd = ImageDraw.Draw(hi)

        def quad_arc(p0, p1, p2, steps=18):
            pts = []
            for i in range(steps + 1):
                t = i / steps
                u = 1.0 - t
                pts.append((
                    u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
                    u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1],
                ))
            return pts

        outer_pts = (
            [(56, 152)]
            + quad_arc((56, 152), (480, 112), (904, 216))
            + quad_arc((904, 216), (620, 286), (440, 360))
            + quad_arc((440, 360), (700, 412), (968, 512))
            + quad_arc((968, 512), (700, 612), (440, 664))
            + quad_arc((440, 664), (620, 738), (904, 808))
            + quad_arc((904, 808), (480, 912), (56, 872))
        )
        mid_pts = (
            [(56, 208)]
            + quad_arc((56, 208), (410, 178), (748, 240))
            + quad_arc((748, 240), (500, 300), (344, 384))
            + quad_arc((344, 384), (580, 444), (824, 512))
            + quad_arc((824, 512), (580, 580), (344, 640))
            + quad_arc((344, 640), (500, 724), (748, 784))
            + quad_arc((748, 784), (410, 846), (56, 816))
        )
        core_pts = (
            [(56, 280)]
            + quad_arc((56, 280), (280, 260), (496, 294))
            + quad_arc((496, 294), (330, 344), (240, 418))
            + quad_arc((240, 418), (410, 466), (596, 512))
            + quad_arc((596, 512), (410, 558), (240, 606))
            + quad_arc((240, 606), (330, 680), (496, 730))
            + quad_arc((496, 730), (280, 764), (56, 744))
        )
        hd.polygon(outer_pts, fill=(232, 54, 24, 255))
        hd.polygon(mid_pts, fill=(255, 162, 30, 255))
        hd.polygon(core_pts, fill=(255, 232, 140, 255))
        im.alpha_composite(hi.resize((size, size), Image.LANCZOS))
    elif did == "decal_number_roundel":
        s = 4
        n = size * s
        hi = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        hd = ImageDraw.Draw(hi)
        # Twin cream pinstripes flanking a crimson speedway band
        hd.rectangle([56, 416, n - 56, 430], fill=(242, 236, 220, 255))
        hd.rectangle([56, 438, n - 56, 586], fill=(195, 42, 42, 255))
        hd.rectangle([56, 594, n - 56, 608], fill=(242, 236, 220, 255))
        # Outer dark ink + crimson ring + cream roundel disc
        cx, cy = n // 2, n // 2
        hd.ellipse([cx - 356, cy - 356, cx + 356, cy + 356], fill=(24, 28, 36, 255))
        hd.ellipse([cx - 340, cy - 340, cx + 340, cy + 340], fill=(215, 52, 42, 255))
        hd.ellipse([cx - 314, cy - 314, cx + 314, cy + 314], fill=(244, 240, 228, 255))
        hd.ellipse([cx - 286, cy - 286, cx + 286, cy + 286], outline=(24, 28, 36, 255), width=12)
        hd.text((cx, cy + 12), "07", font=load_font(360, bold=True), fill=(24, 28, 36, 255), anchor="mm")
        im.alpha_composite(hi.resize((size, size), Image.LANCZOS))

    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([14, 14, size - 14, size - 14], radius=28, fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(im, (0, 0), mask)
    ImageDraw.Draw(out).rounded_rectangle([14, 14, size - 14, size - 14], radius=28, outline=(255, 205, 60, 200), width=5)
    fname = f"{did}.png"
    out.save(os.path.join(out_dir, fname))
    return fname, out


def render_plate(pid, title, code, subtitle, bg, fg, out_dir):
    w, h = 512, 256
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([14, 24, w - 14, h - 24], radius=24, fill=(*bg, 255), outline=(*fg, 255), width=8)
    # Bolt holes
    for bx in (44, w - 44):
        for by in (52, h - 52):
            d.ellipse([bx - 8, by - 8, bx + 8, by + 8], fill=(80, 86, 98, 255))
    d.text((w * 0.5, 62), subtitle, font=load_font(26, bold=True), fill=(*fg, 255), anchor="mm")
    d.text((w * 0.5, 146), code, font=load_font(78, bold=True), fill=(*fg, 255), anchor="mm")
    fname = f"{pid}.png"
    im.save(os.path.join(out_dir, fname))
    return fname, im


def build_contact_sheet(swatch_imgs, decal_imgs, plate_imgs, out_dir):
    cols = 8
    tile = 160
    pad = 12
    swatch_rows = math.ceil(len(swatch_imgs) / cols)
    decal_rows = math.ceil(len(decal_imgs) / cols)
    plate_rows = math.ceil(len(plate_imgs) / 4)

    w = cols * tile + (cols + 1) * pad
    h = 70 + swatch_rows * (tile + pad) + 52 + decal_rows * (tile + pad) + 52 + plate_rows * (120 + pad) + 20
    sheet = Image.new("RGBA", (w, h), (22, 25, 33, 255))
    d = ImageDraw.Draw(sheet)
    hdr_font = load_font(24, bold=True)
    cap_font = load_font(12, bold=True)

    y = 20
    d.text((pad, y), "VEHICLE PAINT & FINISH SWATCHES", font=hdr_font, fill=(255, 205, 60, 255))
    y += 38
    for idx, (label, img) in enumerate(swatch_imgs):
        cx = pad + (idx % cols) * (tile + pad)
        cy = y + (idx // cols) * (tile + pad)
        thumb = img.resize((tile - 16, tile - 24), Image.LANCZOS)
        sheet.alpha_composite(thumb, (cx + 8, cy))
        d.text((cx + tile // 2, cy + tile - 10), label[:18], font=cap_font, fill=(235, 236, 240, 255), anchor="mm")

    y += swatch_rows * (tile + pad) + 14
    d.text((pad, y), "DECALS & FINISH OVERLAYS", font=hdr_font, fill=(255, 205, 60, 255))
    y += 38
    for idx, (label, img) in enumerate(decal_imgs):
        cx = pad + (idx % cols) * (tile + pad)
        cy = y + (idx // cols) * (tile + pad)
        thumb = img.resize((tile - 16, tile - 24), Image.LANCZOS)
        sheet.alpha_composite(thumb, (cx + 8, cy))
        d.text((cx + tile // 2, cy + tile - 10), label[:18], font=cap_font, fill=(235, 236, 240, 255), anchor="mm")

    y += decal_rows * (tile + pad) + 14
    d.text((pad, y), "NUMBER PLATES", font=hdr_font, fill=(255, 205, 60, 255))
    y += 38
    pw = (w - pad * 5) // 4
    for idx, (label, img) in enumerate(plate_imgs):
        cx = pad + (idx % 4) * (pw + pad)
        cy = y + (idx // 4) * (120 + pad)
        thumb = img.resize((pw, int(pw * 0.5)), Image.LANCZOS)
        sheet.alpha_composite(thumb, (cx, cy))

    sheet.save(os.path.join(out_dir, "skins_sheet.png"))
    sheet.convert("RGB").save(os.path.join(out_dir, "skins_sheet.jpg"), quality=90)


def sha256_file(path):
    if not os.path.exists(path):
        return None
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def json_hash(payload):
    raw = json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(raw).hexdigest()


def func_sig(*funcs):
    return [inspect.getsource(fn) for fn in funcs]


def load_manifest(path):
    if not os.path.exists(path):
        return {}
    try:
        with open(path, "r", encoding="utf-8") as fh:
            data = json.load(fh)
        return data if isinstance(data, dict) else {}
    except Exception:
        return {}


def resolve_cached_images(items):
    resolved = []
    for label, path, img in items:
        if img is None:
            with Image.open(path) as opened:
                img = opened.convert("RGBA")
        resolved.append((label, img))
    return resolved


def main(out_dir=DEFAULT_OUT, force=False):
    os.makedirs(out_dir, exist_ok=True)
    manifest_path = os.path.join(out_dir, "manifest.json")
    prev_manifest = load_manifest(manifest_path)

    prev_swatches = {e.get("id"): e for e in prev_manifest.get("swatches", []) if isinstance(e, dict)}
    prev_decals = {e.get("id"): e for e in prev_manifest.get("decals", []) if isinstance(e, dict)}
    prev_plates = {e.get("id"): e for e in prev_manifest.get("plates", []) if isinstance(e, dict)}

    swatch_sig = func_sig(render_swatch, clamp_rgb, load_font)
    decal_sig = func_sig(render_decal, load_font)
    plate_sig = func_sig(render_plate, load_font)
    sheet_sig = func_sig(build_contact_sheet, load_font)

    rendered = 0
    skipped = 0
    manifest = {"swatches": [], "decals": [], "plates": []}

    swatch_items = []
    for s in SKINS:
        sid, name, group, rarity, rgb, finish, stripe, glow = s
        fname = f"swatch_{sid}.png"
        out_path = os.path.join(out_dir, fname)
        spec_hash = json_hash({
            "kind": "swatch",
            "spec": [
                sid,
                name,
                group,
                rarity,
                list(rgb),
                finish,
                list(stripe) if stripe else None,
                list(glow) if glow else None,
            ],
            "rarityBorder": RARITY_BORDER[rarity],
            "renderer": swatch_sig,
        })
        prev = prev_swatches.get(sid, {})
        disk_sha = sha256_file(out_path)
        if not force and disk_sha is not None and prev.get("hash") == spec_hash and prev.get("fileSha256") == disk_sha:
            img = None
            file_sha = disk_sha
            skipped += 1
        else:
            fname, img = render_swatch(s, out_dir)
            file_sha = sha256_file(out_path)
            rendered += 1
        swatch_items.append((name, out_path, img))
        manifest["swatches"].append({
            "id": sid,
            "name": name,
            "group": group,
            "rarity": rarity,
            "rarityName": RARITY_NAMES[rarity],
            "finish": finish,
            "rgb": list(rgb),
            "stripe": list(stripe) if stripe else None,
            "glow": list(glow) if glow else None,
            "file": f"assets/ui/skins/{fname}",
            "hash": spec_hash,
            "fileSha256": file_sha,
        })

    decal_items = []
    for did, name in DECALS:
        fname = f"{did}.png"
        out_path = os.path.join(out_dir, fname)
        spec_hash = json_hash({
            "kind": "decal",
            "id": did,
            "name": name,
            "renderer": decal_sig,
        })
        prev = prev_decals.get(did, {})
        disk_sha = sha256_file(out_path)
        if not force and disk_sha is not None and prev.get("hash") == spec_hash and prev.get("fileSha256") == disk_sha:
            img = None
            file_sha = disk_sha
            skipped += 1
        else:
            fname, img = render_decal(did, name, out_dir)
            file_sha = sha256_file(out_path)
            rendered += 1
        decal_items.append((name, out_path, img))
        manifest["decals"].append({
            "id": did,
            "name": name,
            "file": f"assets/ui/skins/{fname}",
            "hash": spec_hash,
            "fileSha256": file_sha,
        })

    plate_items = []
    for pid, name, code, sub, bg, fg in PLATES:
        fname = f"{pid}.png"
        out_path = os.path.join(out_dir, fname)
        spec_hash = json_hash({
            "kind": "plate",
            "spec": [pid, name, code, sub, list(bg), list(fg)],
            "renderer": plate_sig,
        })
        prev = prev_plates.get(pid, {})
        disk_sha = sha256_file(out_path)
        if not force and disk_sha is not None and prev.get("hash") == spec_hash and prev.get("fileSha256") == disk_sha:
            img = None
            file_sha = disk_sha
            skipped += 1
        else:
            fname, img = render_plate(pid, name, code, sub, bg, fg, out_dir)
            file_sha = sha256_file(out_path)
            rendered += 1
        plate_items.append((name, out_path, img))
        manifest["plates"].append({
            "id": pid,
            "name": name,
            "code": code,
            "file": f"assets/ui/skins/{fname}",
            "hash": spec_hash,
            "fileSha256": file_sha,
        })

    sheet_png_path = os.path.join(out_dir, "skins_sheet.png")
    sheet_jpg_path = os.path.join(out_dir, "skins_sheet.jpg")
    sheet_hash = json_hash({
        "kind": "contactSheet",
        "swatches": [e["hash"] for e in manifest["swatches"]],
        "decals": [e["hash"] for e in manifest["decals"]],
        "plates": [e["hash"] for e in manifest["plates"]],
        "renderer": sheet_sig,
    })
    sheet_png_sha = sha256_file(sheet_png_path)
    sheet_jpg_sha = sha256_file(sheet_jpg_path)
    if (
        not force
        and sheet_png_sha is not None
        and sheet_jpg_sha is not None
        and prev_manifest.get("contactSheetHash") == sheet_hash
        and prev_manifest.get("contactSheetSha256") == sheet_png_sha
        and prev_manifest.get("contactSheetJpgSha256") == sheet_jpg_sha
    ):
        skipped += 2
    else:
        build_contact_sheet(
            resolve_cached_images(swatch_items),
            resolve_cached_images(decal_items),
            resolve_cached_images(plate_items),
            out_dir,
        )
        sheet_png_sha = sha256_file(sheet_png_path)
        sheet_jpg_sha = sha256_file(sheet_jpg_path)
        rendered += 2

    manifest["contactSheet"] = "assets/ui/skins/skins_sheet.png"
    manifest["contactSheetHash"] = sheet_hash
    manifest["contactSheetSha256"] = sheet_png_sha
    manifest["contactSheetJpgSha256"] = sheet_jpg_sha

    new_raw = json.dumps(manifest, indent=2) + "\n"
    existing_raw = None
    if os.path.exists(manifest_path):
        try:
            with open(manifest_path, "r", encoding="utf-8") as fh:
                existing_raw = fh.read()
        except Exception:
            existing_raw = None
    if force or existing_raw != new_raw:
        with open(manifest_path, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(new_raw)

    print(
        f"Rendered {rendered}, skipped {skipped} unchanged files "
        f"({len(swatch_items)} swatches, {len(decal_items)} decals, {len(plate_items)} plates) in {out_dir}"
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate vehicle skin swatches, decals, plates, and manifest.")
    parser.add_argument("outdir", nargs="?", default=DEFAULT_OUT, help="Output directory")
    parser.add_argument("--force", action="store_true", help="Re-render all textures even when cached hashes match")
    cli = parser.parse_args(sys.argv[1:])
    main(cli.outdir, force=cli.force)
