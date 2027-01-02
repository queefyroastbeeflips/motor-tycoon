# G193 Result — `make_promo.py`, `make_roster.py` & `make_illustration.py` Art & Argv Fixes

- Status: DONE
- Files changed:
  - `tools/art/make_promo.py`
  - `tools/art/make_roster.py`
  - `tools/art/make_illustration.py`
- Summary:
  - Fixed `fonts()` in `tools/art/make_illustration.py` and `tools/art/make_promo.py` to check Windows system fonts (`impact.ttf`, `arialbd.ttf`, `segoeuib.ttf`, `verdanab.ttf`) ahead of Linux `/usr/share/fonts` globs and fall back cleanly to `ImageFont.load_default(size=size)`, fixing tiny bitmap fallback title rendering on Windows.
  - Replaced unseeded `(0, 0, 0, 0)` title/shadow/glow RGBA compositing buffers with matching seeded transparent RGB `(*rgb, 0)` layers and context-managed `Image.open`.
  - Fixed Blender `--` CLI argument parsing in `tools/art/make_promo.py` and `tools/art/make_roster.py`, and added automatic `--composite` subprocess Pillow compositing fallback when Blender's embedded Python lacks `PIL`.
- Verification:
  - `python -m py_compile tools/art/make_promo.py tools/art/make_roster.py tools/art/make_illustration.py`: exit 0.
  - `python -W default tools/art/make_illustration.py ...\g193_ill_v2.png` and `DRAFT=1 blender --background --python tools/art/make_promo.py -- ...\g193_promo main`: exit 0 with zero warnings; visually inspected `g193_ill_v2.png` and `thumb_main.png`.
