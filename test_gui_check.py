import re

with open('tests/test_ui_contracts.luau', 'r') as f:
    content = f.read()

# MODAL_PANELS entries (lines 30-50)
modal_entries = [
    'AuctionUi.client.luau',
    'ComebackPopup.client.luau', 
    'ReportMenu.client.luau',
    'ConvoyUi.client.luau',
    'CrewUi.client.luau',
    'PassUi.client.luau',
    'DecorUi.client.luau',
    'init.client.luau',
    'JobsUi.client.luau',
    'MapScreen.client.luau',
    'PartsUi.client.luau',
    'PlotAccessUi.client.luau',
    'RollUi.client.luau',
    'RouteUi.client.luau',
    'SettingsUi.client.luau',
    'SkillsUi.client.luau',
    'Starter.client.luau',
    'StatsUi.client.luau',
    'TradeUi.client.luau',
]

print(f'MODAL_PANELS has {len(modal_entries)} entries')

# HUD_WIDGETS entries (lines 53-75)
hud_entries = [
    'AudioFx.client.luau',
    'BuildUi.client.luau', 
    'Celebrate.client.luau',
    'Combo.client.luau',
    'DailyChip.client.luau',
    'DriveHud.client.luau',
    'ExploreHud.client.luau',
    'Fx.client.luau',
    'Guide.client.luau',
    'Headlights.client.luau',
    'HudDock.client.luau',
    'LapTimer.client.luau',
    'Loading.client.luau',
    'MenuToggle.client.luau',
    'Minimap.client.luau',
    'Sprint.client.luau',
    'TruckHelp.client.luau',
    'UiAudit.client.luau',
    'UiSkin.client.luau',
    'Visuals.client.luau',
    'WinchUi.client.luau',
]

print(f'HUD_WIDGETS has {len(hud_entries)} entries')

# Check if all ScreenGui files are in either MODAL_PANELS or HUD_WIDGETS
with open('src/client/init.client.luau', 'r') as f:
    init_content = f.read()

gui_lines = [i for i, line in enumerate(init_content.split('\n')) if 'Instance.new("ScreenGui")' in line]
print(f'\nFiles with ScreenGui: {len(gui_lines)}')
for ln in gui_lines[:30]:
    print(ln)
