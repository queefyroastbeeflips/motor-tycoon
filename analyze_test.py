import re
from pathlib import Path
import os

ROOT_DIR = 'C:/Users/Parker/Documents/MotorTycoon'

# Get all .client.luau files
client_files = sorted(list(Path(ROOT_DIR).rglob('*.client.luau')))

print(f'Total *.client.luau: {len(client_files)}')

# Files with ScreenGui
gui_files = [f.name for f in client_files if 'ScreenGui' in (f.read_text(encoding='utf-8', errors='ignore'))]
print(f'Files with ScreenGui: {len(gui_files)}')

# MODAL_PANELS entries from test_ui_contracts.luau
with open(Path(ROOT_DIR) / 'tests/test_ui_contracts.luau') as f:
    content = f.read()
    
modal_pattern = re.compile(r'\[\s*\["([^"]+)"\]\s*=\s*true,', re.MULTILINE)
modal_entries = modal_pattern.findall(content)

# HUD_WIDGETS entries
hud_pattern = re.compile(r'\[\s*\["([^"]+)"\]\s*=\s*true;', re.MULTILINE)
hud_entries = hud_pattern.findall(content)

print(f'\nMODAL_PANELS ({len(modal_entries)}): {modal_entries}')
print(f'HUD_WIDGETS ({len(hud_entries)}): {hud_entries}')

# What creates ScreenGui but is NOT in MODAL_PANELS or HUD_WIDGETS?
covered = [f for f in gui_files if any(f == e or f.endswith(e) for e in modal_entries)]
not_covered = [f for f in gui_files if not covered]
print(f'\nScreenGui files NOT covered by either: {not_covered}')
