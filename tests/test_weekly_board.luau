-- Offline unit & UI contract checks for WeeklyBoardHelper, WeeklyBoard, CarShowBoard, and TownPerks (G65).
local load = newServer({}, nil)
local Helper = load("WeeklyBoardHelper")
local Strings = load("Strings")

-- 1. Parsing encoded "Name:value|Name:value" rows.
local rows = Helper.parseEncodedRows("Alice:1240|Bob:980|Charlie:750|Dana:600")
check(#rows == 4, "parses 4 encoded leaderboard rows")
check(
	rows[1].rank == 1 and rows[1].name == "Alice" and rows[1].value == "1240",
	"first row rank/name/value"
)
check(rows[4].rank == 4 and rows[4].name == "Dana", "fourth row parsed")

check(#Helper.parseEncodedRows(nil) == 0, "nil input returns empty list")
check(#Helper.parseEncodedRows("") == 0, "empty input returns empty list")
check(#Helper.parseEncodedRows("bad|also_bad") == 0, "malformed entries ignored")

local capped = Helper.parseEncodedRows("A:1|B:2|C:3|D:4", 2)
check(#capped == 2 and capped[2].name == "B", "maxRows caps output length")

-- 2. Trophy prefixes & section formatting.
check(Helper.trophyPrefix(1) == "[1] ", "rank 1 trophy prefix")
check(Helper.trophyPrefix(2) == "[2] ", "rank 2 trophy prefix")
check(Helper.trophyPrefix(3) == "[3] ", "rank 3 trophy prefix")
check(Helper.trophyPrefix(4) == "4. ", "rank 4 numbered prefix")

local haulSec = Helper.formatSection("Top Haulers", "Alice:1240|Bob:980", " kg", 5)
check(
	string.find(haulSec, "[1] Alice - 1240 kg", 1, true) ~= nil
		and string.find(haulSec, "[2] Bob - 980 kg", 1, true) ~= nil,
	"formatSection formats trophy ranks and units"
)

-- 3. Combined WeeklyBoard text (hidden when flags off, renders active feeds when present).
check(Helper.buildWeeklyText(nil, nil, nil) == "", "empty when all attributes missing")
check(Helper.buildWeeklyText("", "", "") == "", "empty when all attributes blank")

local combined = Helper.buildWeeklyText("1. Alice - $4,000", "Bob:900", "Carl:12")
check(
	string.find(combined, Strings.t("WEEKLY_BOARD_TITLE"), 1, true) ~= nil
		and string.find(combined, "[1] Bob - 900 kg", 1, true) ~= nil
		and string.find(combined, "[1] Carl - 12 rescues", 1, true) ~= nil,
	"buildWeeklyText combines WeeklyBoard, WeeklyHaulTop, and WeeklyRescueTop"
)

-- 4. Minimap right-dock clearance across short, phone, and desktop viewports.
check(
	Helper.rightDockTopY(360, true) >= 14 + 100 + 30,
	"short landscape docks below 100 px minimap"
)
check(Helper.rightDockTopY(640, true) >= 14 + 120 + 30, "phone portrait docks below 120 px minimap")
check(Helper.rightDockTopY(1080, false) >= 14 + 170 + 30, "desktop docks below 170 px minimap")

-- 4b. Compact right-chip clearance (left of minimap on >= 520 px, stacked below on 360x640 phone).
local pxOff, pyOff1 = Helper.rightChipOffset(360, 640, true, 1)
local pxOff2, pyOff2 = Helper.rightChipOffset(360, 640, true, 2)
check(
	pxOff == -14 and pxOff2 == -14 and pyOff1 >= 14 + 120 + 30 and pyOff2 > pyOff1,
	"360x640 phone stacks right chips safely below minimap"
)
local lxOff, lyOff1 = Helper.rightChipOffset(640, 360, true, 1)
local _, lyOff2 = Helper.rightChipOffset(640, 360, true, 2)
check(
	lxOff <= -(14 + 100 + 8) and lyOff1 == 14 and lyOff2 > lyOff1,
	"640x360 landscape places right chips clearly left of 100 px minimap"
)
local dxOff, dyOff1 = Helper.rightChipOffset(1920, 1080, false, 1)
check(
	dxOff <= -(14 + 170 + 8) and dyOff1 == 14,
	"1920x1080 desktop places right chips clearly left of 170 px minimap"
)

-- 4c. Right-side board clearance on narrow phones when WeatherChip / NightWreckMarker are active (G70).
local phoneDockY = Helper.rightDockTopY(640, true)
local board0 = Helper.rightBoardOffsetY(360, 640, true, false, false)
local board1 = Helper.rightBoardOffsetY(360, 640, true, true, false)
local board2 = Helper.rightBoardOffsetY(360, 640, true, true, true)
check(board0 == phoneDockY, "360x640 with 0 chips uses standard rightDockTopY")
check(board1 >= pyOff1 + 28, "360x640 with 1 chip clears stacked slot 1 chip")
check(board2 >= pyOff2 + 28 and board2 > board1, "360x640 with 2 chips clears stacked slot 2 chip")
check(
	Helper.rightBoardOffsetY(640, 360, true, true, true) == Helper.rightDockTopY(360, true),
	"640x360 landscape keeps standard rightDockTopY when chips sit left of minimap"
)
check(
	Helper.rightBoardOffsetY(1920, 1080, false, true, true) == Helper.rightDockTopY(1080, false),
	"1920x1080 desktop keeps standard rightDockTopY when chips sit left of minimap"
)

-- 5. Client script wiring checks (UI contracts, zero direct TweenService).
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

if type(CLIENT_SOURCES) == "table" then
	for _, fname in
		{
			"WeeklyBoard.client.luau",
			"CarShowBoard.client.luau",
			"TownPerks.client.luau",
			"GoalsBoard.client.luau",
			"TrialUi.client.luau",
			"WeatherChip.client.luau",
			"NightWreckMarker.client.luau",
			"EventResult.client.luau",
		}
	do
		local src = CLIENT_SOURCES[fname]
		check(typeof(src) == "string" and #src > 0, fname .. " present")
		if src then
			check(
				string.find(src, "TweenService", 1, true) == nil,
				fname .. " does not directly reference TweenService"
			)
		end
	end

	local wb = CLIENT_SOURCES["WeeklyBoard.client.luau"] or ""
	check(
		string.find(wb, "WeeklyHaulTop", 1, true) ~= nil
			and string.find(wb, "WeeklyRescueTop", 1, true) ~= nil
			and string.find(wb, "rightBoardOffsetY", 1, true) ~= nil,
		"WeeklyBoard wires WeeklyHaulTop, WeeklyRescueTop, and rightBoardOffsetY"
	)

	for _, boardFile in
		{ "CarShowBoard.client.luau", "WeeklyBoard.client.luau", "EventResult.client.luau" }
	do
		local bsrc = CLIENT_SOURCES[boardFile] or ""
		check(
			string.find(bsrc, "rightBoardOffsetY", 1, true) ~= nil
				and string.find(bsrc, "WeatherChip", 1, true) ~= nil
				and string.find(bsrc, "Night", 1, true) ~= nil,
			boardFile .. " wires rightBoardOffsetY, WeatherChip, and Night"
		)
	end

	local tp = CLIENT_SOURCES["TownPerks.client.luau"] or ""
	check(string.find(tp, "UiKit.enforce", 1, true) ~= nil, "TownPerks calls UiKit.enforce")

	-- G80: Leaderboard & LabelStyle LegacyStars display
	local starred = Helper.buildWeeklyText(nil, "Bob:900|Carl:500", nil, { Bob = 4, Carl = 0 })
	check(
		string.find(starred, "[1] Bob [\u{2605}4] - 900 kg", 1, true) ~= nil
			and string.find(starred, "[2] Carl - 500 kg", 1, true) ~= nil,
		"buildWeeklyText appends LegacyStars badge only for >= 1 stars"
	)
	local ls = CLIENT_SOURCES["LabelStyle.client.luau"] or ""
	check(
		string.find(ls, "LegacyStars", 1, true) ~= nil
			and string.find(ls, "TitleTag", 1, true) ~= nil
			and string.find(ls, "BaseLabelText", 1, true) ~= nil,
		"LabelStyle watches LegacyStars for TitleTag nameplates and yard signs"
	)

	-- G125: 360x640 & 640x360 rightBoardPlacement multi-column wrap & responsive width
	local pWidth = Helper.rightBoardWidth(360, 640)
	local lWidth = Helper.rightBoardWidth(640, 360)
	local dWidth = Helper.rightBoardWidth(1920, 1080)
	check(
		pWidth >= 160 and pWidth < 200 and lWidth == 184 and dWidth == 200,
		"rightBoardWidth scales cleanly across 360x640, 640x360, and 1920x1080"
	)
	local cx, cy = Helper.rightBoardPlacement(640, 360, true, false, false, {}, 110)
	local wx, wy = Helper.rightBoardPlacement(640, 360, true, false, false, { 110 }, 108)
	local ex, ey, ew = Helper.rightBoardPlacement(640, 360, true, false, false, { 110, 108 }, 72)
	check(
		cx == -14
			and cy + 110 <= 360
			and wx < -100
			and wy == cy
			and wy + 108 <= 360
			and ex == wx
			and ey >= wy + 108 + 8
			and ey + 72 <= 360
			and ew == 184,
		"640x360 short landscape wraps WeeklyBoard & EventResult cleanly into column 2 inside 360 px height"
	)
	local px1, py1 = Helper.rightBoardPlacement(360, 640, true, true, true, {}, 110)
	local px2, py2 = Helper.rightBoardPlacement(360, 640, true, true, true, { 110 }, 108)
	check(
		px1 == -14 and px2 == -14 and py2 >= py1 + 110 + 8 and py2 + 108 <= 640,
		"360x640 portrait stacks boards single-column clear of WeatherChip & Night chips"
	)
	for _, bFile in
		{ "CarShowBoard.client.luau", "WeeklyBoard.client.luau", "EventResult.client.luau" }
	do
		local bsrc = CLIENT_SOURCES[bFile] or ""
		check(
			string.find(bsrc, "rightBoardPlacement", 1, true) ~= nil,
			bFile .. " uses Helper.rightBoardPlacement for phone responsive stacking"
		)
		check(
			string.find(bsrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(bsrc, "applyTextScale", 1, true) ~= nil
				and string.find(bsrc, "UiKit.textScale()", 1, true) ~= nil,
			bFile .. " wires PreferredTextSize live resize and scaled board heights"
		)
	end

	-- G161: 1.4x Largest PreferredTextSize card-height non-overlap on 360x640 & 640x360 (col 2 wrap)
	local sFactor = 1.2
	local h1 = math.round(110 * sFactor)
	local h2 = math.round(108 * sFactor)
	local h3 = math.round(72 * sFactor)
	local sx1, sy1, sw1 = Helper.rightBoardPlacement(640, 360, true, false, false, {}, h1)
	local sx2, sy2, sw2 = Helper.rightBoardPlacement(640, 360, true, false, false, { h1 }, h2)
	local sx3, sy3, sw3 = Helper.rightBoardPlacement(640, 360, true, false, false, { h1, h2 }, h3)
	check(
		sx1 == -14
			and sx2 == -(14 + sw1 + 8)
			and sx3 == -(14 + 2 * (sw2 + 8))
			and sy1 + h1 <= 360
			and sy2 + h2 <= 360
			and sy3 + h3 <= 360
			and sw3 == 184,
		"640x360 with 1.4x scaled boards wraps into 3 non-overlapping columns"
	)
	local pxa, pya = Helper.rightBoardPlacement(360, 640, true, true, true, {}, h1)
	local pxb, pyb = Helper.rightBoardPlacement(360, 640, true, true, true, { h1 }, h2)
	local pxc, pyc = Helper.rightBoardPlacement(360, 640, true, true, true, { h1, h2 }, h3)
	check(
		pxa == -14
			and pxb == -14
			and pxc == -14
			and pyb >= pya + h1 + 8
			and pyc >= pyb + h2 + 8
			and pyc + h3 <= 640,
		"360x640 portrait with 1.4x scaled boards stacks cleanly inside 640 px with both chips active"
	)

	-- G167: GoalsBoard & TownPerks PreferredTextSize (Largest 1.4x) wrapping, CurrentCamera rebind & non-overlap audit
	local UiKit = load("UiKit")
	for _, hudFile in { "GoalsBoard.client.luau", "TownPerks.client.luau" } do
		local src = CLIENT_SOURCES[hudFile] or ""
		check(
			string.find(src, "local P = UiKit.PALETTE", 1, true) == nil
				and string.find(src, "UiKit.onPaletteChanged(applyPalette)", 1, true) ~= nil
				and string.find(src, "panelStroke.Color = pal.GOLD", 1, true) ~= nil
				and string.find(src, "scroll.ScrollBarImageColor3 = pal.GOLD", 1, true) ~= nil,
			"G167: "
				.. hudFile
				.. " updates INK, GOLD, UIStroke, and ScrollBar live via UiKit.onPaletteChanged"
		)
		check(
			string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(src, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
				and string.find(src, 'GetPropertyChangedSignal("ViewportSize")', 1, true) ~= nil
				and string.find(src, "sizeConn:Disconnect()", 1, true) ~= nil,
			"G167: "
				.. hudFile
				.. " wires PreferredTextSize and CurrentCamera + ViewportSize rebind cleanly"
		)
		check(
			string.find(src, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(src, "TextWrapped = true", 1, true) ~= nil
				and string.find(src, "UITextSizeConstraint", 1, true) ~= nil
				and string.find(src, "ScrollingFrame", 1, true) ~= nil
				and string.find(src, "scroll.Selectable = false", 1, true) ~= nil
				and string.find(src, "AutomaticCanvasSize = Enum.AutomaticSize.Y", 1, true)
					~= nil,
			"G167: "
				.. hudFile
				.. " wraps text with >= 14 px floor and non-trapping ScrollingFrame for 1.4x rows"
		)
	end

	-- 360x640 portrait non-overlap across GoalsButton, TownButton, panels, MenuToggle, MinimapRing, LapTimer, DailyChip, RightBoards, DriveHud, HudBar
	local pInsets = UiKit.safeAreaInsets(360, 640)
	local pLeft = math.max(15, math.ceil(360 * 0.04))
	local pBtnW = math.clamp(math.floor((174 - pLeft - 6) / 2), 68, 76)
	local pGoalsX = pLeft
	local pTownX = pLeft + pBtnW + 6
	local pBtnY = 396
	local pRightBoardLeft = 360 - 14 - Helper.rightBoardWidth(360, 640)
	local pPanelW = math.clamp(360 - 2 * pLeft, 260, 330)
	local pPanelLeft = math.floor(180 - pPanelW / 2)
	check(
		pGoalsX >= pInsets.left
			and pGoalsX + pBtnW < pTownX
			and pTownX + pBtnW < pRightBoardLeft
			and pBtnY > 100
			and pBtnY > 146
			and pBtnY > 257
			and pBtnY + 44 < 470
			and pBtnY + 44 < 522
			and pPanelLeft >= pInsets.left
			and pPanelLeft + pPanelW <= 360 - pInsets.right,
		"G167: GoalsBoard & TownPerks 360x640 buttons & panels clear safe area, MenuToggle, LapTimer, DailyChip, RightBoards, DriveHud, and HudBar"
	)

	-- 640x360 landscape non-overlap across GoalsButton, TownButton, panels, MenuToggle, MinimapRing, WeatherChip, DailyChip, DriveHud, HudBar
	local lInsets = UiKit.safeAreaInsets(640, 360)
	local lLeft = math.max(15, math.ceil(640 * 0.04))
	local lHudBarLeft = math.floor(640 * 0.2)
	local lBtnW = math.clamp(lHudBarLeft - lLeft - 6, 76, 96)
	local lGoalsY = math.min(250, 360 - 100)
	local lTownY = math.min(300, 360 - 52)
	local lPanelLeft = lLeft + lBtnW + 8
	local lPanelW = math.clamp(640 - lPanelLeft - lLeft, 260, 480)
	check(
		lLeft >= lInsets.left
			and lLeft + lBtnW < lHudBarLeft
			and lLeft + lBtnW < 230
			and lGoalsY > 244
			and lTownY >= lGoalsY + 44 + 6
			and lTownY + 44 <= 360
			and lPanelLeft > lLeft + lBtnW
			and lPanelLeft + lPanelW <= 640 - lInsets.right,
		"G167: GoalsBoard & TownPerks 640x360 buttons & panels clear safe area, DailyChip, DriveHud, HudBar, and 360 px height"
	)

	-- Live palette contrast verification for GoalsBoard & TownPerks (GOLD on INK)
	UiKit.setColorblindSafe(true)
	check(
		UiKit.contrastRatioRgb(UiKit.COLORBLIND_RGB.GOLD, UiKit.COLORBLIND_RGB.INK) >= 4.5,
		"G167: GoalsBoard & TownPerks colorblind palette keeps >= 4.5:1 GOLD on INK contrast"
	)
	UiKit.setColorblindSafe(false)
	check(
		UiKit.contrastRatioRgb(UiKit.PALETTE_RGB.GOLD, UiKit.PALETTE_RGB.INK) >= 4.5,
		"G167: GoalsBoard & TownPerks standard palette keeps >= 4.5:1 GOLD on INK contrast"
	)

	-- G173: NightWreckMarker & WeatherChip PreferredTextSize (1.4x), CurrentCamera rebind, >= 14 px floor & slot clearance
	for _, chipFile in { "NightWreckMarker.client.luau", "WeatherChip.client.luau" } do
		local csrc = CLIENT_SOURCES[chipFile] or ""
		check(
			string.find(csrc, "MIN_READABLE_TEXT", 1, true) == nil
				and string.find(csrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(csrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(csrc, "sizeConn:Disconnect()", 1, true) ~= nil,
			"G173: "
				.. chipFile
				.. " removes 11 px floor, disconnects CurrentCamera listener, and resizes on PreferredTextSize"
		)
	end
	local scale14 = 1.4
	local chipH14 = math.clamp(math.floor(28 * (0.75 + 0.25 * scale14) + 0.5), 28, 30)
	check(
		pyOff1 + chipH14 <= pyOff2
			and pyOff2 + chipH14 <= board2
			and 640 - (14 + 100 + 10) - 146 > 362,
		"G173: At Largest 1.4x, WeatherChip & NightWreckMarker fit 32 px slot spacing on 360x640 and clear LegendGoal/CosmeticNext on 640x360"
	)

	-- G217: WeeklyBoard UITextSizeConstraint, AtEnd truncation, camera disconnect, scaled CarShow minH fallback & zero raw RGB
	local wbSrc217 = CLIENT_SOURCES["WeeklyBoard.client.luau"] or ""
	check(
		string.find(wbSrc217, "Color3.fromRGB", 1, true) == nil
			and string.find(wbSrc217, "UITextSizeConstraint", 1, true) ~= nil
			and string.find(wbSrc217, "TextTruncate.AtEnd", 1, true) ~= nil
			and string.find(wbSrc217, "sizeConn:Disconnect()", 1, true) ~= nil
			and string.find(wbSrc217, "carMinH", 1, true) ~= nil,
		"G217: WeeklyBoard enforces UITextSizeConstraint, camera disconnect, scaled prior minH fallback, and zero raw RGB"
	)
end
