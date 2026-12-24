-- Offline WCAG 2.1 AA contrast & colorblind-safe palette audit across UiKit tokens (G30).
local load = newServer({}, nil)
local UiKit = load("UiKit")

local BACKGROUNDS = { "INK", "CARD", "ROW", "ROW_ALT", "ROW_ACTIVE", "TRACK" }
local FOREGROUNDS = { "TEXT", "MUTED", "GOLD", "ERROR", "SUCCESS_TEXT", "INFO_TEXT", "WARN_TEXT" }
local BUTTONS = { "GREEN", "BLUE", "AMBER", "RED", "DISABLED" }

local function assertPaletteContrast(label: string, rgbMap: { [string]: { number } })
	for _, bg in BACKGROUNDS do
		local bgRgb = rgbMap[bg]
		check(bgRgb ~= nil, label .. " missing surface " .. bg)
		for _, fg in FOREGROUNDS do
			local fgRgb = rgbMap[fg]
			check(fgRgb ~= nil, label .. " missing foreground " .. fg)
			local ratio = UiKit.contrastRatioRgb(fgRgb, bgRgb)
			check(
				ratio >= 4.5,
				string.format("%s: %s on %s ratio %.2f < 4.50 AA", label, fg, bg, ratio)
			)
		end
	end
	for _, btn in BUTTONS do
		local btnRgb = rgbMap[btn]
		check(btnRgb ~= nil, label .. " missing button " .. btn)
		local ratio = UiKit.contrastRatioRgb(rgbMap.TEXT, btnRgb)
		check(
			ratio >= 4.5,
			string.format("%s: TEXT on %s button ratio %.2f < 4.50 AA", label, btn, ratio)
		)
	end
	local onGold = UiKit.contrastRatioRgb(rgbMap.ON_GOLD, rgbMap.GOLD)
	check(onGold >= 4.5, string.format("%s: ON_GOLD on GOLD ratio %.2f < 4.50 AA", label, onGold))
end

assertPaletteContrast("STANDARD", UiKit.PALETTE_RGB)
assertPaletteContrast("COLORBLIND_SAFE", UiKit.COLORBLIND_RGB)

-- Verify semantic separation between colorblind GREEN (teal-cyan) and RED (vermilion)
local cbGreen = UiKit.COLORBLIND_RGB.GREEN
local cbRed = UiKit.COLORBLIND_RGB.RED
check(cbGreen[3] > cbGreen[1] + 50, "colorblind GREEN uses high-blue teal channel")
check(cbRed[1] > cbRed[3] + 100, "colorblind RED uses warm red channel distinct from teal")

-- Toggle API switches UiKit.PALETTE safely without losing any key
UiKit.setColorblindSafe(true)
check(UiKit.isColorblindSafe() == true, "setColorblindSafe(true) enables colorblind mode")
check(
	UiKit.activePalette(true) == UiKit.COLORBLIND_PALETTE,
	"activePalette(true) returns COLORBLIND_PALETTE"
)
UiKit.setColorblindSafe(false)
check(UiKit.isColorblindSafe() == false, "setColorblindSafe(false) restores standard palette")
check(
	UiKit.activePalette(false) == UiKit.STANDARD_PALETTE,
	"activePalette(false) returns STANDARD_PALETTE"
)

-- Verify HUD contrast & localization compliance in CLIENT_UI_SOURCES (G73)
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
check(typeof(CLIENT_SOURCES) == "table", "CLIENT_UI_SOURCES injected by run_tests")

local cosmeticNextSrc = CLIENT_SOURCES["CosmeticNext.client.luau"]
check(typeof(cosmeticNextSrc) == "string", "CosmeticNext.client.luau present in CLIENT_UI_SOURCES")
check(
	string.find(cosmeticNextSrc, "P.INFO_TEXT", 1, true) ~= nil,
	"CosmeticNext uses P.INFO_TEXT for WCAG AA contrast"
)
check(
	string.find(cosmeticNextSrc, "TextColor3 = P.BLUE", 1, true) == nil,
	"CosmeticNext does not assign low-contrast TextColor3 = P.BLUE"
)

local exploreHudSrc = CLIENT_SOURCES["ExploreHud.client.luau"]
check(typeof(exploreHudSrc) == "string", "ExploreHud.client.luau present in CLIENT_UI_SOURCES")
check(string.find(exploreHudSrc, "UiKit.PALETTE", 1, true) ~= nil, "ExploreHud uses UiKit.PALETTE")
check(string.find(exploreHudSrc, "Strings", 1, true) ~= nil, "ExploreHud uses Strings")
