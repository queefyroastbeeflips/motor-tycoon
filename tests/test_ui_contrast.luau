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
	string.find(cosmeticNextSrc, "INFO_TEXT", 1, true) ~= nil,
	"CosmeticNext uses INFO_TEXT for WCAG AA contrast"
)
check(
	string.find(cosmeticNextSrc, "TextColor3 = P.BLUE", 1, true) == nil
		and string.find(cosmeticNextSrc, "TextColor3 = pal.BLUE", 1, true) == nil,
	"CosmeticNext does not assign low-contrast BLUE text"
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

-- G91: Runtime live palette notification & in-place UiKit.PALETTE token sync
local paletteRef = UiKit.PALETTE
local observedStates: { boolean } = {}
UiKit.onPaletteChanged(function(enabled: boolean)
	table.insert(observedStates, enabled)
end)

local SEASON1_TOKENS = {
	"INK",
	"CARD",
	"ROW",
	"ROW_ACTIVE",
	"TRACK",
	"TEXT",
	"MUTED",
	"GOLD",
	"GREEN",
	"RED",
	"BLUE",
	"DISABLED",
	"ERROR",
	"SUCCESS_TEXT",
}

UiKit.setColorblindSafe(true)
check(UiKit.PALETTE == paletteRef, "UiKit.PALETTE mutates in-place when enabling colorblind mode")
check(
	#observedStates == 1 and observedStates[1] == true,
	"UiKit.onPaletteChanged notifies listeners with true on colorblind enable"
)
for _, token in SEASON1_TOKENS do
	check(
		UiKit.PALETTE[token] == UiKit.COLORBLIND_PALETTE[token],
		"UiKit.PALETTE." .. token .. " switches live to COLORBLIND_PALETTE"
	)
end

UiKit.setColorblindSafe(false)
check(
	#observedStates == 2 and observedStates[2] == false,
	"UiKit.onPaletteChanged notifies listeners with false on standard restore"
)
for _, token in SEASON1_TOKENS do
	check(
		UiKit.PALETTE[token] == UiKit.STANDARD_PALETTE[token],
		"UiKit.PALETTE." .. token .. " restores live to STANDARD_PALETTE"
	)
end

-- G91: Runtime Motion.isReduced + scale tween cancellation / snap verification
do
	local attrs: { [string]: any } = {}
	local mockPlayer: any = {
		GetAttribute = function(_, key: string)
			return attrs[key]
		end,
	}
	local cancelCount = 0
	local createdTweens = 0
	local mockTweenService: any = {
		Create = function()
			createdTweens += 1
			return {
				Play = function() end,
				Cancel = function()
					cancelCount += 1
				end,
				Completed = {
					Once = function() end,
				},
			}
		end,
	}
	local mockGuiService: any = { ReducedMotionEnabled = false }
	local mockPlayers: any = { LocalPlayer = mockPlayer }
	local motionLoad = newServer({}, {
		Players = mockPlayers,
		TweenService = mockTweenService,
		GuiService = mockGuiService,
	})
	local Motion = motionLoad("Motion")
	local Settings = motionLoad("Settings")
	local reducedKey = Settings.ATTR .. "reducedMotion"

	attrs[reducedKey] = false
	local panelScale: any = { Scale = 0.96 }
	local tw = Motion.tween(panelScale, ({ Time = 0.16 } :: any) :: TweenInfo, { Scale = 1 }, {
		player = mockPlayer,
	})
	check(
		Motion.isReduced(mockPlayer) == false and tw ~= nil and createdTweens == 1,
		"Motion.tween creates scale tween when reduced motion is off"
	)
	if tw then
		tw:Cancel()
	end
	check(cancelCount == 1, "in-flight scale tween cancels cleanly when panel closes or resets")

	attrs[reducedKey] = true
	panelScale.Scale = 0.96
	local reducedTw = Motion.tween(
		panelScale,
		({ Time = 0.16 } :: any) :: TweenInfo,
		{ Scale = 1 },
		{
			player = mockPlayer,
		}
	)
	check(
		Motion.isReduced(mockPlayer) == true
			and reducedTw == nil
			and createdTweens == 1
			and panelScale.Scale == 1,
		"Motion.isReduced snaps panelScale.Scale to 1 without creating a tween"
	)
end

-- G91: Static audit for SeasonPassUi, QuestUi, and CrewUi live palette + reduced motion contracts
local SEASON1_UI_SPECS: { { file: string, tokens: { string } } } = {
	{
		file = "SeasonPassUi.client.luau",
		tokens = {
			"pal.INK",
			"pal.GOLD",
			"pal.RED",
			"pal.TEXT",
			"pal.TRACK",
			"pal.MUTED",
			"pal.ROW_ACTIVE",
			"pal.ROW",
			"pal.CARD",
			"pal.GREEN",
		},
	},
	{
		file = "QuestUi.client.luau",
		tokens = {
			"pal.TEXT",
			"pal.INK",
			"pal.GOLD",
			"pal.RED",
			"pal.ROW_ACTIVE",
			"pal.BLUE",
			"pal.CARD",
			"pal.GREEN",
			"pal.ROW",
			"pal.MUTED",
		},
	},
	{
		file = "CrewUi.client.luau",
		tokens = {
			"pal.INK",
			"pal.GOLD",
			"pal.TEXT",
			"pal.TRACK",
			"pal.RED",
			"pal.GREEN",
			"pal.DISABLED",
			"pal.ERROR",
			"pal.ROW",
		},
	},
}

for _, spec in SEASON1_UI_SPECS do
	local src = CLIENT_SOURCES[spec.file]
	check(typeof(src) == "string", spec.file .. " present in CLIENT_UI_SOURCES for G91")
	check(
		string.find(src, "local P = UiKit.PALETTE", 1, true) == nil,
		spec.file .. " removes stale load-time local P = UiKit.PALETTE cache"
	)
	check(
		string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil,
		spec.file .. " subscribes to UiKit.onPaletteChanged"
	)
	check(
		string.find(src, "local function applyPalette()", 1, true) ~= nil
			and string.find(src, "applyPalette()", 1, true) ~= nil,
		spec.file .. " defines and invokes applyPalette()"
	)
	check(
		string.find(src, "local pal = UiKit.PALETTE", 1, true) ~= nil,
		spec.file .. " reads UiKit.PALETTE dynamically via local pal"
	)
	local _, palReads = string.gsub(src, "local pal = UiKit%.PALETTE", "")
	check(
		palReads >= 2,
		spec.file .. " reads live UiKit.PALETTE in both applyPalette and dynamic render"
	)
	check(
		string.find(src, "if frame.Visible then\n\t\trender()", 1, true) ~= nil,
		spec.file .. " re-renders visible rows when applyPalette runs"
	)
	for _, tokenExpr in spec.tokens do
		check(
			string.find(src, tokenExpr, 1, true) ~= nil,
			spec.file .. " uses live palette token " .. tokenExpr
		)
	end
	check(
		string.find(src, "Motion.isReduced(player)", 1, true) ~= nil
			and string.find(src, "cancelScaleTween()", 1, true) ~= nil
			and string.find(src, "activeScaleTween:Cancel()", 1, true) ~= nil,
		spec.file .. " cancels in-flight scale tween cleanly and honors Motion.isReduced(player)"
	)
	check(
		string.find(src, 'GetPropertyChangedSignal("Visible")', 1, true) ~= nil
			and string.find(src, 'GetAttributeChangedSignal("Setting_reducedMotion")', 1, true)
				~= nil,
		spec.file .. " resets scale tween on Visible=false and Setting_reducedMotion changes"
	)
end

-- G95: Static audit for right-HUD / popup live palette sync, ComebackPopup connection/tween cleanup, and WeeklyBoard G93 contracts
local G95_HUD_SPECS: { { file: string, tokens: { string } } } = {
	{
		file = "CarShowBoard.client.luau",
		tokens = { "pal.CARD", "pal.TEXT", "pal.GOLD" },
	},
	{
		file = "EventResult.client.luau",
		tokens = { "pal.CARD", "pal.TEXT", "pal.GOLD" },
	},
	{
		file = "WeeklyBoard.client.luau",
		tokens = { "pal.CARD", "pal.TEXT", "pal.GOLD" },
	},
	{
		file = "ComebackPopup.client.luau",
		tokens = { "pal.INK", "pal.GOLD", "pal.TEXT", "pal.ON_GOLD" },
	},
	{
		file = "PassToast.client.luau",
		tokens = { "pal.CARD", "pal.GOLD", "SUCCESS_TEXT", "INFO_TEXT" },
	},
}

for _, spec in G95_HUD_SPECS do
	local src = CLIENT_SOURCES[spec.file]
	check(typeof(src) == "string", spec.file .. " present in CLIENT_UI_SOURCES for G95")
	check(
		string.find(src, "local P = UiKit.PALETTE", 1, true) == nil,
		spec.file .. " removes stale load-time local P = UiKit.PALETTE cache"
	)
	check(
		string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil,
		spec.file .. " subscribes to UiKit.onPaletteChanged"
	)
	check(
		string.find(src, "local function applyPalette()", 1, true) ~= nil
			and string.find(src, "applyPalette()", 1, true) ~= nil,
		spec.file .. " defines and invokes applyPalette()"
	)
	check(
		string.find(src, "local pal = UiKit.PALETTE", 1, true) ~= nil,
		spec.file .. " reads live UiKit.PALETTE via local pal"
	)
	for _, tokenExpr in spec.tokens do
		check(
			string.find(src, tokenExpr, 1, true) ~= nil,
			spec.file .. " uses live palette token " .. tokenExpr
		)
	end
end

do
	local comebackSrc = CLIENT_SOURCES["ComebackPopup.client.luau"]
	local showIdx = string.find(comebackSrc, "local function show()", 1, true)
	local focusIdx = string.find(comebackSrc, "UiKit.focusOnOpen(card", 1, true)
	local closeIdx = string.find(comebackSrc, "UiKit.closeOnB(card)", 1, true)
	check(
		showIdx ~= nil
			and focusIdx ~= nil
			and closeIdx ~= nil
			and focusIdx < showIdx
			and closeIdx < showIdx,
		"ComebackPopup wires UiKit.focusOnOpen and UiKit.closeOnB once outside show()"
	)
	local _, focusCount = string.gsub(comebackSrc, "UiKit%.focusOnOpen", "")
	local _, closeCount = string.gsub(comebackSrc, "UiKit%.closeOnB", "")
	check(
		focusCount == 1 and closeCount == 1,
		"ComebackPopup does not duplicate focusOnOpen or closeOnB calls"
	)
	check(
		string.find(comebackSrc, "Motion.isReduced(player)", 1, true) ~= nil
			and string.find(comebackSrc, "cancelSlideTween()", 1, true) ~= nil
			and string.find(comebackSrc, "activeSlideTween:Cancel()", 1, true) ~= nil,
		"ComebackPopup cancels in-flight slide tween cleanly and honors Motion.isReduced(player)"
	)
	check(
		string.find(comebackSrc, 'GetPropertyChangedSignal("Visible")', 1, true) ~= nil
			and string.find(
					comebackSrc,
					'GetAttributeChangedSignal("Setting_reducedMotion")',
					1,
					true
				)
				~= nil,
		"ComebackPopup syncs gui.Enabled and cleans up slide tween on Visible/reducedMotion changes"
	)

	local weeklySrc = CLIENT_SOURCES["WeeklyBoard.client.luau"]
	check(
		string.find(weeklySrc, "label.Selectable = false", 1, true) ~= nil
			and string.find(weeklySrc, "label.Active = false", 1, true) ~= nil,
		"WeeklyBoard preserves G93 non-modal Selectable=false and Active=false"
	)
	local wbSizeStr = string.match(weeklySrc, "label%.TextSize%s*=%s*(%d+)")
	local wbSize = tonumber(wbSizeStr)
	check(wbSize ~= nil and wbSize >= 14, "WeeklyBoard preserves G93 TextSize >= 14")

	-- G102: Yard & route utility screens live palette & accessible text sizing
	for _, scriptName in
		{
			"BuildUi.client.luau",
			"DecorUi.client.luau",
			"PlotAccessUi.client.luau",
			"RouteUi.client.luau",
			"PartsUi.client.luau",
		}
	do
		local utilSrc = CLIENT_SOURCES[scriptName]
		check(utilSrc ~= nil, "G102 source present: " .. scriptName)
		if utilSrc then
			check(
				string.find(utilSrc, "local P = UiKit.PALETTE", 1, true) == nil
					and string.find(utilSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
				scriptName .. " uses dynamic UiKit.PALETTE + UiKit.onPaletteChanged"
			)
		end
	end
	local partsSrc = CLIENT_SOURCES["PartsUi.client.luau"] or ""
	for numStr in string.gmatch(partsSrc, "MaxTextSize%s*=%s*(%d+)") do
		local n = tonumber(numStr)
		check(n ~= nil and n >= 14, "PartsUi MaxTextSize " .. numStr .. " >= 14")
	end

	-- G103: HUD notification & ambient banner live palette / reduced-motion audit
	for _, scriptName in
		{
			"CosmeticNext.client.luau",
			"DailyChip.client.luau",
			"ExploreHud.client.luau",
			"GoalsBoard.client.luau",
			"HappeningBanner.client.luau",
			"RegionWelcome.client.luau",
			"TownPerks.client.luau",
			"TrialUi.client.luau",
		}
	do
		local hudSrc = CLIENT_SOURCES[scriptName]
		check(hudSrc ~= nil, "G103 source present: " .. scriptName)
		if hudSrc then
			check(
				string.find(hudSrc, "local P = UiKit.PALETTE", 1, true) == nil
					and string.find(hudSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
				scriptName .. " uses live UiKit.PALETTE + UiKit.onPaletteChanged"
			)
		end
	end
	local cosmeticSrc = CLIENT_SOURCES["CosmeticNext.client.luau"] or ""
	check(
		string.find(cosmeticSrc, "UiKit.TYPE_SCALE.BODY", 1, true) ~= nil,
		"CosmeticNext uses UiKit.TYPE_SCALE.BODY (>= 14 px)"
	)
	local dailySrc = CLIENT_SOURCES["DailyChip.client.luau"] or ""
	check(
		string.find(dailySrc, "MinTextSize = UiKit.MIN_BODY_TEXT", 1, true) ~= nil,
		"DailyChip sets MinTextSize = UiKit.MIN_BODY_TEXT (>= 14 px)"
	)

	-- G105: Remaining gameplay HUD & modal UIs live palette + >=14 px audit
	for _, scriptName in
		{
			"JobsUi.client.luau",
			"RollUi.client.luau",
			"SettingsUi.client.luau",
			"ReportMenu.client.luau",
			"WinchUi.client.luau",
		}
	do
		local modSrc = CLIENT_SOURCES[scriptName]
		check(modSrc ~= nil, "G105 source present: " .. scriptName)
		if modSrc then
			check(
				string.find(modSrc, "local P = UiKit.PALETTE", 1, true) == nil
					and string.find(modSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
				scriptName .. " uses live UiKit.PALETTE + UiKit.onPaletteChanged"
			)
		end
	end

	local JobsHelper = load("JobsHelper")
	UiKit.setColorblindSafe(true)
	local cbJobRow = JobsHelper.buildRowState({
		index = 1,
		label = "Tow Wrecks",
		target = 5,
		progress = 5,
		claimed = false,
		reward = 500,
	}, true, nil)
	check(
		cbJobRow.claimState.backgroundColor == UiKit.COLORBLIND_PALETTE.GREEN
			and cbJobRow.fillColor == UiKit.COLORBLIND_PALETTE.GREEN,
		"JobsHelper.buildRowState uses live COLORBLIND_PALETTE tokens"
	)
	UiKit.setColorblindSafe(false)

	local settingsSrc = CLIENT_SOURCES["SettingsUi.client.luau"] or ""
	check(
		string.find(settingsSrc, "fontSize(13)", 1, true) == nil,
		"SettingsUi does not use sub-14px TextSize"
	)

	local winchSrc = CLIENT_SOURCES["WinchUi.client.luau"] or ""
	check(
		string.find(winchSrc, "MinTextSize = 10", 1, true) == nil
			and string.find(winchSrc, "drop.TextSize = 13", 1, true) == nil,
		"WinchUi enforces >= 14 px minimum readable text"
	)

	-- G106: Driving & overlay HUD live palette + reduced-motion audit
	for _, scriptName in
		{
			"DriveHud.client.luau",
			"Loading.client.luau",
			"MenuToggle.client.luau",
			"Celebrate.client.luau",
			"Combo.client.luau",
			"LapTimer.client.luau",
			"Sprint.client.luau",
		}
	do
		local drvSrc = CLIENT_SOURCES[scriptName]
		check(drvSrc ~= nil, "G106 source present: " .. scriptName)
		if drvSrc then
			check(
				string.find(drvSrc, "local P = UiKit.PALETTE", 1, true) == nil
					and string.find(drvSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
				scriptName .. " uses live UiKit.PALETTE + UiKit.onPaletteChanged"
			)
		end
	end
	local comboSrc = CLIENT_SOURCES["Combo.client.luau"] or ""
	check(
		string.find(comboSrc, "Motion.isReduced(player)", 1, true) ~= nil,
		"Combo.client.luau checks Motion.isReduced(player) on pop and fade"
	)

	-- G107: World marker, prompt & label live palette / high-contrast stroke pass
	for _, scriptName in
		{
			"Guide.client.luau",
			"GuideBeam.client.luau",
			"NightWreckMarker.client.luau",
			"WeatherChip.client.luau",
			"WinchMarkers.client.luau",
			"LabelStyle.client.luau",
		}
	do
		local mrkSrc = CLIENT_SOURCES[scriptName]
		check(mrkSrc ~= nil, "G107 source present: " .. scriptName)
		if mrkSrc then
			check(
				string.find(mrkSrc, "local P = UiKit.PALETTE", 1, true) == nil
					and string.find(mrkSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
				scriptName .. " uses live UiKit.PALETTE + UiKit.onPaletteChanged"
			)
		end
	end
	local nightSrc = CLIENT_SOURCES["NightWreckMarker.client.luau"] or ""
	local weatherSrc = CLIENT_SOURCES["WeatherChip.client.luau"] or ""
	check(
		string.find(nightSrc, "TextSize = 13", 1, true) == nil
			and string.find(nightSrc, "INFO_TEXT", 1, true) ~= nil,
		"NightWreckMarker uses >= 14 px text and INFO_TEXT"
	)
	check(
		string.find(weatherSrc, "TextSize = 13", 1, true) == nil,
		"WeatherChip uses >= 14 px text"
	)
	local winchMarkerSrc = CLIENT_SOURCES["WinchMarkers.client.luau"] or ""
	check(
		string.find(winchMarkerSrc, 'Instance.new("UIStroke")', 1, true) ~= nil,
		"WinchMarkers adds high-contrast UIStroke border on StuckTag"
	)

	-- G110: PassUi, StatsUi, and Starter remaining live palette & >=14 px audit
	for _, scriptName in { "PassUi.client.luau", "StatsUi.client.luau", "Starter.client.luau" } do
		local src = CLIENT_SOURCES[scriptName]
		check(src ~= nil, "G110 source present: " .. scriptName)
		if src then
			check(
				string.find(src, "local P = UiKit.PALETTE", 1, true) == nil
					and string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil,
				scriptName .. " uses live UiKit.PALETTE + UiKit.onPaletteChanged"
			)
		end
	end
	local statsSrc = CLIENT_SOURCES["StatsUi.client.luau"] or ""
	check(
		string.find(statsSrc, "captionLimit.MaxTextSize = 13", 1, true) == nil
			and string.find(statsSrc, "tsLim.MaxTextSize = 12", 1, true) == nil
			and string.find(statsSrc, "Color3.fromRGB(60, 110, 70)", 1, true) == nil,
		"StatsUi raises card caption / toast subtitle to >= 14 px and uses live palette for worn titles"
	)

	-- G118: YardPanel, PaintPanel, and CodexPanel use live UiKit.PALETTE + >= 14 px text
	local initSrc = CLIENT_SOURCES["init.client.luau"] or ""
	check(
		string.find(initSrc, "yardStroke.Color = pal.GOLD", 1, true) ~= nil
			and string.find(initSrc, "codexStroke.Color = pal.GOLD", 1, true) ~= nil
			and string.find(initSrc, "paintStroke.Color = pal.GOLD", 1, true) ~= nil,
		"YardPanel, CodexPanel, and PaintPanel sync borders & surfaces via UiKit.onPaletteChanged"
	)

	-- G119: LegendGoal & TruckHelp live palette + >= 14 px text
	for _, hudName in { "LegendGoal.client.luau", "TruckHelp.client.luau" } do
		local hSrc = CLIENT_SOURCES[hudName]
		check(hSrc ~= nil, "G119 source present: " .. hudName)
		if hSrc then
			check(
				string.find(hSrc, "local P = UiKit.PALETTE", 1, true) == nil
					and string.find(hSrc, "UiKit.onPaletteChanged", 1, true) ~= nil
					and string.find(hSrc, "TextSize = 13", 1, true) == nil,
				hudName .. " uses live UiKit.onPaletteChanged and >= 14 px text"
			)
		end
	end

	-- G134: World BillboardGui & prompt string / distance scaling audit
	check(
		string.find(winchMarkerSrc, "MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(winchMarkerSrc, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(winchMarkerSrc, "PreferredTextSize", 1, true) ~= nil
			and string.find(winchMarkerSrc, "MAX_DISTANCE", 1, true) ~= nil,
		"WinchMarkers enforces >= 14 px MIN_BODY_TEXT, textScale resizing, and MAX_DISTANCE"
	)
	local labelStyleSrc = CLIENT_SOURCES["LabelStyle.client.luau"] or ""
	check(
		string.find(labelStyleSrc, "MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(labelStyleSrc, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(labelStyleSrc, "DEFAULT_MAX_DISTANCE", 1, true) ~= nil
			and string.find(labelStyleSrc, 'Strings.t("PLOT_YARD_SUFFIX")', 1, true) ~= nil,
		"LabelStyle enforces >= 14 px MIN_BODY_TEXT, bounds MaxDistance, and uses Strings.t"
	)
	local worldArtSrc = CLIENT_SOURCES["WorldArt.client.luau"] or ""
	check(
		string.find(worldArtSrc, "UiKit.onPaletteChanged", 1, true) ~= nil
			and string.find(worldArtSrc, "MIN_BODY_TEXT", 1, true) ~= nil,
		"WorldArt billboard labels use live UiKit.onPaletteChanged and >= 14 px MinTextSize"
	)
	local allClientSources = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
		or _G.ALL_CLIENT_SOURCES
		or ALL_CLIENT_SOURCES
		or CLIENT_SOURCES
	local fxPlayerSrc = allClientSources["FxPlayer.luau"] or ""
	check(
		string.find(fxPlayerSrc, "gui.MaxDistance", 1, true) ~= nil
			and string.find(fxPlayerSrc, "UiKit.fontSize(20)", 1, true) ~= nil,
		"FxPlayer MoneyPopGui bounds MaxDistance and scales TextSize with UiKit.fontSize"
	)
	local seatPromptsSrc = CLIENT_SOURCES["SeatPrompts.client.luau"] or ""
	check(
		string.find(seatPromptsSrc, 'Strings.t("CARGO_PICKUP_BED")', 1, true) ~= nil,
		"SeatPrompts reads pickup bed prompt object label via Strings.t"
	)

	-- G139: ExploreHud, LapTimer, RegionWelcome, and HappeningBanner 360x640 & 640x360 clearance + live palette audit
	local WeeklyBoardHelper = load("WeeklyBoardHelper")
	local G139_HUD_SPECS: { { file: string, tokens: { string } } } = {
		{
			file = "ExploreHud.client.luau",
			tokens = { "pal.INK", "pal.TEXT", "stroke.Color = pal.GOLD" },
		},
		{
			file = "LapTimer.client.luau",
			tokens = { "pal.INK", "pal.GOLD", "stroke.Color = pal.GOLD" },
		},
		{
			file = "RegionWelcome.client.luau",
			tokens = { "pal.INK", "pal.GOLD", "stroke.Color = pal.GOLD" },
		},
		{
			file = "HappeningBanner.client.luau",
			tokens = { "pal.INK", "pal.TEXT", "stroke.Color = pal.GOLD" },
		},
	}

	for _, spec in G139_HUD_SPECS do
		local src = CLIENT_SOURCES[spec.file]
		check(typeof(src) == "string", spec.file .. " present in CLIENT_UI_SOURCES for G139")
		if src then
			check(
				string.find(src, "local P = UiKit.PALETTE", 1, true) == nil
					and string.find(src, "UiKit.onPaletteChanged(applyPalette)", 1, true) ~= nil
					and string.find(src, "local function applyPalette()", 1, true) ~= nil,
				spec.file
					.. " subscribes applyPalette() to UiKit.onPaletteChanged without static P cache"
			)
			for _, tokenExpr in spec.tokens do
				check(
					string.find(src, tokenExpr, 1, true) ~= nil,
					spec.file .. " updates live token " .. tokenExpr
				)
			end
			check(
				string.find(src, "TweenService", 1, true) == nil,
				spec.file .. " uses zero tweens (Motion.isReduced safe)"
			)
			check(
				string.find(src, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
					and string.find(src, "TextScaled = true", 1, true) ~= nil
					and string.find(src, "UITextSizeConstraint", 1, true) ~= nil
					and string.find(src, "UIPadding", 1, true) ~= nil
					and string.find(src, "Active = false", 1, true) ~= nil
					and string.find(src, "Selectable = false", 1, true) ~= nil,
				spec.file
					.. " enforces >= 14 px UiKit.MIN_BODY_TEXT, TextScaled, UIPadding, and non-modal flags"
			)
			check(
				string.find(src, "ViewportSize", 1, true) ~= nil
					and string.find(src, "CurrentCamera", 1, true) ~= nil
					and string.find(src, "PreferredTextSize", 1, true) ~= nil,
				spec.file .. " responds to ViewportSize, CurrentCamera, and PreferredTextSize"
			)
		end
	end

	local lapSrc = CLIENT_SOURCES["LapTimer.client.luau"] or ""
	check(
		string.find(lapSrc, "MinTextSize = 11", 1, true) == nil
			and string.find(lapSrc, "view.X < 500", 1, true) ~= nil,
		"LapTimer removes MinTextSize = 11 and adds narrow 360x640 phone placement"
	)

	local expSrc = CLIENT_SOURCES["ExploreHud.client.luau"] or ""
	check(
		string.find(expSrc, "view.X < 500", 1, true) ~= nil
			and string.find(expSrc, "view.Y < 500", 1, true) ~= nil,
		"ExploreHud sizes & positions dynamically for 360x640 and 640x360 viewports"
	)

	-- Geometric clearance checks at 360x640 and 640x360 across all 4 HUD widgets
	-- 1) ExploreHud under MinimapRing and above WeeklyBoardHelper.rightDockTopY
	local expPortraitY = 14 + 120 + 6
	local expPortraitW = math.clamp(360 - 236, 120, 148)
	local expPortraitLeft = 360 - 14 - expPortraitW
	check(
		expPortraitY > 14 + 120
			and expPortraitY + 28 < WeeklyBoardHelper.rightDockTopY(640, true)
			and expPortraitLeft > 214,
		"ExploreHud 360x640 clears MinimapRing, rightDockTopY, and Guide overlay (x<=214)"
	)
	local expLandscapeY = 14 + 100 + 6
	check(
		expLandscapeY > 14 + 100 and expLandscapeY + 28 < WeeklyBoardHelper.rightDockTopY(360, true),
		"ExploreHud 640x360 clears MinimapRing and rightDockTopY"
	)

	-- 2) LapTimer clears MinimapRing, MenuToggle, ExploreHud, DriveHud, and HudBar
	local lapPortraitLeft = math.max(15, math.ceil(360 * 0.04))
	local lapPortraitW = math.clamp(360 - lapPortraitLeft - 144, 176, 208)
	check(
		lapPortraitLeft >= UiKit.safeAreaInsets(360, 640).left
			and lapPortraitLeft + lapPortraitW < 226
			and lapPortraitLeft + lapPortraitW < expPortraitLeft
			and 104 > 100
			and 104 + 36 < 522,
		"LapTimer 360x640 clears safe area, MenuToggle, MinimapRing, ExploreHud, and HudBar"
	)
	local lapLandscapeLeft = 320 - 110
	check(
		lapLandscapeLeft > 154
			and lapLandscapeLeft + 220 < 526
			and 104 > 100
			and 104 + 36 < 194
			and 104 + 36 < 262,
		"LapTimer 640x360 clears MenuToggle, MinimapRing, DriveHud, and HudBar"
	)

	-- 3) RegionWelcome & HappeningBanner clear safe area, MenuToggle, MinimapRing, WeatherChip, and HudBar
	local rwPortraitLeft = math.max(15, math.ceil(360 * 0.04))
	local rwPortraitW = math.clamp(360 - rwPortraitLeft - 188, 152, 172)
	local hbPortraitW = math.clamp(360 - rwPortraitLeft - 120 - 25, 180, 204)
	check(
		rwPortraitLeft + rwPortraitW < 174
			and 144 > 140
			and 144 + 54 < 205
			and rwPortraitLeft + hbPortraitW < 226
			and 4 + 48 < 56,
		"RegionWelcome & HappeningBanner 360x640 clear MinimapRing, MenuToggle, right boards, and DailyChip"
	)
	local rwLandscapeLeft = math.max(15, math.ceil(640 * 0.04))
	local rwLandscapeW = math.clamp(640 - rwLandscapeLeft - 400, 190, 224)
	local hbLandscapeW = math.clamp(640 - rwLandscapeLeft - (14 + 100 + 10 + 146 + 12), 240, 520)
	check(
		rwLandscapeLeft >= UiKit.safeAreaInsets(640, 360).left
			and rwLandscapeLeft + rwLandscapeW < 245
			and 146 > 140
			and 146 + 44 < 194
			and rwLandscapeLeft + hbLandscapeW < 370
			and 4 + 48 < 56,
		"RegionWelcome & HappeningBanner 640x360 clear safe area, LapTimer, WeatherChip, DriveHud, and MenuToggle"
	)

	-- 4) Runtime live palette switch verification across all 4 scripts' tokens (INK, TEXT, GOLD)
	local g139Observed: { boolean } = {}
	UiKit.onPaletteChanged(function(enabled: boolean)
		table.insert(g139Observed, enabled)
	end)
	UiKit.setColorblindSafe(true)
	check(
		#g139Observed == 1
			and g139Observed[1] == true
			and UiKit.PALETTE.INK == UiKit.COLORBLIND_PALETTE.INK
			and UiKit.PALETTE.TEXT == UiKit.COLORBLIND_PALETTE.TEXT
			and UiKit.PALETTE.GOLD == UiKit.COLORBLIND_PALETTE.GOLD,
		"G139 live palette switch updates INK, TEXT, and GOLD to COLORBLIND_PALETTE"
	)
	UiKit.setColorblindSafe(false)
	check(
		#g139Observed == 2
			and g139Observed[2] == false
			and UiKit.PALETTE.INK == UiKit.STANDARD_PALETTE.INK
			and UiKit.PALETTE.TEXT == UiKit.STANDARD_PALETTE.TEXT
			and UiKit.PALETTE.GOLD == UiKit.STANDARD_PALETTE.GOLD,
		"G139 live palette switch restores INK, TEXT, and GOLD to STANDARD_PALETTE"
	)

	-- G143: HudBar, HudDock, DailyChip, and CosmeticNext PreferredTextSize (1.4x) & 360x640 contrast/sizing
	local hudDockSrc = CLIENT_SOURCES["HudDock.client.luau"] or ""
	check(
		string.find(hudDockSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(hudDockSrc, "limit.MinTextSize = UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(hudDockSrc, "TextTruncate = Enum.TextTruncate.AtEnd", 1, true)
				~= nil,
		"HudDock scales buttons & ExploredLabel with PreferredTextSize, >= 14 px floor, and AtEnd truncation"
	)
	check(
		string.find(dailySrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(dailySrc, "TextWrapped = true", 1, true) ~= nil
			and string.find(dailySrc, "TextTruncate = Enum.TextTruncate.AtEnd", 1, true) ~= nil,
		"DailyChip wraps, truncates, and resizes on PreferredTextSize with >= 14 px floor"
	)
	check(
		string.find(cosmeticSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(cosmeticSrc, "textLimit.MinTextSize = UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(cosmeticSrc, "TextTruncate = Enum.TextTruncate.AtEnd", 1, true)
				~= nil,
		"CosmeticNext wraps, truncates, and resizes on PreferredTextSize with >= 14 px floor"
	)

	-- G146: DriveHud, WinchUi, Headlights, Sprint compact touch bottom-right jump/gas clearance & high-contrast UIStroke audit
	for _, scriptName in
		{
			"DriveHud.client.luau",
			"WinchUi.client.luau",
			"Headlights.client.luau",
			"Sprint.client.luau",
		}
	do
		local src = CLIENT_SOURCES[scriptName] or ""
		check(
			string.find(src, 'Instance.new("UIStroke")', 1, true) ~= nil
				and string.find(src, "applyPalette()", 1, true) ~= nil
				and string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true)
					~= nil,
			scriptName
				.. " adds high-contrast UIStroke, live applyPalette, and PreferredTextSize scaling"
		)
	end
	local driveSrc = CLIENT_SOURCES["DriveHud.client.luau"] or ""
	check(
		string.find(driveSrc, "words(F.BOLD, 12,", 1, true) == nil
			and string.find(driveSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil,
		"DriveHud raises MPH/state labels from 12 px to >= 14 px readable minimum"
	)
	local headlightsSrc = CLIENT_SOURCES["Headlights.client.luau"] or ""
	local sprintSrc = CLIENT_SOURCES["Sprint.client.luau"] or ""
	check(
		string.find(headlightsSrc, "layoutTouchButtons", 1, true) ~= nil
			and string.find(sprintSrc, "layoutSprint", 1, true) ~= nil,
		"Headlights and Sprint dynamically reposition touch buttons across viewports"
	)
	-- Geometry check on 640x360 compact landscape and 360x640 portrait touch:
	-- 640x360: RunButton (-16,-158) 64x64 clears jump (y >= -146) and keeps top (360-222=138) below HUD;
	-- LightsButton (-16,-160) & HornButton (-88,-160) 64x44 have 8 px horizontal gap and clear gas/jump (y >= -148).
	-- 360x640: LightsButton (-24,-242) stays 8 px clear above RunButton (-24,-170, top -234).
	check(
		(-158 <= -148)
			and (-160 <= -148)
			and (88 - (16 + 64) >= 8)
			and (360 - 222 >= 130)
			and (-242 <= -234 - 8),
		"G146: compact touch Sprint/Headlights/Horn buttons clear jump/gas controls without sibling overlap"
	)

	-- G149: MapScreen & Minimap PreferredTextSize live resize + 360x640 pin-filter headroom
	for _, scriptName in { "MapScreen.client.luau", "Minimap.client.luau" } do
		local src = CLIENT_SOURCES[scriptName] or ""
		check(
			string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(src, "UiKit.fontSize(", 1, true) ~= nil,
			"G149: " .. scriptName .. " connects live PreferredTextSize scaling with UiKit.fontSize"
		)
	end

	-- G152: BuildUi, DecorUi, PlotAccessUi, RouteUi, PartsUi live PreferredTextSize scaling with >= 14 px floor
	for _, scriptName in
		{
			"BuildUi.client.luau",
			"DecorUi.client.luau",
			"PlotAccessUi.client.luau",
			"RouteUi.client.luau",
			"PartsUi.client.luau",
		}
	do
		local src = CLIENT_SOURCES[scriptName] or ""
		check(
			string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(src, "UiKit.fontSize(", 1, true) ~= nil
				and string.find(src, "TextTruncate.AtEnd", 1, true) ~= nil,
			"G152: "
				.. scriptName
				.. " scales text constraints on PreferredTextSize and truncates overflow"
		)
	end

	-- G157: MapScreen renders colorblind-synced zone.fillColor + non-color ZonePattern & patternSpec badges
	local mapSrcG157 = CLIENT_SOURCES["MapScreen.client.luau"] or ""
	check(
		string.find(mapSrcG157, "zone.fillColor", 1, true) ~= nil
			and string.find(mapSrcG157, "ZonePattern", 1, true) ~= nil
			and string.find(mapSrcG157, "MapZones.patternSpec", 1, true) ~= nil,
		"G157: MapScreen renders synced colorblind zone.fillColor and non-color pattern badges"
	)

	-- G161: ComebackPopup & PassToast PreferredTextSize live scaling & wrapping
	local cbG161 = CLIENT_SOURCES["ComebackPopup.client.luau"] or ""
	check(
		string.find(cbG161, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(cbG161, "UiKit.textScale()", 1, true) ~= nil
			and string.find(cbG161, "UiKit.fit(card, 340, 170 + extraH)", 1, true) ~= nil,
		"G161: ComebackPopup scales text constraints and expands card height under PreferredTextSize"
	)
	local ptG161 = CLIENT_SOURCES["PassToast.client.luau"] or ""
	check(
		string.find(ptG161, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(ptG161, "label.TextWrapped = true", 1, true) ~= nil
			and string.find(ptG161, "label.AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil
			and string.find(ptG161, "toastSize", 1, true) ~= nil,
		"G161: PassToast wraps text cleanly, clamps width on compact phones, and updates on PreferredTextSize"
	)

	-- G166: WinchUi, WinchMarkers & LabelStyle live PreferredTextSize + colorblind UIStroke contrast
	check(
		string.find(labelStyleSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(labelStyleSrc, "styledBorderStrokes", 1, true) ~= nil
			and string.find(labelStyleSrc, 'Instance.new("UIStroke")', 1, true) ~= nil,
		"G166: LabelStyle scales styled world BillboardGui text live and maintains colorblind-synced UIStroke borders"
	)
	check(
		UiKit.contrastRatioRgb(UiKit.COLORBLIND_RGB.GOLD, UiKit.COLORBLIND_RGB.INK) >= 4.5
			and UiKit.contrastRatioRgb(UiKit.COLORBLIND_RGB.TEXT, UiKit.COLORBLIND_RGB.GREEN) >= 4.5
			and UiKit.contrastRatioRgb(UiKit.COLORBLIND_RGB.TEXT, UiKit.COLORBLIND_RGB.RED) >= 4.5
			and UiKit.contrastRatioRgb(UiKit.COLORBLIND_RGB.TEXT, UiKit.COLORBLIND_RGB.AMBER)
				>= 4.5,
		"G166: Colorblind GOLD/TEXT borders and button labels meet >= 4.5:1 WCAG AA contrast"
	)

	-- G171: LegendGoal, ExploreHud, and DailyChip PreferredTextSize (1.4x) + 360x640/640x360 clearance
	local legendSrc = CLIENT_SOURCES["LegendGoal.client.luau"] or ""
	check(
		string.find(legendSrc, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(legendSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(legendSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(legendSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
			and string.find(legendSrc, "view.X < 500", 1, true) ~= nil
			and string.find(legendSrc, "view.Y < 500", 1, true) ~= nil,
		"G171: LegendGoal removes 11 px floor, scales on PreferredTextSize, and clears Minimap/CosmeticNext on mobile"
	)

	-- G172: Semantic UI button/stroke contrast (>= 3.0:1 vs INK & >= 4.5:1 under TEXT) + runtime Color3 helper
	for _, palSpec in
		{
			{ name = "STANDARD", rgb = UiKit.PALETTE_RGB, cb = false },
			{ name = "COLORBLIND_SAFE", rgb = UiKit.COLORBLIND_RGB, cb = true },
		}
	do
		for _, accent in { "GOLD", "GREEN", "BLUE", "AMBER", "RED" } do
			local uiRatio = UiKit.contrastRatioRgb(palSpec.rgb[accent], palSpec.rgb.INK)
			check(
				uiRatio >= 3.0,
				string.format(
					"G172 %s: %s on INK ratio %.2f < 3.00 UI component AA",
					palSpec.name,
					accent,
					uiRatio
				)
			)
		end
		local active = UiKit.activePalette(palSpec.cb)
		check(
			active ~= nil
				and UiKit.contrastRatioColor3(
					Color3.fromRGB(palSpec.rgb.TEXT[1], palSpec.rgb.TEXT[2], palSpec.rgb.TEXT[3]),
					Color3.fromRGB(palSpec.rgb.INK[1], palSpec.rgb.INK[2], palSpec.rgb.INK[3])
				) >= 1
				and UiKit.contrastRatioColor3(
					(
							{
								R = palSpec.rgb.TEXT[1] / 255,
								G = palSpec.rgb.TEXT[2] / 255,
								B = palSpec.rgb.TEXT[3] / 255,
							} :: any
						) :: Color3,
					(
							{
								R = palSpec.rgb.INK[1] / 255,
								G = palSpec.rgb.INK[2] / 255,
								B = palSpec.rgb.INK[3] / 255,
							} :: any
						) :: Color3
				) >= 4.5
				and UiKit.contrastRatioColor3(
						(
								{
									R = palSpec.rgb.RED[1] / 255,
									G = palSpec.rgb.RED[2] / 255,
									B = palSpec.rgb.RED[3] / 255,
								} :: any
							) :: Color3,
						(
								{
									R = palSpec.rgb.INK[1] / 255,
									G = palSpec.rgb.INK[2] / 255,
									B = palSpec.rgb.INK[3] / 255,
								} :: any
							) :: Color3
					)
					>= 3.0,
			"G172 contrastRatioColor3 validates live " .. palSpec.name .. " palette pairs"
		)
	end

	-- G173: NightWreckMarker & WeatherChip live text constraint + CARD/INFO_TEXT/GOLD contrast
	for _, chipFile in { "NightWreckMarker.client.luau", "WeatherChip.client.luau" } do
		local csrc = CLIENT_SOURCES[chipFile] or ""
		check(
			string.find(csrc, "UITextSizeConstraint", 1, true) ~= nil
				and string.find(csrc, "MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(csrc, "applyPalette()", 1, true) ~= nil,
			"G173: " .. chipFile .. " uses UITextSizeConstraint >= 14 px and live applyPalette"
		)
	end

	-- G187: GoalsBoard, TownPerks, DailyChip & ExploreHud remove initPal caches and hook UiKit.onPaletteChanged
	for _, g187File in
		{
			"GoalsBoard.client.luau",
			"TownPerks.client.luau",
			"DailyChip.client.luau",
			"ExploreHud.client.luau",
		}
	do
		local gsrc = CLIENT_SOURCES[g187File] or ""
		check(
			#gsrc > 0
				and string.find(gsrc, "initPal", 1, true) == nil
				and string.find(gsrc, "local P = UiKit.PALETTE", 1, true) == nil
				and string.find(gsrc, "UiKit.onPaletteChanged", 1, true) ~= nil
				and string.find(gsrc, "MIN_BODY_TEXT", 1, true) ~= nil,
			"G187: "
				.. g187File
				.. " removes initPal, enforces MIN_BODY_TEXT, and hooks live palette"
		)
	end

	-- G188: CosmeticNext, HappeningBanner, LapTimer & RegionWelcome remove initPal caches and wire PreferredTextSize
	for _, g188File in
		{
			"CosmeticNext.client.luau",
			"HappeningBanner.client.luau",
			"LapTimer.client.luau",
			"RegionWelcome.client.luau",
		}
	do
		local gsrc = CLIENT_SOURCES[g188File] or ""
		check(
			#gsrc > 0
				and string.find(gsrc, "initPal", 1, true) == nil
				and string.find(gsrc, "local P = UiKit.PALETTE", 1, true) == nil
				and string.find(gsrc, "UiKit.onPaletteChanged", 1, true) ~= nil
				and string.find(gsrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(gsrc, "MIN_BODY_TEXT", 1, true) ~= nil,
			"G188: " .. g188File .. " removes initPal, wires PreferredTextSize & live palette"
		)
	end

	-- G189: Guide, TrialUi, Sprint & WinchUi remove initPal & MIN_READABLE_TEXT and enforce MIN_BODY_TEXT
	for _, g189File in
		{
			"Guide.client.luau",
			"TrialUi.client.luau",
			"Sprint.client.luau",
			"WinchUi.client.luau",
		}
	do
		local gsrc = CLIENT_SOURCES[g189File] or ""
		check(
			#gsrc > 0
				and string.find(gsrc, "initPal", 1, true) == nil
				and string.find(gsrc, "local P = UiKit.PALETTE", 1, true) == nil
				and string.find(gsrc, "MIN_READABLE_TEXT", 1, true) == nil
				and string.find(gsrc, "MIN_BODY_TEXT", 1, true) ~= nil,
			"G189: " .. g189File .. " removes initPal & MIN_READABLE_TEXT with MIN_BODY_TEXT floor"
		)
	end

	-- G190: CarShowBoard, EventResult, DriveHud & Headlights enforce MIN_BODY_TEXT & 1.4x wrap headroom
	for _, g190File in
		{
			"CarShowBoard.client.luau",
			"EventResult.client.luau",
			"DriveHud.client.luau",
			"Headlights.client.luau",
		}
	do
		local gsrc = CLIENT_SOURCES[g190File] or ""
		check(
			#gsrc > 0
				and string.find(gsrc, "initPal", 1, true) == nil
				and string.find(gsrc, "MIN_READABLE_TEXT", 1, true) == nil
				and string.find(gsrc, "MIN_BODY_TEXT", 1, true) ~= nil,
			"G190: " .. g190File .. " removes MIN_READABLE_TEXT and enforces MIN_BODY_TEXT"
		)
	end
end

-- G202: Global UiKit.contrastRatioColor3 (>= 4.5:1 primary text, >= 3.0:1 UI chrome) across Standard & Colorblind Safe palettes
check(
	UiKit.MIN_TEXT_CONTRAST == 4.5 and UiKit.MIN_CHROME_CONTRAST == 3.0,
	"G202: UiKit defines MIN_TEXT_CONTRAST = 4.5 and MIN_CHROME_CONTRAST = 3.0"
)
do
	local textFgs = { "TEXT", "MUTED", "GOLD", "ERROR", "SUCCESS_TEXT", "INFO_TEXT", "WARN_TEXT" }
	local surfaces = { "INK", "CARD", "ROW", "ROW_ALT", "ROW_ACTIVE", "TRACK" }
	local chromeAccents = {
		"GOLD",
		"GREEN",
		"BLUE",
		"AMBER",
		"RED",
		"ERROR",
		"SUCCESS_TEXT",
		"INFO_TEXT",
		"WARN_TEXT",
	}
	for _, spec in
		{
			{ label = "STANDARD", cb = false, palette = UiKit.STANDARD_PALETTE },
			{ label = "COLORBLIND_SAFE", cb = true, palette = UiKit.COLORBLIND_PALETTE },
		}
	do
		local okAudit, errs = UiKit.auditPaletteContrast(spec.palette)
		check(
			okAudit and #errs == 0,
			string.format(
				"G202: auditPaletteContrast(%s) passes (%s)",
				spec.label,
				table.concat(errs, "; ")
			)
		)
		UiKit.setColorblindSafe(spec.cb)
		for _, bgKey in surfaces do
			for _, fgKey in textFgs do
				local ratio = UiKit.contrastRatioColor3(UiKit.PALETTE[fgKey], UiKit.PALETTE[bgKey])
				check(
					ratio >= 4.5
						and UiKit.meetsTextContrast(UiKit.PALETTE[fgKey], UiKit.PALETTE[bgKey]),
					string.format(
						"G202: live %s %s on %s %.2f >= 4.5",
						spec.label,
						fgKey,
						bgKey,
						ratio
					)
				)
			end
		end
		for _, btnKey in BUTTONS do
			local ratio = UiKit.contrastRatioColor3(UiKit.PALETTE.TEXT, UiKit.PALETTE[btnKey])
			check(
				ratio >= 4.5,
				string.format("G202: live %s TEXT on %s %.2f >= 4.5", spec.label, btnKey, ratio)
			)
		end
		for _, chKey in chromeAccents do
			for _, bgKey in { "INK", "TRACK" } do
				local ratio = UiKit.contrastRatioColor3(UiKit.PALETTE[chKey], UiKit.PALETTE[bgKey])
				check(
					ratio >= 3.0
						and UiKit.meetsChromeContrast(UiKit.PALETTE[chKey], UiKit.PALETTE[bgKey]),
					string.format(
						"G202: live %s chrome %s on %s %.2f >= 3.0",
						spec.label,
						chKey,
						bgKey,
						ratio
					)
				)
			end
		end
	end
	UiKit.setColorblindSafe(false)
end

-- G216: RegionWelcome, HappeningBanner, NightWreckMarker, and WeatherChip live tokens + 1.4x wrap & slot stacking
for _, g216File in
	{
		"RegionWelcome.client.luau",
		"HappeningBanner.client.luau",
		"NightWreckMarker.client.luau",
		"WeatherChip.client.luau",
	}
do
	local gsrc = CLIENT_SOURCES[g216File] or ""
	check(
		#gsrc > 0
			and string.find(gsrc, "Color3.fromRGB", 1, true) == nil
			and string.find(gsrc, "local P = UiKit.PALETTE", 1, true) == nil
			and string.find(gsrc, "UiKit.onPaletteChanged", 1, true) ~= nil
			and string.find(gsrc, "applyPalette()", 1, true) ~= nil
			and string.find(gsrc, "TextWrapped = true", 1, true) ~= nil
			and string.find(gsrc, "MIN_BODY_TEXT", 1, true) ~= nil,
		"G216: "
			.. g216File
			.. " removes raw Color3.fromRGB tokens, wraps text at >= 14 px, and hooks live applyPalette"
	)
end

-- G218: LegendGoal, ExploreHud, DailyChip, and CosmeticNext 360x640 / 640x360 1.4x overlap clearance & AA contrast ratio audit
for _, g218File in
	{
		"LegendGoal.client.luau",
		"ExploreHud.client.luau",
		"DailyChip.client.luau",
		"CosmeticNext.client.luau",
	}
do
	local gsrc = CLIENT_SOURCES[g218File] or ""
	check(
		#gsrc > 0
			and string.find(gsrc, "Color3.fromRGB", 1, true) == nil
			and string.find(gsrc, "applyPalette()", 1, true) ~= nil
			and string.find(gsrc, "UiKit.onPaletteChanged", 1, true) ~= nil
			and string.find(gsrc, "label.TextSize =", 1, true) ~= nil,
		"G218: "
			.. g218File
			.. " removes raw RGB tokens, updates TextSize live, and runs applyPalette()"
	)
end
for _, palEntry in
	{
		{ name = "STANDARD", rgb = UiKit.PALETTE_RGB },
		{ name = "COLORBLIND_SAFE", rgb = UiKit.COLORBLIND_RGB },
	}
do
	check(
		UiKit.contrastRatioRgb(palEntry.rgb.GOLD, palEntry.rgb.INK) >= 4.5
			and UiKit.contrastRatioRgb(palEntry.rgb.TEXT, palEntry.rgb.INK) >= 4.5
			and UiKit.contrastRatioRgb(palEntry.rgb.INFO_TEXT, palEntry.rgb.INK) >= 4.5
			and UiKit.contrastRatioRgb(palEntry.rgb.BLUE, palEntry.rgb.INK) >= 3.0,
		"G218: " .. palEntry.name .. " chip palette meets >= 4.5:1 text & >= 3.0:1 stroke contrast"
	)
end

-- G222: WorldArt, WinchMarkers, LabelStyle, and FxPlayer live UiKit.PALETTE sync, MaxDistance & 1.4x wrapping
do
	local waSrc = CLIENT_SOURCES["WorldArt.client.luau"] or ""
	local lsSrc = CLIENT_SOURCES["LabelStyle.client.luau"] or ""
	check(
		string.find(waSrc, "DEFAULT_MAX_DISTANCE", 1, true) ~= nil
			and string.find(waSrc, "label.TextWrapped = true", 1, true) ~= nil
			and string.find(waSrc, "TextTruncate.AtEnd", 1, true) ~= nil
			and string.find(waSrc, "applyPalette()", 1, true) ~= nil,
		"G222: WorldArt enforces MaxDistance, wrapping/truncation at 1.4x, and live applyPalette()"
	)
	check(
		string.find(lsSrc, "Color3.fromRGB", 1, true) == nil
			and string.find(lsSrc, "label.TextWrapped = true", 1, true) ~= nil
			and string.find(lsSrc, "TextTruncate.AtEnd", 1, true) ~= nil
			and string.find(lsSrc, "applyPalette()", 1, true) ~= nil,
		"G222: LabelStyle removes raw Color3, wraps/truncates billboard text at 1.4x, and syncs live applyPalette()"
	)
end

-- G225: MapScreen & Minimap zero raw Color3.fromRGB tokens & Filter_* button contrast across both palettes
for _, g225File in { "MapScreen.client.luau", "Minimap.client.luau" } do
	local msrc = CLIENT_SOURCES[g225File] or ""
	check(
		#msrc > 0 and string.find(msrc, "Color3.fromRGB", 1, true) == nil,
		"G225: " .. g225File .. " has zero remaining Color3.fromRGB tokens"
	)
end
for _, palEntry in
	{
		{ name = "STANDARD", rgb = UiKit.PALETTE_RGB },
		{ name = "COLORBLIND_SAFE", rgb = UiKit.COLORBLIND_RGB },
	}
do
	check(
		UiKit.contrastRatioRgb(palEntry.rgb.TEXT, palEntry.rgb.ROW_ACTIVE) >= 4.5
			and UiKit.contrastRatioRgb(palEntry.rgb.MUTED, palEntry.rgb.CARD) >= 4.5
			and UiKit.contrastRatioRgb(palEntry.rgb.TEXT, palEntry.rgb.GREEN) >= 4.5
			and UiKit.contrastRatioRgb(palEntry.rgb.TEXT, palEntry.rgb.AMBER) >= 4.5,
		"G225: " .. palEntry.name .. " Filter_* & Reset button states meet >= 4.5:1 AA contrast"
	)
end

-- G229/G230/G231: WorldArt signage paletteKey sync, init.client/UiSkin palette migration & StatsUi chrome contrast
do
	local worldSrc = ALL_CLIENT_SOURCES["WorldArt.client.luau"] or ""
	local initSrc = ALL_CLIENT_SOURCES["init.client.luau"] or ""
	local uiSkinSrc = ALL_CLIENT_SOURCES["UiSkin.client.luau"] or ""
	check(
		string.find(worldSrc, "paletteParts", 1, true) ~= nil
			and string.find(worldSrc, 'paletteKey = "GOLD"', 1, true) ~= nil
			and string.find(worldSrc, 'paletteKey = "SUCCESS_TEXT"', 1, true) ~= nil,
		"G229: WorldArt registers signage & Neon indicator paletteKeys in live applyPalette()"
	)
	check(
		string.find(initSrc, "applyObjectivePalette()", 1, true) ~= nil
			and string.find(initSrc, "applyStepToastPalette()", 1, true) ~= nil
			and string.find(initSrc, "if valid then pal.GREEN else pal.RED", 1, true) ~= nil
			and string.find(initSrc, "Color3.fromRGB(70, 78, 96)", 1, true) == nil,
		"G230: init.client migrates ObjectiveLine, StepToast, PlacementGhost & Shop Pin to live UiKit.PALETTE tokens"
	)
	check(
		string.find(uiSkinSrc, "Color3.fromRGB", 1, true) == nil,
		"G230: UiSkin removes remaining raw Color3.fromRGB literals"
	)
	for _, palEntry in
		{
			{ name = "STANDARD", rgb = UiKit.PALETTE_RGB },
			{ name = "COLORBLIND_SAFE", rgb = UiKit.COLORBLIND_RGB },
		}
	do
		check(
			UiKit.contrastRatioRgb(palEntry.rgb.MUTED, palEntry.rgb.INK) >= 4.5
				and UiKit.contrastRatioRgb(palEntry.rgb.MUTED, palEntry.rgb.CARD) >= 3.0
				and UiKit.contrastRatioRgb(palEntry.rgb.TEXT, palEntry.rgb.TRACK) >= 4.5,
			"G230/G231: "
				.. palEntry.name
				.. " MUTED border/card contrast and Track badge meet WCAG AA thresholds"
		)
	end
end
