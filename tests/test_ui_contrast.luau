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

-- Verify UiSkin live colorblind retint coverage & closest-match distinguishability (G75)
local uiSkinSrc = CLIENT_SOURCES["UiSkin.client.luau"]
check(typeof(uiSkinSrc) == "string", "UiSkin.client.luau present in CLIENT_UI_SOURCES")
check(
	string.find(uiSkinSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
	"UiSkin hooks UiKit.onPaletteChanged for programmatic live restyle"
)
for _, token in { "TEXT", "MUTED", "ERROR", "GOLD", "SUCCESS_TEXT", "INFO_TEXT", "WARN_TEXT" } do
	check(
		string.find(uiSkinSrc, '"' .. token .. '"', 1, true) ~= nil,
		"UiSkin retints foreground/semantic token " .. token
	)
end
for _, strokeToken in
	{
		"GOLD",
		"GREEN",
		"RED",
		"BLUE",
		"AMBER",
		"SUCCESS_TEXT",
		"INFO_TEXT",
		"WARN_TEXT",
		"ROW",
		"ROW_ACTIVE",
	}
do
	check(
		string.find(uiSkinSrc, '"' .. strokeToken .. '"', 1, true) ~= nil,
		"UiSkin includes UIStroke semantic token " .. strokeToken
	)
end
check(
	string.find(uiSkinSrc, "STROKE_KEYS", 1, true) ~= nil
		and string.find(uiSkinSrc, 'obj:IsA("UIStroke")', 1, true) ~= nil,
	"UiSkin retints UIStroke instances via STROKE_KEYS"
)
check(
	string.find(uiSkinSrc, "< 0.05", 1, true) == nil,
	"UiSkin does not use loose < 0.05 color match threshold"
)

local function rgbManhattanDist(a: { number }, b: { number }): number
	return (math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) + math.abs(a[3] - b[3])) / 255
end

local function assertNonOverlappingGroup(
	label: string,
	rgbMap: { [string]: { number } },
	keys: { string }
)
	for i = 1, #keys do
		for j = i + 1, #keys do
			local k1, k2 = keys[i], keys[j]
			local dist = rgbManhattanDist(rgbMap[k1], rgbMap[k2])
			check(dist > 0, string.format("%s: %s and %s must not overlap (dist=0)", label, k1, k2))
		end
	end
end

local ROW_DIST_STD = rgbManhattanDist(UiKit.PALETTE_RGB.ROW, UiKit.PALETTE_RGB.ROW_ALT)
local ROW_DIST_CB = rgbManhattanDist(UiKit.COLORBLIND_RGB.ROW, UiKit.COLORBLIND_RGB.ROW_ALT)
check(
	ROW_DIST_STD > 0 and ROW_DIST_STD < 0.03,
	"STANDARD ROW vs ROW_ALT distinct but closer than 0.03"
)
check(
	ROW_DIST_CB > 0 and ROW_DIST_CB < 0.03,
	"COLORBLIND ROW vs ROW_ALT distinct but closer than 0.03"
)

local SKIN_BG_KEYS = {
	"INK",
	"CARD",
	"ROW",
	"ROW_ALT",
	"ROW_ACTIVE",
	"TRACK",
	"GOLD",
	"GREEN",
	"BLUE",
	"AMBER",
	"RED",
}
local SKIN_STROKE_KEYS = {
	"GOLD",
	"GREEN",
	"RED",
	"BLUE",
	"AMBER",
	"SUCCESS_TEXT",
	"INFO_TEXT",
	"WARN_TEXT",
	"ROW",
	"ROW_ACTIVE",
}
assertNonOverlappingGroup("STANDARD_BG", UiKit.PALETTE_RGB, SKIN_BG_KEYS)
assertNonOverlappingGroup("COLORBLIND_BG", UiKit.COLORBLIND_RGB, SKIN_BG_KEYS)
assertNonOverlappingGroup("STANDARD_FG", UiKit.PALETTE_RGB, FOREGROUNDS)
assertNonOverlappingGroup("COLORBLIND_FG", UiKit.COLORBLIND_RGB, FOREGROUNDS)
assertNonOverlappingGroup("STANDARD_STROKE", UiKit.PALETTE_RGB, SKIN_STROKE_KEYS)
assertNonOverlappingGroup("COLORBLIND_STROKE", UiKit.COLORBLIND_RGB, SKIN_STROKE_KEYS)
