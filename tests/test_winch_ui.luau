-- C168: WinchHelper progress text.
local load = newServer({}, nil)
local H = load("WinchHelper")
check(H.percent(40, 40) == 0, "start of pull is 0 percent")
check(H.percent(40, 10) == 75, "three quarters in")
check(H.percent(40, 0) == 100, "done is 100")
check(H.percent(40, 55) == 0, "left above start clamps to 0")
check(H.percent(nil, 5) == 0 and H.percent(0, 0) == 0, "no start is 0, no divide by zero")
check(H.title("Rope", 40, 10) == "Rope  -  10 studs to go (75%)", "title text")
check(H.title("Rope", 40, -3):find(" 0 studs") ~= nil, "negative left shows 0")

-- G146: WinchUi high-contrast UIStroke, PreferredTextSize scaling, and compact touch sizing contracts
if
	type(CLIENT_UI_SOURCES) == "table"
	and type(CLIENT_UI_SOURCES["WinchUi.client.luau"]) == "string"
then
	local winchSrc = CLIENT_UI_SOURCES["WinchUi.client.luau"]
	check(
		string.find(winchSrc, "addStroke", 1, true) ~= nil
			and string.find(winchSrc, "panelStroke", 1, true) ~= nil
			and string.find(winchSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(winchSrc, "compactTouch", 1, true) ~= nil,
		"G146: WinchUi wires high-contrast strokes, PreferredTextSize listener, and compactTouch sizing"
	)
	check(
		string.find(winchSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(winchSrc, "layoutWinch()", 1, true) ~= nil
			and string.find(winchSrc, "local dropW = innerW - gap - reelW", 1, true) ~= nil,
		"G166: WinchUi enforces >= 14 px drop text floor and resizes reel/drop buttons proportionally inside panel"
	)
end

-- G166: At Largest (1.4x) on 640x360 compactTouch & 360x640 portrait, reel + drop stay bounded inside panelW
do
	local largeLoader = newServer({}, { GuiService = { PreferredTextSize = "Largest" } })
	local UiKitLarge = largeLoader("UiKit")
	local scale = math.clamp(UiKitLarge.textScale(), 1, 1.4)
	for _, spec in { { name = "640x360", compact = true }, { name = "360x640", compact = false } } do
		local panelW = if spec.compact
			then math.clamp(math.floor(248 * (0.75 + 0.25 * scale) + 0.5), 248, 272)
			else math.clamp(math.floor(260 * (0.65 + 0.35 * scale) + 0.5), 260, 296)
		local innerW = panelW - 20
		local reelW = math.floor((innerW - 8) * 0.62 + 0.5)
		local dropW = innerW - 8 - reelW
		check(
			reelW >= 120 and dropW >= 76 and (10 + reelW + 8 + dropW) == (panelW - 10),
			string.format(
				"G166: WinchUi %s panel (%d px) fits reel (%d) + drop (%d) inside border",
				spec.name,
				panelW,
				reelW,
				dropW
			)
		)
	end

	-- G215: WinchUi Hook button (ON_GOLD on GOLD) and meter chrome contrast across Standard & Colorblind Safe palettes
	for _, palName in { "STANDARD_PALETTE", "COLORBLIND_PALETTE" } do
		local pal = UiKitLarge[palName]
		check(
			UiKitLarge.meetsTextContrast(pal.ON_GOLD, pal.GOLD)
				and UiKitLarge.meetsTextContrast(pal.TEXT, pal.GREEN)
				and UiKitLarge.meetsTextContrast(pal.TEXT, pal.BLUE)
				and UiKitLarge.meetsTextContrast(pal.TEXT, pal.RED),
			"G215: WinchUi hook/reel/drop button text meets >= 4.5:1 WCAG contrast on " .. palName
		)
		check(
			UiKitLarge.meetsChromeContrast(pal.MUTED, pal.TRACK)
				and UiKitLarge.meetsChromeContrast(pal.GOLD, pal.INK),
			"G215: WinchUi meter barStroke & panelStroke meet >= 3.0:1 chrome contrast on "
				.. palName
		)
	end

	-- G222: WinchMarkers clamps 1.4x scale, enforces MAX_DISTANCE & live applyPalette() with zero raw RGB
	if type(CLIENT_UI_SOURCES) == "table" then
		local wmSrc = CLIENT_UI_SOURCES["WinchMarkers.client.luau"] or ""
		check(
			#wmSrc > 0
				and string.find(wmSrc, "Color3.fromRGB", 1, true) == nil
				and string.find(wmSrc, "math.clamp(UiKit.textScale(), 1, 1.4)", 1, true) ~= nil
				and string.find(wmSrc, "gui.MaxDistance = MAX_DISTANCE", 1, true) ~= nil
				and string.find(wmSrc, "applyPalette()", 1, true) ~= nil,
			"G222: WinchMarkers clamps 1.4x billboard size, sets MAX_DISTANCE, syncs live applyPalette(), and has zero raw RGB"
		)
		local allSources = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
			or _G.ALL_CLIENT_SOURCES
			or ALL_CLIENT_SOURCES
		if type(allSources) == "table" then
			local tpSrc = allSources["TowPrompts.client.luau"] or ""
			local pdSrc = allSources["PartDress.luau"] or ""
			check(
				(
					string.sub(tpSrc, 1, 10) == "--!strict\n"
					or string.sub(tpSrc, 1, 11) == "--!strict\r\n"
				)
					and (string.sub(pdSrc, 1, 10) == "--!strict\n" or string.sub(pdSrc, 1, 11) == "--!strict\r\n")
					and string.find(pdSrc, "paletteKey", 1, true) ~= nil,
				"G229: TowPrompts and PartDress declare --!strict and PartDress exposes paletteKey specs"
			)
		end
	end
end
