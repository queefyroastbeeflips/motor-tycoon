"""Generate Roblox store page art pack for Motor Tycoon (G13).

Outputs 9 PNGs into assets/store/ (or an optional output directory CLI arg):
  - icon_512.png (512x512 game icon)
  - banner_1920x1080.png (1920x1080 store banner / experience thumbnail)
  - frame_1_haul.png (1920x1080 tow & haul key art)
  - frame_2_wrecks.png (1920x1080 wreck stripping & parts key art)
  - frame_3_yard.png (1920x1080 yard build & automation key art)
  - frame_4_upgrades.png (1920x1080 garage, fleet & skins key art)
  - frame_5_rare_finds.png (1920x1080 rare finds & Salvage Codex key art)
  - frame_6_recovery_fleet.png (1920x1080 recovery & tow fleet key art)
  - frame_7_season1_dustbowl.png (1920x1080 Season 1 Dustbowl & Legend Wreck key art)

Usage:
  python tools/art/make_store_pack.py [OUTDIR]
"""

from __future__ import annotations

import os
import sys
from pathlib import Path
from typing import Iterable

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUT = ROOT / "assets" / "store"

# Motor Tycoon UI palette (matches src/client/UiKit.luau)
INK_DEEP = (16, 19, 25)
INK = (24, 28, 36)
CARD = (36, 41, 52)
ROW = (46, 52, 66)
ROW_BORDER = (68, 76, 94)
TRACK = (20, 23, 30)
TEXT = (246, 246, 240)
MUTED = (175, 182, 196)
GOLD = (255, 205, 60)
AMBER = (215, 145, 45)
GREEN = (50, 140, 80)
BLUE = (60, 110, 170)
CYAN = (95, 215, 240)
PURPLE = (165, 95, 230)

W, H = 1920, 1080


def asset(rel_path: str) -> Path:
    path = ROOT / rel_path
    if not path.exists():
        raise FileNotFoundError(f"Missing repo asset: {path}")
    return path


def load_font(size: int, weight: str = "bold") -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    win_fonts = Path(os.environ.get("WINDIR", r"C:\Windows")) / "Fonts"
    candidates_by_weight = {
        "black": [
            win_fonts / "seguibl.ttf",
            win_fonts / "ariblk.ttf",
            win_fonts / "impact.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        ],
        "bold": [
            win_fonts / "segoeuib.ttf",
            win_fonts / "arialbd.ttf",
            win_fonts / "calibrib.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        ],
        "semi": [
            win_fonts / "seguisb.ttf",
            win_fonts / "segoeuib.ttf",
            win_fonts / "arialbd.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        ],
        "mono": [
            win_fonts / "consolab.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf",
        ],
    }
    for candidate in candidates_by_weight.get(weight, candidates_by_weight["bold"]):
        if Path(candidate).exists():
            try:
                return ImageFont.truetype(str(candidate), size)
            except OSError:
                continue
    return ImageFont.load_default()


def cover_crop(
    im: Image.Image,
    target_w: int,
    target_h: int,
    focus_x: float = 0.5,
    focus_y: float = 0.5,
) -> Image.Image:
    """Scale and crop an image to completely cover (target_w, target_h)."""
    im = im.convert("RGBA")
    src_w, src_h = im.size
    scale = max(target_w / src_w, target_h / src_h)
    new_w = max(target_w, int(round(src_w * scale)))
    new_h = max(target_h, int(round(src_h * scale)))
    resized = im.resize((new_w, new_h), Image.Resampling.LANCZOS)
    if scale > 1.2:
        resized = resized.filter(ImageFilter.UnsharpMask(radius=1.0, percent=75, threshold=3))
    left = int(round((new_w - target_w) * max(0.0, min(1.0, focus_x))))
    top = int(round((new_h - target_h) * max(0.0, min(1.0, focus_y))))
    return resized.crop((left, top, left + target_w, top + target_h))


def contain_fit(im: Image.Image, max_w: int, max_h: int) -> Image.Image:
    """Resize an image preserving aspect ratio so it fits inside (max_w, max_h)."""
    im = im.convert("RGBA")
    src_w, src_h = im.size
    scale = min(max_w / src_w, max_h / src_h)
    new_w = max(1, int(round(src_w * scale)))
    new_h = max(1, int(round(src_h * scale)))
    return im.resize((new_w, new_h), Image.Resampling.LANCZOS)


def fit_studio_pad(
    im: Image.Image,
    target_w: int,
    target_h: int,
    y_bias: float = 0.45,
) -> Image.Image:
    """Fit a studio render inside (target_w, target_h) without cropping edges, extending studio sky/floor."""
    im = im.convert("RGBA")
    fitted = contain_fit(im, target_w, target_h)
    fw, fh = fitted.size
    top_col = im.getpixel((im.width // 2, 2))
    bot_col = im.getpixel((im.width // 2, im.height - 3))
    bg = Image.new("RGBA", (target_w, target_h), top_col)
    oy = int(round((target_h - fh) * y_bias))
    ox = (target_w - fw) // 2
    d = ImageDraw.Draw(bg)
    split_y = oy + int(fh * 0.55)
    d.rectangle([0, 0, target_w, split_y], fill=top_col)
    d.rectangle([0, split_y, target_w, target_h], fill=bot_col)
    # Smoothly paint side/vertical extension strips from edge pixels of fitted image
    if fw < target_w:
        left_strip = fitted.crop((0, 0, 1, fh)).resize((ox + 1, fh), Image.Resampling.BILINEAR)
        right_strip = fitted.crop((fw - 1, 0, fw, fh)).resize((target_w - ox - fw + 1, fh), Image.Resampling.BILINEAR)
        bg.paste(left_strip, (0, oy))
        bg.paste(right_strip, (ox + fw - 1, oy))
    if oy > 0:
        top_strip = fitted.crop((0, 0, fw, 1)).resize((fw, oy + 1), Image.Resampling.BILINEAR)
        bg.paste(top_strip, (ox, 0))
    if oy + fh < target_h:
        bot_strip = fitted.crop((0, fh - 1, fw, fh)).resize((fw, target_h - oy - fh + 1), Image.Resampling.BILINEAR)
        bg.paste(bot_strip, (ox, oy + fh - 1))
    bg.paste(fitted, (ox, oy))
    return bg


def draw_shadow_text(
    canvas: Image.Image,
    xy: tuple[int, int],
    text: str,
    font: ImageFont.ImageFont,
    fill: tuple[int, int, int] = TEXT,
    shadow_offset: tuple[int, int] = (3, 3),
    shadow_alpha: int = 210,
    anchor: str | None = None,
) -> None:
    draw = ImageDraw.Draw(canvas)
    sx = xy[0] + shadow_offset[0]
    sy = xy[1] + shadow_offset[1]
    draw.text((sx, sy), text, font=font, fill=(*INK_DEEP, shadow_alpha), anchor=anchor)
    draw.text(xy, text, font=font, fill=(*fill, 255), anchor=anchor)


def draw_backdrop(
    w: int = W,
    h: int = H,
    top_col: tuple[int, int, int] = INK_DEEP,
    bot_col: tuple[int, int, int] = INK,
    glow_col: tuple[int, int, int] = AMBER,
    glow_xy: tuple[float, float] = (0.82, 0.20),
) -> Image.Image:
    """Create a dark-slate gradient canvas with subtle technical grid and warm glow."""
    grad = Image.new("RGBA", (1, h))
    gdraw = ImageDraw.Draw(grad)
    for y in range(h):
        t = y / max(1, h - 1)
        col = tuple(int(top_col[i] * (1.0 - t) + bot_col[i] * t) for i in range(3))
        gdraw.point((0, y), fill=(*col, 255))
    canvas = grad.resize((w, h), Image.Resampling.BILINEAR)

    # Subtle blueprint grid lines
    grid = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grid)
    step = 64
    for x in range(0, w, step):
        gd.line([(x, 0), (x, h)], fill=(255, 255, 255, 9), width=1)
    for y in range(0, h, step):
        gd.line([(0, y), (w, y)], fill=(255, 255, 255, 9), width=1)
    canvas = Image.alpha_composite(canvas, grid)

    # Soft radial accent glow
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gld = ImageDraw.Draw(glow)
    cx, cy = int(w * glow_xy[0]), int(h * glow_xy[1])
    max_r = int(max(w, h) * 0.45)
    gld.ellipse([cx - max_r, cy - max_r, cx + max_r, cy + max_r], fill=(*glow_col, 38))
    glow = glow.filter(ImageFilter.GaussianBlur(140))
    return Image.alpha_composite(canvas, glow)


def aa_rounded_mask(
    size: tuple[int, int],
    radius: int,
    extra_bottom: int = 0,
    scale: int = 4,
) -> Image.Image:
    """Create an anti-aliased rounded-rectangle alpha mask using supersampling."""
    w, h = size
    sw, sh = w * scale, (h + extra_bottom) * scale
    hi = Image.new("L", (sw, sh), 0)
    hd = ImageDraw.Draw(hi)
    hd.rounded_rectangle([0, 0, sw - 1, sh - 1], radius=radius * scale, fill=255)
    if extra_bottom > 0:
        hi = hi.crop((0, 0, sw, h * scale))
    return hi.resize((w, h), Image.Resampling.LANCZOS)


def resize_straight_rgba(im: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Resample RGB and Alpha independently so supersampled primitives never pull black into AA edges."""
    r, g, b, a = im.convert("RGBA").split()
    return Image.merge(
        "RGBA",
        (
            r.resize(size, Image.Resampling.LANCZOS),
            g.resize(size, Image.Resampling.LANCZOS),
            b.resize(size, Image.Resampling.LANCZOS),
            a.resize(size, Image.Resampling.LANCZOS),
        ),
    )


def aa_rounded_rectangle(
    canvas: Image.Image,
    box: tuple[int, int, int, int],
    radius: int,
    fill: tuple[int, int, int, int] | None = None,
    outline: tuple[int, int, int, int] | None = None,
    width: int = 1,
    scale: int = 4,
) -> None:
    """Draw a supersampled anti-aliased rounded rectangle onto an RGBA canvas."""
    x0, y0, x1, y1 = box
    pad = max(2, width)
    ox0, oy0 = x0 - pad, y0 - pad
    bw, bh = (x1 - x0) + pad * 2 + 1, (y1 - y0) + pad * 2 + 1
    seed = outline if outline is not None else (fill if fill is not None else (0, 0, 0, 0))
    hi = Image.new("RGBA", (bw * scale, bh * scale), (seed[0], seed[1], seed[2], 0))
    hd = ImageDraw.Draw(hi)
    local_box = [pad * scale, pad * scale, (x1 - ox0) * scale, (y1 - oy0) * scale]
    hd.rounded_rectangle(
        local_box,
        radius=radius * scale,
        fill=fill,
        outline=outline,
        width=width * scale,
    )
    lo = resize_straight_rgba(hi, (bw, bh))
    canvas.alpha_composite(lo, (ox0, oy0))


def aa_ellipse(
    canvas: Image.Image,
    box: tuple[int, int, int, int],
    fill: tuple[int, int, int, int] | None = None,
    outline: tuple[int, int, int, int] | None = None,
    width: int = 1,
    scale: int = 4,
) -> None:
    """Draw a supersampled anti-aliased ellipse onto an RGBA canvas."""
    x0, y0, x1, y1 = box
    pad = max(2, width)
    ox0, oy0 = x0 - pad, y0 - pad
    bw, bh = (x1 - x0) + pad * 2 + 1, (y1 - y0) + pad * 2 + 1
    seed = outline if outline is not None else (fill if fill is not None else (0, 0, 0, 0))
    hi = Image.new("RGBA", (bw * scale, bh * scale), (seed[0], seed[1], seed[2], 0))
    hd = ImageDraw.Draw(hi)
    local_box = [pad * scale, pad * scale, (x1 - ox0) * scale, (y1 - oy0) * scale]
    hd.ellipse(local_box, fill=fill, outline=outline, width=width * scale)
    lo = resize_straight_rgba(hi, (bw, bh))
    canvas.alpha_composite(lo, (ox0, oy0))


def draw_rounded_box(
    canvas: Image.Image,
    box: tuple[int, int, int, int],
    fill: tuple[int, int, int, int] = (*CARD, 255),
    outline: tuple[int, int, int, int] = (*ROW_BORDER, 255),
    radius: int = 18,
    width: int = 2,
    shadow: bool = True,
) -> None:
    if shadow:
        sh = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        x0, y0, x1, y1 = box
        sd.rounded_rectangle([x0 + 4, y0 + 8, x1 + 4, y1 + 8], radius=radius, fill=(8, 10, 14, 150))
        sh = sh.filter(ImageFilter.GaussianBlur(10))
        canvas.alpha_composite(sh)
    aa_rounded_rectangle(canvas, box, radius=radius, fill=fill, outline=outline, width=width)


def draw_pill(
    canvas: Image.Image,
    xy: tuple[int, int],
    text: str,
    fill: tuple[int, int, int] = GOLD,
    text_col: tuple[int, int, int] = INK_DEEP,
    outline: tuple[int, int, int] | None = None,
    font_size: int = 22,
    pad_x: int = 20,
    pad_y: int = 10,
) -> tuple[int, int, int, int]:
    d = ImageDraw.Draw(canvas)
    font = load_font(font_size, "black")
    tb = d.textbbox((0, 0), text, font=font)
    tw, th = tb[2] - tb[0], tb[3] - tb[1]
    x0, y0 = xy
    x1 = x0 + tw + pad_x * 2
    y1 = y0 + th + pad_y * 2
    aa_rounded_rectangle(
        canvas,
        (x0, y0, x1, y1),
        radius=(y1 - y0) // 2,
        fill=(*fill, 255),
        outline=(*(outline or fill), 255),
        width=2,
    )
    tx = (x0 + x1) // 2
    ty = (y0 + y1) // 2
    d.text((tx, ty), text, font=font, fill=(*text_col, 255), anchor="mm")
    return (x0, y0, x1, y1)


def paste_icon(
    canvas: Image.Image,
    rel_path: str,
    box_center: tuple[int, int],
    size: int,
    drop_shadow: bool = True,
) -> None:
    with Image.open(asset(rel_path)) as opened:
        icon = opened.convert("RGBA")
    icon = contain_fit(icon, size, size)
    iw, ih = icon.size
    x = box_center[0] - iw // 2
    y = box_center[1] - ih // 2
    if drop_shadow:
        alpha = icon.getchannel("A")
        sh_img = Image.new("RGBA", (iw, ih), (*INK_DEEP, 0))
        sh_img.putalpha(alpha.point(lambda a: int(a * 0.55)))
        sh_layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        sh_layer.paste(sh_img, (x + 3, y + 5))
        sh_layer = sh_layer.filter(ImageFilter.GaussianBlur(4))
        canvas.alpha_composite(sh_layer)
    canvas.alpha_composite(icon, (x, y))


def paste_framed_photo(
    canvas: Image.Image,
    rel_path: str,
    box: tuple[int, int, int, int],
    outline: tuple[int, int, int] = GOLD,
    radius: int = 18,
    focus_x: float = 0.5,
    focus_y: float = 0.5,
    caption: str | None = None,
    caption_sub: str | None = None,
    border_width: int = 3,
    source_crop_norm: tuple[float, float, float, float] | None = None,
    studio_pad: bool = False,
    y_bias: float = 0.42,
) -> None:
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0, y1 - y0
    draw_rounded_box(canvas, box, fill=(*CARD, 255), outline=(*outline, 255), radius=radius, width=border_width)

    pad = 4
    inner_w, inner_h = bw - pad * 2, bh - pad * 2
    with Image.open(asset(rel_path)) as opened:
        src = opened.convert("RGBA")
    if source_crop_norm is not None:
        sw, sh = src.size
        cx0, cy0, cx1, cy1 = source_crop_norm
        src = src.crop((int(sw * cx0), int(sh * cy0), int(sw * cx1), int(sh * cy1)))
    if studio_pad:
        cropped = fit_studio_pad(src, inner_w, inner_h, y_bias=y_bias)
    else:
        cropped = cover_crop(src, inner_w, inner_h, focus_x=focus_x, focus_y=focus_y)

    # Optional bottom gradient scrim for caption legibility
    if caption:
        scrim_h = min(132, inner_h // 2)
        scrim = Image.new("RGBA", (inner_w, scrim_h), (0, 0, 0, 0))
        sd = ImageDraw.Draw(scrim)
        for row in range(scrim_h):
            alpha = int(230 * (row / max(1, scrim_h - 1)) ** 1.25)
            sd.line([(0, row), (inner_w, row)], fill=(*INK_DEEP, alpha))
        cropped.alpha_composite(scrim, (0, inner_h - scrim_h))

    mask = aa_rounded_mask((inner_w, inner_h), radius=max(4, radius - 3))
    canvas.paste(cropped, (x0 + pad, y0 + pad), mask)

    # Re-stroke border crisp on top
    aa_rounded_rectangle(canvas, box, radius=radius, outline=(*outline, 255), width=border_width)

    if caption:
        f_cap = load_font(25, "black")
        f_sub = load_font(19, "semi")
        sub_y = y1 - 36
        cap_y = sub_y - 30 if caption_sub else y1 - 44
        draw_shadow_text(canvas, (x0 + 24, cap_y), caption, f_cap, fill=GOLD)
        if caption_sub:
            draw_shadow_text(canvas, (x0 + 24, sub_y), caption_sub, f_sub, fill=TEXT)


def draw_header(
    canvas: Image.Image,
    tag_text: str,
    title_text: str,
    badge_path: str,
    right_label: str,
    accent: tuple[int, int, int] = GOLD,
) -> None:
    box = (64, 42, W - 64, 156)
    draw_rounded_box(canvas, box, fill=(*CARD, 245), outline=(*accent, 210), radius=18, width=2)
    pill_box = draw_pill(canvas, (88, 72), tag_text, fill=accent, text_col=INK_DEEP, font_size=22)

    title_font = load_font(46, "black")
    title_x = pill_box[2] + 28
    draw_shadow_text(canvas, (title_x, 70), title_text, title_font, fill=TEXT)

    # Right badge + label pill
    paste_icon(canvas, badge_path, (W - 122, 99), 86)
    lbl_font = load_font(21, "bold")
    d = ImageDraw.Draw(canvas)
    tb = d.textbbox((0, 0), right_label, font=lbl_font)
    lw = tb[2] - tb[0]
    pill_x0 = W - 184 - lw - 34
    aa_rounded_rectangle(
        canvas,
        (pill_x0, 77, W - 184, 121),
        radius=22,
        fill=(*ROW, 255),
        outline=(*ROW_BORDER, 255),
        width=2,
    )
    draw_shadow_text(canvas, ((pill_x0 + W - 184) // 2, 99), right_label, lbl_font, fill=MUTED, anchor="mm")


def draw_progress_bar(
    canvas: Image.Image,
    box: tuple[int, int, int, int],
    label: str,
    value_text: str,
    ratio: float,
    fill_col: tuple[int, int, int] = GOLD,
) -> None:
    x0, y0, x1, y1 = box
    f_lbl = load_font(20, "bold")
    f_val = load_font(20, "black")
    draw_shadow_text(canvas, (x0, y0), label, f_lbl, fill=TEXT)
    d = ImageDraw.Draw(canvas)
    vb = d.textbbox((0, 0), value_text, font=f_val)
    draw_shadow_text(canvas, (x1 - (vb[2] - vb[0]), y0), value_text, f_val, fill=fill_col)

    bar_y0 = y0 + 32
    bar_y1 = y1
    aa_rounded_rectangle(
        canvas,
        (x0, bar_y0, x1, bar_y1),
        radius=10,
        fill=(*TRACK, 255),
        outline=(*ROW_BORDER, 255),
        width=2,
    )
    fill_w = max(18, int((x1 - x0 - 4) * max(0.0, min(1.0, ratio))))
    aa_rounded_rectangle(
        canvas,
        (x0 + 2, bar_y0 + 2, x0 + 2 + fill_w, bar_y1 - 2),
        radius=8,
        fill=(*fill_col, 255),
    )


def build_icon_512(out_dir: Path) -> Path:
    size = 512
    # Crop tightly to the TowTruck band so fit_studio_pad creates generous clean sky above for the title
    with Image.open(asset("docs/LAUNCH_KIT/art/icon_512_3d.png")) as opened:
        raw = opened.convert("RGBA")
    rw, rh = raw.size
    cropped = raw.crop((int(rw * 0.03), int(rh * 0.21), int(rw * 0.96), int(rh * 0.80)))
    canvas = fit_studio_pad(cropped, size, size, y_bias=0.86)

    # Top dark-slate atmospheric scrim for title legibility
    top_scrim = Image.new("RGBA", (size, 196), (0, 0, 0, 0))
    td = ImageDraw.Draw(top_scrim)
    for y in range(196):
        alpha = int(242 * (1.0 - y / 196.0) ** 1.2)
        td.line([(0, y), (size, y)], fill=(*INK_DEEP, alpha))
    canvas.alpha_composite(top_scrim, (0, 0))

    # Bottom scrim
    bot_scrim = Image.new("RGBA", (size, 84), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bot_scrim)
    for y in range(84):
        alpha = int(175 * (y / 84.0) ** 1.4)
        bd.line([(0, y), (size, y)], fill=(*INK_DEEP, alpha))
    canvas.alpha_composite(bot_scrim, (0, size - 84))

    # Bold centered title cleanly in the sky above the cab roof
    f1 = load_font(56, "black")
    f2 = load_font(60, "black")
    draw_shadow_text(canvas, (size // 2, 18), "MOTOR", f1, fill=TEXT, shadow_offset=(4, 5), anchor="ma")
    draw_shadow_text(canvas, (size // 2, 74), "TYCOON", f2, fill=GOLD, shadow_offset=(4, 5), anchor="ma")

    # Small corner gold-bolt emblem (4x supersampled anti-aliased circle)
    badge_cx, badge_cy, r = size - 56, size - 56, 36
    aa_ellipse(
        canvas,
        (badge_cx - r, badge_cy - r, badge_cx + r, badge_cy + r),
        fill=(*INK_DEEP, 235),
        outline=(*GOLD, 255),
        width=3,
    )
    paste_icon(canvas, "assets/ui/icons/meshy/gold-bolt.png", (badge_cx, badge_cy), 50, drop_shadow=False)

    # Outer dark slate & gold frame (4x supersampled anti-aliased rounded corners)
    aa_rounded_rectangle(canvas, (8, 8, size - 9, size - 9), radius=34, outline=(*GOLD, 255), width=5)
    aa_rounded_rectangle(canvas, (2, 2, size - 3, size - 3), radius=38, outline=(*INK_DEEP, 255), width=6)

    out_path = out_dir / "icon_512.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def build_banner_1920(out_dir: Path) -> Path:
    # Base: 3D Blender yard scene shifted right so vehicles & crane sit cleanly on the right two-thirds
    with Image.open(asset("docs/CONTENT/art/yard_scene.jpg")) as opened:
        yard = opened.convert("RGBA")
    yard_enh = ImageEnhance.Contrast(yard).enhance(1.08)
    yard_enh = ImageEnhance.Color(yard_enh).enhance(1.12)
    canvas = cover_crop(yard_enh, W, H, focus_x=0.72, focus_y=0.58)

    # Rich left dark-slate hero gradient scrim
    scrim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(scrim)
    for x in range(1240):
        if x < 520:
            alpha = 246
        else:
            t = (x - 520) / (1240 - 520)
            alpha = int(246 * (1.0 - t) ** 1.45)
        sd.line([(x, 0), (x, H)], fill=(*INK_DEEP, alpha))
    canvas = Image.alpha_composite(canvas, scrim)

    # Subtle bottom dark edge vignette
    v_bot = Image.new("RGBA", (W, 180), (0, 0, 0, 0))
    vd = ImageDraw.Draw(v_bot)
    for y in range(180):
        vd.line([(0, y), (W, y)], fill=(*INK_DEEP, int(195 * (y / 180.0) ** 1.5)))
    canvas.alpha_composite(v_bot, (0, H - 180))

    # Left hero branding block
    pill_box = draw_pill(canvas, (84, 96), "SCRAPYARD SALVAGE TYCOON", fill=CARD, text_col=GOLD, outline=AMBER, font_size=24)
    draw_pill(
        canvas,
        (pill_box[2] + 18, 96),
        "SEASON 1  \u2022  DUSTBOWL",
        fill=GOLD,
        text_col=INK_DEEP,
        outline=AMBER,
        font_size=24,
    )

    f_motor = load_font(148, "black")
    f_tycoon = load_font(148, "black")
    draw_shadow_text(canvas, (82, 182), "MOTOR", f_motor, fill=TEXT, shadow_offset=(6, 8))
    draw_shadow_text(canvas, (82, 326), "TYCOON", f_tycoon, fill=GOLD, shadow_offset=(6, 8))

    aa_rounded_rectangle(canvas, (86, 514, 420, 524), radius=5, fill=(*GOLD, 255))

    f_sub = load_font(34, "bold")
    draw_shadow_text(canvas, (86, 554), "HAUL WRECKS. STRIP PARTS.", f_sub, fill=TEXT)
    draw_shadow_text(canvas, (86, 602), "BUILD AN AUTOMATED EMPIRE.", f_sub, fill=MUTED)

    # 3 crisp feature cards on bottom-left
    features = [
        ("assets/ui/icons/icon_Winch.png", "TOW & HAUL"),
        ("assets/ui/icons/meshy/engine.png", "STRIP PARTS"),
        ("assets/ui/icons/meshy/gold-bolt.png", "RARE FINDS"),
    ]
    card_w, card_h, gap = 228, 178, 22
    start_x, start_y = 86, 706
    f_feat = load_font(22, "black")
    for idx, (icon_path, label) in enumerate(features):
        cx0 = start_x + idx * (card_w + gap)
        cbox = (cx0, start_y, cx0 + card_w, start_y + card_h)
        draw_rounded_box(canvas, cbox, fill=(*CARD, 238), outline=(*AMBER, 230), radius=18, width=2)
        paste_icon(canvas, icon_path, (cx0 + card_w // 2, start_y + 72), 92)
        draw_shadow_text(canvas, (cx0 + card_w // 2, start_y + 144), label, f_feat, fill=GOLD, anchor="mm")

    # Right inset spotlight: New Heavy Wrecker hero render
    paste_framed_photo(
        canvas,
        "assets/previews/HeavyWrecker.png",
        (1340, 58, W - 76, 368),
        outline=GOLD,
        radius=18,
        focus_x=0.52,
        focus_y=0.56,
        caption="NEW RECOVERY FLEET",
        caption_sub="WRECKERS, BUGGIES & DUMP TRUCKS",
    )

    # Outer border
    aa_rounded_rectangle(canvas, (18, 18, W - 19, H - 19), radius=24, outline=(*GOLD, 210), width=4)

    out_path = out_dir / "banner_1920x1080.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def build_frame_1_haul(out_dir: Path) -> Path:
    canvas = draw_backdrop(glow_col=AMBER, glow_xy=(0.25, 0.35))
    draw_header(
        canvas,
        "01  •  TOW & HAUL",
        "HOOK WRECKS & HAUL CONTRACTS",
        "assets/ui/badges/badge_tow_pro.png",
        "CREW HAULING",
    )

    # Primary Heavy Wrecker hero card (studio Blender render; >1.2x upscale gets crisp UnsharpMask in cover_crop)
    paste_framed_photo(
        canvas,
        "assets/previews/HeavyWrecker.png",
        (64, 184, 1216, 732),
        outline=GOLD,
        radius=20,
        focus_x=0.52,
        focus_y=0.56,
        caption="HEAVY WRECKER  •  CRANE & WINCH",
        caption_sub="HOOK STRANDED TRUCKS & HAUL WRECKS TO YOUR YARD",
    )

    # Bottom twin recovery & flatbed cards
    paste_framed_photo(
        canvas,
        "assets/previews/RollbackWrecker.png",
        (64, 758, 626, 1024),
        outline=AMBER,
        radius=18,
        focus_x=0.52,
        focus_y=0.58,
        caption="ROLLBACK WRECKER",
        caption_sub="TILTED DECK & CLASS 4 TOW",
    )
    paste_framed_photo(
        canvas,
        "assets/previews/RecoveryBuggy.png",
        (652, 758, 1216, 1024),
        outline=AMBER,
        radius=18,
        focus_x=0.52,
        focus_y=0.58,
        caption="RECOVERY BUGGY",
        caption_sub="OFF-ROAD TRAIL RESCUE",
    )

    # Right contract telemetry panel
    panel = (1248, 184, W - 64, 1024)
    draw_rounded_box(canvas, panel, fill=(*CARD, 250), outline=(*GOLD, 220), radius=20, width=3)

    draw_rounded_box(
        canvas,
        (1272, 206, W - 88, 276),
        fill=(*ROW, 255),
        outline=(*ROW_BORDER, 255),
        radius=14,
        width=2,
        shadow=False,
    )
    paste_icon(canvas, "assets/ui/icons/icon_Winch.png", (1316, 241), 50)
    draw_shadow_text(canvas, (1358, 224), "ACTIVE HAUL CONTRACT", load_font(27, "black"), fill=GOLD)

    # Route strip inside panel
    route_box = (1280, 298, W - 96, 444)
    draw_rounded_box(canvas, route_box, fill=(*ROW, 255), outline=(*ROW_BORDER, 255), radius=14, width=2, shadow=False)
    draw_shadow_text(canvas, (1304, 314), "ROUTE: WESTFIELD LOOP  ->  YOUR YARD", load_font(20, "bold"), fill=MUTED)
    d = ImageDraw.Draw(canvas)
    d.line([(1350, 386), (1760, 386)], fill=(*GOLD, 220), width=5)
    paste_icon(canvas, "assets/ui/minimap/minimap_truck.png", (1350, 386), 54)
    paste_icon(canvas, "assets/ui/minimap/minimap_wreck_dot.png", (1555, 386), 44)
    paste_icon(canvas, "assets/ui/minimap/minimap_yard.png", (1760, 386), 56)

    # Telemetry bars
    draw_progress_bar(canvas, (1282, 476, W - 98, 534), "WINCH TENSION", "HEAVY RATED", 0.86, GOLD)
    draw_progress_bar(canvas, (1282, 560, W - 98, 618), "CARGO LOAD BONUS", "FULL LOAD +25%", 0.92, GREEN)
    draw_progress_bar(canvas, (1282, 644, W - 98, 702), "CONTRACT PAYOUT", "+$2,400", 0.78, BLUE)

    # Bottom highlight rows
    rows = [
        ("assets/ui/badges/badge_full_load.png", "FULL LOAD BONUS", "Pack 90%+ cargo for extra payout"),
        ("assets/ui/minimap/minimap_goal_star.png", "CONVOY CO-OP READY", "Team up on multi-truck haul orders"),
    ]
    for idx, (ico, title, desc) in enumerate(rows):
        ry0 = 736 + idx * 126
        rbox = (1280, ry0, W - 96, ry0 + 106)
        draw_rounded_box(canvas, rbox, fill=(*ROW, 255), outline=(*ROW_BORDER, 255), radius=14, width=2, shadow=False)
        paste_icon(canvas, ico, (1336, ry0 + 53), 68)
        draw_shadow_text(canvas, (1390, ry0 + 22), title, load_font(23, "black"), fill=TEXT)
        draw_shadow_text(canvas, (1390, ry0 + 56), desc, load_font(19, "semi"), fill=MUTED)

    out_path = out_dir / "frame_1_haul.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def build_frame_2_wrecks(out_dir: Path) -> Path:
    canvas = draw_backdrop(glow_col=AMBER, glow_xy=(0.5, 0.25))
    draw_header(
        canvas,
        "02  •  DISMANTLE & SALVAGE",
        "STRIP WRECKS INTO VALUABLE PARTS",
        "assets/ui/badges/badge_tool_time.png",
        "PART EXTRACTION",
    )

    # Top split: 3 complete wrecks on left + utility salvage trailer on right (matched aspect ratios, zero stretching)
    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/wrecks_sheet.png",
        (64, 184, 1244, 608),
        outline=GOLD,
        radius=20,
        source_crop_norm=(0.01, 0.10, 0.83, 0.95),
        focus_x=0.5,
        focus_y=0.55,
        caption="SALVAGEABLE WRECK CLASSES",
        caption_sub="SEDANS, COUPES & VANS ACROSS EVERY REGION",
    )
    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/work_UtilityTrailer.png",
        (1272, 184, W - 64, 608),
        outline=AMBER,
        radius=20,
        studio_pad=True,
        y_bias=0.35,
        caption="SCRAP HAUL TRAILER",
        caption_sub="LOAD STRIPPED HULL PARTS",
    )

    # Bottom-left: 8 extracted parts/materials tiles
    left_panel = (64, 636, 1172, 1024)
    draw_rounded_box(canvas, left_panel, fill=(*CARD, 250), outline=(*AMBER, 220), radius=20, width=3)
    draw_shadow_text(canvas, (94, 658), "EXTRACTED PARTS & REFINED SCRAP", load_font(26, "black"), fill=GOLD)

    items = [
        ("assets/ui/icons/meshy/engine.png", "V8 ENGINE", "+$480"),
        ("assets/ui/icons/meshy/wheel.png", "ALLOY WHEEL", "+$140"),
        ("assets/ui/icons/meshy/door.png", "DOOR PANEL", "+$120"),
        ("assets/ui/icons/meshy/battery.png", "BATTERY", "+$190"),
        ("assets/ui/icons/icon_SteelSheet.png", "STEEL SHEET", "x12"),
        ("assets/ui/icons/icon_CopperWire.png", "COPPER WIRE", "x6"),
        ("assets/ui/icons/icon_AluminiumBundle.png", "ALUMINIUM", "x4"),
        ("assets/ui/icons/icon_Bundle.png", "STEEL BUNDLE", "+25%"),
    ]
    tile_w, tile_h = 252, 138
    gx0, gy0 = 94, 712
    f_name = load_font(17, "black")
    f_val = load_font(18, "bold")
    for idx, (ico, name, val) in enumerate(items):
        col = idx % 4
        row = idx // 4
        tx0 = gx0 + col * (tile_w + 16)
        ty0 = gy0 + row * (tile_h + 16)
        tbox = (tx0, ty0, tx0 + tile_w, ty0 + tile_h)
        draw_rounded_box(canvas, tbox, fill=(*ROW, 255), outline=(*ROW_BORDER, 255), radius=14, width=2, shadow=False)
        paste_icon(canvas, ico, (tx0 + 48, ty0 + tile_h // 2), 70)
        draw_shadow_text(canvas, (tx0 + 94, ty0 + 38), name, f_name, fill=TEXT)
        draw_shadow_text(canvas, (tx0 + 94, ty0 + 72), val, f_val, fill=GOLD)

    # Bottom-right: Dismantle Bay combo & payout panel
    right_panel = (1200, 636, W - 64, 1024)
    draw_rounded_box(canvas, right_panel, fill=(*CARD, 250), outline=(*GOLD, 220), radius=20, width=3)
    paste_icon(canvas, "assets/ui/icons/icon_Torch.png", (1260, 682), 54)
    draw_shadow_text(canvas, (1304, 664), "DISMANTLE BAY YIELD", load_font(26, "black"), fill=GOLD)
    paste_icon(canvas, "assets/ui/badges/badge_combo_king.png", (W - 122, 686), 72)

    draw_progress_bar(canvas, (1232, 742, W - 96, 798), "TORCH STRIP SPEED", "2.0x UPGRADED", 0.84, AMBER)
    draw_progress_bar(canvas, (1232, 824, W - 96, 880), "BUNDLE VALUE MULTIPLIER", "+35% PROFIT", 0.90, GREEN)

    sell_box = (1232, 916, W - 96, 994)
    draw_rounded_box(canvas, sell_box, fill=(*GOLD, 255), outline=(*TEXT, 180), radius=16, width=2, shadow=False)
    paste_icon(canvas, "assets/ui/icons/icon_Coins.png", (1288, 955), 52, drop_shadow=False)
    d = ImageDraw.Draw(canvas)
    d.text((1334, 938), "SELL TO SCRAP EXCHANGE", font=load_font(26, "black"), fill=(*INK_DEEP, 255))

    out_path = out_dir / "frame_2_wrecks.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def paste_studio_card(
    canvas: Image.Image,
    rel_path: str,
    box: tuple[int, int, int, int],
    title: str,
    subtitle: str,
    badge_text: str | None = None,
    outline: tuple[int, int, int] = AMBER,
    radius: int = 18,
    border_width: int = 3,
    footer_h: int = 76,
    y_bias: float = 0.50,
) -> None:
    """Render a studio prop preview above a dedicated dark-slate caption bar (zero text overlap)."""
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0, y1 - y0
    draw_rounded_box(canvas, box, fill=(*CARD, 255), outline=(*outline, 255), radius=radius, width=border_width)

    pad = 4
    inner_w = bw - pad * 2
    photo_h = max(40, bh - pad * 2 - footer_h)

    with Image.open(asset(rel_path)) as opened:
        src = opened.convert("RGBA")
    padded = fit_studio_pad(src, inner_w, photo_h, y_bias=y_bias)

    # Round only top corners of the photo area so it meets the footer bar cleanly
    inner_r = max(4, radius - 3)
    mask = aa_rounded_mask((inner_w, photo_h), radius=inner_r, extra_bottom=inner_r)
    canvas.paste(padded, (x0 + pad, y0 + pad), mask)

    # Subtle separator + dedicated caption footer
    footer_y0 = y0 + pad + photo_h
    d = ImageDraw.Draw(canvas)
    d.line([(x0 + pad, footer_y0), (x1 - pad, footer_y0)], fill=(*ROW_BORDER, 255), width=2)

    if badge_text:
        draw_pill(
            canvas,
            (x0 + 18, y0 + 16),
            badge_text,
            fill=INK_DEEP,
            text_col=GOLD,
            outline=outline,
            font_size=15,
            pad_x=13,
            pad_y=6,
        )

    draw_shadow_text(canvas, (x0 + 22, footer_y0 + 11), title, load_font(24, "black"), fill=GOLD)
    draw_shadow_text(canvas, (x0 + 22, footer_y0 + 42), subtitle, load_font(18, "semi"), fill=TEXT)

    # Re-stroke outer border crisp on top
    aa_rounded_rectangle(canvas, box, radius=radius, outline=(*outline, 255), width=border_width)


def build_frame_3_yard(out_dir: Path) -> Path:
    canvas = draw_backdrop(glow_col=GREEN, glow_xy=(0.35, 0.30))
    draw_header(
        canvas,
        "03  •  YARD AUTOMATION",
        "BUILD A SCRAPYARD THAT RUNS ITSELF",
        "assets/ui/badges/badge_open_for_business.png",
        "SEASON 1 PROPS",
    )

    # Top-left yard scene (focus_y=0.78 trims empty top sky while keeping crane, containers, wrecks & fleet visible)
    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/yard_scene.jpg",
        (64, 184, 1216, 714),
        outline=GOLD,
        radius=20,
        focus_x=0.35,
        focus_y=0.78,
        caption="YOUR EXPANDABLE SCRAPYARD",
        caption_sub="CRANES, STORAGE CONTAINERS, WORKBENCHES & FLEET PARKING",
    )

    # Bottom-left Season 1 gallery highlight: Crew Shed & Hydraulic Shear studio cards
    paste_studio_card(
        canvas,
        "assets/previews/Prop_CrewShed.png",
        (64, 738, 626, 1024),
        title="CREW SHED",
        subtitle="YARD CREW QUARTERS & UPGRADE HUB",
        badge_text="SEASON 1",
        outline=AMBER,
    )
    paste_studio_card(
        canvas,
        "assets/previews/Prop_HydraulicShear.png",
        (652, 738, 1216, 1024),
        title="HYDRAULIC SHEAR",
        subtitle="HEAVY CUTTER FOR AUTOMATED SCRAP",
        badge_text="SEASON 1",
        outline=AMBER,
    )

    # Top-right: Forklift & Props spotlight
    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/work_Forklift.png",
        (1248, 184, W - 64, 512),
        outline=AMBER,
        radius=20,
        focus_x=0.5,
        focus_y=0.52,
        caption="YARD FORKLIFT & RIGS",
        caption_sub="LOAD CRATES & EXPAND BAYS",
    )

    # Bottom-right: Machine chain card
    chain_panel = (1248, 538, W - 64, 1024)
    draw_rounded_box(canvas, chain_panel, fill=(*CARD, 250), outline=(*GOLD, 220), radius=20, width=3)
    draw_shadow_text(canvas, (1280, 562), "SIDE-BY-SIDE MACHINE CHAIN", load_font(26, "black"), fill=GOLD)

    steps = [
        ("assets/ui/icons/icon_Torch.png", "1. DISMANTLE BAY", "Breaks wrecks into raw scrap"),
        ("assets/ui/icons/icon_Gear.png", "2. CRUSHER & BALER", "Presses scrap into dense bundles"),
        ("assets/ui/minimap/minimap_dealer.png", "3. SCRAP EXCHANGE", "Sells bundles for bonus coins"),
    ]
    for idx, (ico, title, desc) in enumerate(steps):
        sy0 = 616 + idx * 98
        sbox = (1280, sy0, W - 96, sy0 + 82)
        draw_rounded_box(canvas, sbox, fill=(*ROW, 255), outline=(*ROW_BORDER, 255), radius=14, width=2, shadow=False)
        paste_icon(canvas, ico, (1328, sy0 + 41), 54)
        draw_shadow_text(canvas, (1374, sy0 + 14), title, load_font(22, "black"), fill=TEXT)
        draw_shadow_text(canvas, (1374, sy0 + 44), desc, load_font(18, "semi"), fill=MUTED)

    bonus_box = (1280, 922, W - 96, 994)
    draw_rounded_box(canvas, bonus_box, fill=(*GREEN, 255), outline=(*TEXT, 140), radius=14, width=2, shadow=False)
    paste_icon(canvas, "assets/ui/icons/icon_Cube.png", (1328, 958), 46, drop_shadow=False)
    draw_shadow_text(canvas, (1368, 941), "CHAINED OUTPUT BONUS: +35%", load_font(25, "black"), fill=TEXT)

    out_path = out_dir / "frame_3_yard.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def build_frame_4_upgrades(out_dir: Path) -> Path:
    canvas = draw_backdrop(glow_col=BLUE, glow_xy=(0.75, 0.30))
    draw_header(
        canvas,
        "04  •  GARAGE & FLEET",
        "UPGRADE TRUCKS, PARTS & PAINT SKINS",
        "assets/ui/badges/badge_wheels.png",
        "20+ VEHICLES",
    )

    # Left stacked fleet + skins showcases (studio-padded so zero cars clip at edges)
    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/roster_narrow.jpg",
        (64, 184, 1236, 588),
        outline=GOLD,
        radius=20,
        studio_pad=True,
        y_bias=0.22,
        caption="FULL VEHICLE ROSTER",
        caption_sub="PICKUPS, TOW RIGS, FLATBEDS, 4x4s, MUSCLE & CLASSICS",
    )

    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/skin_preview.jpg",
        (64, 616, 1236, 1024),
        outline=AMBER,
        radius=20,
        studio_pad=True,
        y_bias=0.22,
        caption="PAINT FINISHES & RACING LIVERIES",
        caption_sub="METALLIC GOLD, CHROME, MATTE STEALTH & CUSTOM PLATES",
    )

    # Right Garage Inspect Panel
    gpanel = (1268, 184, W - 64, 1024)
    draw_rounded_box(canvas, gpanel, fill=(*CARD, 250), outline=(*GOLD, 220), radius=20, width=3)
    draw_shadow_text(canvas, (1300, 212), "GARAGE INSPECT", load_font(30, "black"), fill=GOLD)
    paste_icon(canvas, "assets/ui/badges/badge_tuned_in.png", (W - 122, 232), 70)

    draw_progress_bar(canvas, (1300, 280, W - 96, 336), "TORQUE & ACCEL", "92 / 100", 0.92, GOLD)
    draw_progress_bar(canvas, (1300, 358, W - 96, 414), "TOW RATING", "CLASS 4 HEAVY", 0.88, AMBER)
    draw_progress_bar(canvas, (1300, 436, W - 96, 492), "CHASSIS ARMOR", "80 / 100", 0.80, BLUE)

    # Paint cans row
    draw_shadow_text(canvas, (1300, 524), "PAINT SWATCHES", load_font(22, "black"), fill=TEXT)
    paints = [
        "assets/ui/icons/meshy/paint-gold.png",
        "assets/ui/icons/meshy/paint-hazard-orange.png",
        "assets/ui/icons/meshy/paint-ocean-blue.png",
        "assets/ui/icons/meshy/paint-barn-red.png",
    ]
    for idx, p_ico in enumerate(paints):
        px0 = 1300 + idx * 134
        pbox = (px0, 562, px0 + 118, 692)
        draw_rounded_box(canvas, pbox, fill=(*ROW, 255), outline=(*ROW_BORDER, 255), radius=14, width=2, shadow=False)
        paste_icon(canvas, p_ico, (px0 + 59, 627), 96)

    # Skin crates row
    draw_shadow_text(canvas, (1300, 722), "SKIN CRATES & RARITY", load_font(22, "black"), fill=TEXT)
    crates = [
        ("assets/ui/icons/meshy/crate-rare.png", "RARE", BLUE),
        ("assets/ui/icons/meshy/crate-epic.png", "EPIC", PURPLE),
        ("assets/ui/icons/meshy/crate-legendary.png", "LEGEND", GOLD),
    ]
    for idx, (c_ico, cname, ccol) in enumerate(crates):
        cx0 = 1300 + idx * 178
        cbox = (cx0, 760, cx0 + 162, 932)
        draw_rounded_box(canvas, cbox, fill=(*ROW, 255), outline=(*ccol, 230), radius=14, width=2, shadow=False)
        paste_icon(canvas, c_ico, (cx0 + 81, 828), 104)
        draw_shadow_text(canvas, (cx0 + 81, 902), cname, load_font(20, "black"), fill=ccol, anchor="mm")

    draw_shadow_text(canvas, (1300, 962), "UPGRADE ENGINES, WHEELS & PLATES", load_font(21, "bold"), fill=MUTED)

    out_path = out_dir / "frame_4_upgrades.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def build_frame_5_rare_finds(out_dir: Path) -> Path:
    canvas = draw_backdrop(
        top_col=(12, 15, 22),
        bot_col=(22, 26, 36),
        glow_col=CYAN,
        glow_xy=(0.20, 0.28),
    )
    draw_header(
        canvas,
        "05  •  SALVAGE CODEX",
        "HUNT STORM, NIGHT & MYTHIC WRECKS",
        "assets/ui/badges/badge_gold_rush.png",
        "SECRET FINDS",
        accent=CYAN,
    )

    # Top wide mythic & spectral car showcase (edge-to-edge cover_crop matching 3.85:1 aspect, zero stretching)
    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/concepts/skins_mythic.jpg",
        (64, 184, W - 64, 628),
        outline=CYAN,
        radius=20,
        focus_x=0.5,
        focus_y=0.42,
        caption="MYTHIC & SPECTRAL CHASSIS",
        caption_sub="GHOST CAR, GALAXY, MAGMA, NEON VOID & SOLID GOLD REWARDS",
    )

    # Bottom-left: Secret wreck targets
    left_panel = (64, 652, 956, 1024)
    draw_rounded_box(canvas, left_panel, fill=(*CARD, 250), outline=(*CYAN, 200), radius=20, width=3)
    draw_shadow_text(canvas, (94, 670), "SECRET WRECK TARGETS", load_font(26, "black"), fill=CYAN)
    paste_icon(canvas, "assets/ui/minimap/minimap_gold_wreck_dot.png", (854, 686), 44)
    paste_icon(canvas, "assets/ui/minimap/minimap_unknown.png", (908, 686), 44)

    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/real_Cruiser.jpg",
        (94, 722, 506, 998),
        outline=GOLD,
        radius=16,
        studio_pad=True,
        y_bias=0.25,
        caption="TAILFIN CLASSIC",
        caption_sub="BURIED SALVAGE FIND",
    )
    paste_framed_photo(
        canvas,
        "docs/CONTENT/art/real_HotRod_front.jpg",
        (526, 722, 926, 998),
        outline=AMBER,
        radius=16,
        studio_pad=True,
        y_bias=0.25,
        caption="CUSTOM HOT ROD",
        caption_sub="RARE BARN DISCOVERY",
    )

    # Bottom-right: Codex milestones & badges
    right_panel = (988, 652, W - 64, 1024)
    draw_rounded_box(canvas, right_panel, fill=(*CARD, 250), outline=(*GOLD, 220), radius=20, width=3)
    draw_shadow_text(canvas, (1020, 670), "CODEX MILESTONES & REWARDS", load_font(26, "black"), fill=GOLD)
    paste_icon(canvas, "assets/ui/icons/meshy/gold-bolt.png", (W - 170, 688), 50)
    paste_icon(canvas, "assets/ui/icons/meshy/crate-mythic.png", (W - 112, 688), 52)

    milestones = [
        ("assets/ui/badges/badge_barn_finder.png", "HIDDEN BARN", "Find the unmarked barn"),
        ("assets/ui/badges/badge_storm_chaser.png", "STORM WRECK", "Spawns only in heavy rain"),
        ("assets/ui/badges/badge_night_shift.png", "SINISTER SHIFT", "Nighttime rare wreck haul"),
        ("assets/ui/badges/badge_i_believe.png", "GHOST CAR", "Spectral mythic salvage"),
    ]
    cw, ch = 396, 126
    for idx, (b_ico, title, desc) in enumerate(milestones):
        col = idx % 2
        row = idx // 2
        bx0 = 1020 + col * (cw + 20)
        by0 = 724 + row * (ch + 16)
        bbox = (bx0, by0, bx0 + cw, by0 + ch)
        draw_rounded_box(canvas, bbox, fill=(*ROW, 255), outline=(*ROW_BORDER, 255), radius=14, width=2, shadow=False)
        paste_icon(canvas, b_ico, (bx0 + 62, by0 + ch // 2), 88)
        draw_shadow_text(canvas, (bx0 + 118, by0 + 34), title, load_font(22, "black"), fill=TEXT)
        draw_shadow_text(canvas, (bx0 + 118, by0 + 70), desc, load_font(18, "semi"), fill=MUTED)

    out_path = out_dir / "frame_5_rare_finds.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def build_frame_6_recovery_fleet(out_dir: Path) -> Path:
    canvas = draw_backdrop(
        top_col=(16, 20, 28),
        bot_col=(28, 32, 42),
        glow_col=AMBER,
        glow_xy=(0.50, 0.34),
    )
    draw_header(
        canvas,
        "06  •  RECOVERY FLEET",
        "WRECKERS, BUGGIES & HAULERS",
        "assets/ui/badges/badge_rescuer.png",
        "5 NEW RIGS",
        accent=GOLD,
    )

    # Top row: 2 featured wrecker studio renders side-by-side
    top_cards = [
        (
            "assets/previews/HeavyWrecker.png",
            "assets/ui/icons/icon_HeavyWrecker.png",
            (64, 184, 944, 608),
            "HEAVY WRECKER",
            "TIER 3 CRANE BOOM  •  700 LB BED  •  RESCUE & TOW",
        ),
        (
            "assets/previews/RollbackWrecker.png",
            "assets/ui/icons/icon_RollbackWrecker.png",
            (976, 184, W - 64, 608),
            "ROLLBACK WRECKER",
            "TIER 2 TILT DECK  •  FAST LOADING  •  HIGHWAY RECOVERY",
        ),
    ]
    for preview, icon_p, box, title, sub in top_cards:
        paste_framed_photo(
            canvas,
            preview,
            box,
            outline=GOLD,
            radius=20,
            focus_x=0.52,
            focus_y=0.58,
            caption=title,
            caption_sub=sub,
        )
        paste_icon(canvas, icon_p, (box[2] - 62, box[1] + 58), 86)

    # Bottom row: 3 specialist vehicles
    bot_cards = [
        (
            "assets/previews/RecoveryBuggy.png",
            "assets/ui/icons/icon_RecoveryBuggy.png",
            AMBER,
            "RECOVERY BUGGY",
            "70% OFF-ROAD  •  AGILE WINCH",
        ),
        (
            "assets/previews/DumpTruck.png",
            "assets/ui/icons/icon_DumpTruck.png",
            BLUE,
            "QUARRY DUMP TRUCK",
            "12 SLOTS  •  2,600 LB PAYLOAD",
        ),
        (
            "assets/previews/DuneBuggy.png",
            "assets/ui/icons/icon_DuneBuggy.png",
            CYAN,
            "DUNE BUGGY",
            "100% OFF-ROAD  •  55 STUDS/S",
        ),
    ]
    cw = (W - 128 - 48) // 3
    for idx, (preview, icon_p, accent_col, title, sub) in enumerate(bot_cards):
        bx0 = 64 + idx * (cw + 24)
        bbox = (bx0, 636, bx0 + cw, 1024)
        paste_framed_photo(
            canvas,
            preview,
            bbox,
            outline=accent_col,
            radius=18,
            focus_x=0.52,
            focus_y=0.56,
            caption=title,
            caption_sub=sub,
        )
        paste_icon(canvas, icon_p, (bx0 + cw - 54, 690), 74)

    out_path = out_dir / "frame_6_recovery_fleet.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def build_frame_7_season1_dustbowl(out_dir: Path) -> Path:
    canvas = draw_backdrop(
        top_col=(18, 15, 14),
        bot_col=(30, 24, 20),
        glow_col=AMBER,
        glow_xy=(0.24, 0.30),
    )
    draw_header(
        canvas,
        "07  \u2022  SEASON 1",
        "THE DUSTBOWL & LEGEND WRECKS",
        "assets/ui/badges/badge_gold_rush.png",
        "TIER 4+ FRONTIER",
        accent=AMBER,
    )

    paste_studio_card(
        canvas,
        "assets/previews/Wreck_Trail.png",
        (64, 184, 948, 636),
        "DUSTBOWL SALVAGE EXPEDITION",
        "TRAIL WRECKS  \u2022  1.4x REGION PAYOUT & SUN-BAKED BONUS",
        badge_text="DUSTBOWL TIER 4+",
        outline=AMBER,
        footer_h=82,
        y_bias=0.52,
    )
    paste_studio_card(
        canvas,
        "assets/previews/Prop_DustBeacon.png",
        (972, 184, 1404, 636),
        "DUSTBEACON RELAY",
        "STORM-TRIGGERED CLUES",
        badge_text="SEASON 1 PROP",
        outline=GOLD,
        footer_h=82,
        y_bias=0.50,
    )
    paste_studio_card(
        canvas,
        "assets/previews/Prop_CrewTrophy.png",
        (1428, 184, W - 64, 636),
        "LEGEND OF THE YARD",
        "RESCUE 25 VEHICLES TROPHY",
        badge_text="LEGEND REWARD",
        outline=GOLD,
        footer_h=82,
        y_bias=0.50,
    )

    panel = (64, 660, W - 64, 1020)
    draw_rounded_box(canvas, panel, fill=(*CARD, 250), outline=(*AMBER, 215), radius=20, width=3)
    draw_shadow_text(
        canvas,
        (94, 680),
        "SEASON 1 HIGHLIGHTS  \u2022  DUSTBOWL & LEGEND QUESTS",
        load_font(26, "black"),
        fill=GOLD,
    )

    cards = [
        (
            "assets/ui/badges/badge_storm_chaser.png",
            "SUN-BAKED SALVAGE (+30%)",
            "15% heat roll boosts wreck payout; dust storms speed rare finds",
            AMBER,
        ),
        (
            "assets/ui/minimap/minimap_gold_wreck_dot.png",
            "WIDOWMAKER PASS ACCESS",
            "Tier 4+ 4x4 recovery rigs unlock steep Dustbowl canyon hauls",
            CYAN,
        ),
        (
            "assets/ui/badges/badge_crew_boss.png",
            "LEGEND CONTRACT & TROPHY",
            "Complete tiered Legend quests to claim the gilded yard trophy",
            GOLD,
        ),
    ]
    cw = 562
    ch = 248
    gap = 28
    for idx, (ico, title, desc, accent) in enumerate(cards):
        bx0 = 94 + idx * (cw + gap)
        by0 = 736
        bbox = (bx0, by0, bx0 + cw, by0 + ch)
        draw_rounded_box(
            canvas,
            bbox,
            fill=(*ROW, 255),
            outline=(*accent, 210),
            radius=16,
            width=2,
            shadow=False,
        )
        paste_icon(canvas, ico, (bx0 + 64, by0 + 68), 86)
        draw_shadow_text(canvas, (bx0 + 124, by0 + 52), title, load_font(23, "black"), fill=accent)
        words = desc.split(" ")
        mid = len(words) // 2 + 1
        line1 = " ".join(words[:mid])
        line2 = " ".join(words[mid:])
        draw_shadow_text(canvas, (bx0 + 28, by0 + 138), line1, load_font(20, "semi"), fill=TEXT)
        draw_shadow_text(canvas, (bx0 + 28, by0 + 174), line2, load_font(20, "semi"), fill=MUTED)

    out_path = out_dir / "frame_7_season1_dustbowl.png"
    canvas.convert("RGB").save(out_path, format="PNG")
    return out_path


def generate_all(out_dir: Path = DEFAULT_OUT) -> list[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    builders = (
        build_icon_512,
        build_banner_1920,
        build_frame_1_haul,
        build_frame_2_wrecks,
        build_frame_3_yard,
        build_frame_4_upgrades,
        build_frame_5_rare_finds,
        build_frame_6_recovery_fleet,
        build_frame_7_season1_dustbowl,
    )
    generated: list[Path] = []
    for builder in builders:
        path = builder(out_dir)
        expected_size = (512, 512) if path.name == "icon_512.png" else (W, H)
        with Image.open(path) as im:
            if im.mode != "RGB" or im.size != expected_size:
                raise RuntimeError(f"Store asset {path.name} unexpected mode/size {im.mode} {im.size}")
            pixels = im.get_flattened_data()
            if len(pixels) != expected_size[0] * expected_size[1]:
                raise RuntimeError(f"Store asset {path.name} pixel count mismatch: {len(pixels)}")
            try:
                display_path = path.relative_to(ROOT)
            except ValueError:
                display_path = path
            print(f"Generated {display_path} ({im.size[0]}x{im.size[1]})")
        generated.append(path)
    print(f"Audit OK: {len(generated)} store pack PNGs verified via get_flattened_data().")
    return generated


def main(argv: Iterable[str] | None = None) -> int:
    args = list(sys.argv[1:] if argv is None else argv)
    out_dir = Path(args[0]).resolve() if args else DEFAULT_OUT
    generate_all(out_dir)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
