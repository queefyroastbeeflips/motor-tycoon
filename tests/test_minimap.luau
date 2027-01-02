-- Minimap (LAUNCH_SPECS L5): north-up projection, far things on the rim, at most 30 dots, nearest first.
local load = newServer({}, nil)
local Minimap = load("Minimap")

local x, y, rim = Minimap.place(0, 0, 170)
check(x == 0 and y == 0 and not rim, "the player is the centre")
x, y, rim = Minimap.place(0, 150, 170)
check(
	math.abs(x) < 1e-9 and math.abs(y + 42.5) < 1e-9 and not rim,
	"north is up, half range is half radius"
)
x, y, rim = Minimap.place(150, 0, 170)
check(math.abs(x - 42.5) < 1e-9 and not rim, "east is right")
x, y, rim = Minimap.place(3000, 0, 170)
check(
	rim and math.abs(x - (85 - Minimap.RIM)) < 1e-9 and math.abs(y) < 1e-9,
	"far east sits on the rim"
)
x, y, rim = Minimap.place(-3000, -3000, 120)
check(
	rim and x < 0 and y > 0 and math.abs(math.sqrt(x * x + y * y) - (60 - Minimap.RIM)) < 1e-9,
	"far south-west on the rim"
)

check(math.abs(Minimap.heading(0, 1)) < 1e-9, "facing north is 0")
check(math.abs(Minimap.heading(1, 0) - 90) < 1e-9, "facing east is 90")

local points = {}
for i = 1, 50 do
	table.insert(points, { d = i * 5 })
end
table.insert(points, { d = 1000 })
local near = Minimap.nearest(points, function(p)
	return p.d
end)
check(#near == Minimap.MAX_DOTS, "at most 30 dots")
check(near[1].d == 5 and near[30].d == 150, "nearest first")
local few = Minimap.nearest({ { d = 400 }, { d = 10 } }, function(p)
	return p.d
end)
check(#few == 1 and few[1].d == 10, "out of range dropped")

-- C67: HiddenBarn BarnReady ping & reduced-motion pulse contract
local MapZones = load("MapZones")
check(MapZones.pinPulseScale(0.25, true) == 1, "reduced motion clamps barn pulse scale to 1")
local minPulse, maxPulse = math.huge, -math.huge
for step = 0, 20 do
	local s = MapZones.pinPulseScale(step * 0.1, false)
	minPulse = math.min(minPulse, s)
	maxPulse = math.max(maxPulse, s)
end
check(
	minPulse >= 0.899 and maxPulse <= 1.101 and maxPulse > minPulse,
	"barn pulse animates smoothly within [0.9, 1.1]"
)

local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local src = CLIENT_SOURCES["Minimap.client.luau"]
	check(src ~= nil, "Minimap.client.luau present in CLIENT_UI_SOURCES")
	check(string.find(src, 'marker("Barn"', 1, true) ~= nil, "Minimap creates Barn marker")
	check(string.find(src, "BarnScale", 1, true) ~= nil, "Minimap attaches BarnScale UIScale")
	check(
		string.find(src, 'GetAttribute("BarnReady")', 1, true) ~= nil,
		"Minimap reads player BarnReady attribute"
	)
	check(
		string.find(src, 'FindFirstChild("HiddenBarn")', 1, true) ~= nil,
		"Minimap looks up HiddenBarn in Workspace"
	)
	check(
		string.find(src, 'IsA("Folder")', 1, true) ~= nil,
		"Minimap resolves position for Folder-based HiddenBarn"
	)
	check(
		string.find(src, "MapZones.barnPinPosition", 1, true) ~= nil,
		"Minimap delegates Barn ping gating and resolution to MapZones.barnPinPosition"
	)
	check(
		string.find(src, "MapZones.pinPulseScale(os.clock(), isReducedMotion())", 1, true) ~= nil,
		"Minimap pulses Barn marker respecting isReducedMotion()"
	)
	check(
		string.find(src, 'marker("Rescue_"', 1, true) ~= nil
			and string.find(src, "MapZones.rescuePositions", 1, true) ~= nil,
		"Minimap wires Rescue_ markers via MapZones.rescuePositions"
	)
	check(
		string.find(src, 'FindFirstChild("Winching")', 1, true) ~= nil
			and string.find(src, 'GetAttribute("WinchActive")', 1, true) ~= nil,
		"Minimap reads Workspace.Winching and ReplicatedStorage WinchActive"
	)
	check(
		string.find(src, 'GetPropertyChangedSignal("ViewportSize")', 1, true) ~= nil
			and string.find(src, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil,
		"Minimap watches CurrentCamera and ViewportSize changes"
	)
	check(
		string.find(src, "MapZones.minimapClearance", 1, true) ~= nil
			and string.find(src, "MapZones.clampedMinimapOffset", 1, true) ~= nil,
		"Minimap uses MapZones.minimapClearance and clampedMinimapOffset"
	)
	check(
		string.find(src, "positionPinDistBadge", 1, true) ~= nil
			and string.find(src, "applyMarkerScale", 1, true) ~= nil,
		"Minimap repositions PinDistanceBadge and scales markers on size change"
	)
	check(
		string.find(src, "zoneLabel.TextSize = 10", 1, true) ~= nil,
		"Minimap ZoneLabel uses >= 10 px legible text"
	)
	check(
		string.find(src, "TweenService", 1, true) == nil,
		"Minimap.client.luau does not directly reference TweenService"
	)

	-- G98: Minimap live UiKit.onPaletteChanged sync & Motion.isReduced ping steadiness
	check(
		string.find(src, "Motion.isReduced(player)", 1, true) ~= nil,
		"Minimap.client.luau delegates reduced-motion checks to Motion.isReduced(player)"
	)
	check(
		string.find(src, "RescueScale", 1, true) ~= nil
			and string.find(src, "resetPulseScales", 1, true) ~= nil,
		"Minimap.client.luau attaches RescueScale and snaps Barn/Pin/Rescue pulse scales cleanly"
	)
	check(
		string.find(src, 'GetAttributeChangedSignal("Setting_reducedMotion")', 1, true) ~= nil
			and string.find(src, 'GetPropertyChangedSignal("ReducedMotionEnabled")', 1, true) ~= nil
			and string.find(src, 'ring:GetPropertyChangedSignal("Visible")', 1, true) ~= nil,
		"Minimap.client.luau snaps pulses immediately on Setting_reducedMotion, ReducedMotionEnabled, or hide"
	)
	check(
		string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil
			and string.find(src, "local function applyPalette()", 1, true) ~= nil
			and string.find(src, "applyPalette()", 1, true) ~= nil,
		"Minimap.client.luau subscribes to UiKit.onPaletteChanged and runs applyPalette()"
	)
	check(
		string.find(src, "local P = UiKit.PALETTE", 1, true) == nil
			and string.find(src, "local GOLD = Color3.fromRGB", 1, true) == nil,
		"Minimap.client.luau has no stale load-time palette or GOLD cache"
	)
	for _, tokenExpr in
		{
			"pal.INK",
			"pal.TEXT",
			"pal.GOLD",
			"pal.INFO_TEXT",
			"pal.SUCCESS_TEXT",
			"pal.WARN_TEXT",
		}
	do
		check(
			string.find(src, tokenExpr, 1, true) ~= nil,
			"Minimap.client.luau updates ring/labels/chips/markers with live " .. tokenExpr
		)
	end

	-- G98: MapScreen >= 44 px touch targets, >= 14 px text, contrast, live palette & reduced-motion audit
	local mapSrc = CLIENT_SOURCES["MapScreen.client.luau"]
	check(typeof(mapSrc) == "string" and #mapSrc > 0, "MapScreen.client.luau present for G98 audit")
	if mapSrc then
		-- Interactive button touch targets >= 44 px
		for _, spec in
			{
				{ name = "MapButton normal", pat = "UDim2%.fromOffset%(110,%s*48%)" },
				{ name = "MapButton compact", pat = "UDim2%.fromOffset%(76,%s*44%)" },
				{ name = "Close", pat = "close%.Size%s*=%s*UDim2%.fromOffset%(44,%s*44%)" },
				{
					name = "LegendToggle",
					pat = "legendToggle%.Size%s*=%s*UDim2%.fromOffset%(72,%s*44%)",
				},
				{
					name = "ClearPin",
					pat = "clearPinBtn%.Size%s*=%s*UDim2%.fromOffset%(82,%s*44%)",
				},
				{
					name = "ResetFilters",
					pat = "resetFiltersBtn%.Size%s*=%s*UDim2%.fromOffset%(64,%s*44%)",
				},
				{
					name = "Filter row initial",
					pat = "btn%.Size%s*=%s*UDim2%.fromOffset%(160,%s*44%)",
				},
				{
					name = "Filter row wide",
					pat = "entry%.button%.Size%s*=%s*UDim2%.new%(1,%s*0,%s*0,%s*44%)",
				},
				{
					name = "Filter grid narrow",
					pat = "filterGridLayout%.CellSize%s*=%s*UDim2%.new%(0%.5,%s*%-4,%s*0,%s*44%)",
				},
			}
		do
			check(
				string.match(mapSrc, spec.pat) ~= nil,
				"MapScreen " .. spec.name .. " touch target >= 44 px"
			)
		end

		-- Interactive button & legend text sizes >= 14 px
		for _, tSpec in
			{
				{ name = "MapButton", pat = "button%.TextSize%s*=%s*(%d+)" },
				{ name = "Close", pat = "close%.TextSize%s*=%s*(%d+)" },
				{ name = "LegendToggle", pat = "legendToggle%.TextSize%s*=%s*(%d+)" },
				{ name = "ClearPin", pat = "clearPinBtn%.TextSize%s*=%s*(%d+)" },
				{ name = "ResetFilters", pat = "resetFiltersBtn%.TextSize%s*=%s*(%d+)" },
				{ name = "PinReadout", pat = "pinReadout%.TextSize%s*=%s*(%d+)" },
				{ name = "LegendTitle", pat = "legendHeader%.TextSize%s*=%s*(%d+)" },
				{ name = "MapKeyTitle", pat = "keyHeader%.TextSize%s*=%s*(%d+)" },
				{
					name = "Filter label",
					pat = 'lbl%.Name%s*=%s*"PinLabel".-lbl%.TextSize%s*=%s*(%d+)',
				},
				{ name = "Filter state badge", pat = "stateLbl%.TextSize%s*=%s*(%d+)" },
				{ name = "LastStory row", pat = "storyRow%.TextSize%s*=%s*(%d+)" },
			}
		do
			local szStr = string.match(mapSrc, tSpec.pat)
			local sz = tonumber(szStr)
			check(
				sz ~= nil and sz >= 14,
				string.format("MapScreen %s TextSize (%s) >= 14 px", tSpec.name, tostring(szStr))
			)
		end

		-- Contrast tokens & UIStroke borders on legend filter rows / header chrome
		for _, tokenExpr in
			{
				"pal.TEXT",
				"pal.INFO_TEXT",
				"pal.SUCCESS_TEXT",
				"pal.WARN_TEXT",
				"pal.MUTED",
				"pal.ROW_ACTIVE",
				"pal.CARD",
				"pal.GREEN",
				"pal.TRACK",
			}
		do
			check(
				string.find(mapSrc, tokenExpr, 1, true) ~= nil,
				"MapScreen uses high-contrast live token " .. tokenExpr
			)
		end
		check(
			string.find(mapSrc, "stateStroke", 1, true) ~= nil
				and string.find(mapSrc, "clearPinStroke", 1, true) ~= nil
				and string.find(mapSrc, "resetFiltersStroke", 1, true) ~= nil
				and string.find(mapSrc, "pinReadoutStroke", 1, true) ~= nil,
			"MapScreen adds crisp UIStroke borders across filter pills and map header buttons"
		)

		-- Live UiKit.onPaletteChanged refresh without load-time cache drift
		check(
			string.find(mapSrc, "local P = UiKit.PALETTE", 1, true) == nil,
			"MapScreen removes any stale load-time local P = UiKit.PALETTE cache"
		)
		check(
			string.find(mapSrc, "UiKit.onPaletteChanged", 1, true) ~= nil
				and string.find(mapSrc, "local function applyPalette()", 1, true) ~= nil
				and string.find(mapSrc, "applyPalette()", 1, true) ~= nil,
			"MapScreen subscribes to UiKit.onPaletteChanged and runs applyPalette()"
		)

		-- Reduced-motion ping steadiness across pin/barn/rescue markers
		check(
			string.find(mapSrc, "Motion.isReduced(player)", 1, true) ~= nil
				and string.find(mapSrc, "RescueScale", 1, true) ~= nil
				and string.find(mapSrc, "resetPulseScales", 1, true) ~= nil,
			"MapScreen routes reduced motion through Motion.isReduced(player) and snaps Barn/Pin/Rescue scales"
		)
		check(
			string.find(mapSrc, 'GetAttributeChangedSignal("Setting_reducedMotion")', 1, true)
					~= nil
				and string.find(mapSrc, 'GetPropertyChangedSignal("ReducedMotionEnabled")', 1, true) ~= nil
				and string.find(mapSrc, 'panel:GetPropertyChangedSignal("Visible")', 1, true)
					~= nil,
			"MapScreen stops/snaps pin, barn, and rescue pulse scales on open/close and reduced-motion toggle"
		)
	end
end

-- G98: Pure-helper & runtime checks for Motion.isReduced ping steadiness and UiKit legend contrast / palette sync
do
	local attrs: { [string]: any } = {}
	local mockPlayer: any = {
		GetAttribute = function(_, key: string)
			return attrs[key]
		end,
	}
	local mockGuiService: any = { ReducedMotionEnabled = false }
	local mockLoad = newServer({}, {
		Players = { LocalPlayer = mockPlayer },
		GuiService = mockGuiService,
	})
	local Motion = mockLoad("Motion")
	local Settings = mockLoad("Settings")
	local UiKit = mockLoad("UiKit")
	local reducedKey = Settings.ATTR .. "reducedMotion"

	attrs[reducedKey] = false
	check(Motion.isReduced(mockPlayer) == false, "Motion.isReduced false when setting and OS off")
	local activeMin, activeMax = math.huge, -math.huge
	for i = 0, 15 do
		local sc = MapZones.pinPulseScale(i * 0.1, Motion.isReduced(mockPlayer))
		activeMin = math.min(activeMin, sc)
		activeMax = math.max(activeMax, sc)
	end
	check(activeMax > activeMin, "pin/barn/rescue pulse animates while Motion.isReduced is false")

	-- Live toggle via Setting_reducedMotion freezes every timestamp to scale 1
	attrs[reducedKey] = true
	check(
		Motion.isReduced(mockPlayer) == true,
		"Motion.isReduced flips true on Setting_reducedMotion"
	)
	for i = 0, 15 do
		check(
			MapZones.pinPulseScale(i * 0.1, Motion.isReduced(mockPlayer)) == 1,
			"ping pulse stays steady at 1 when Setting_reducedMotion is enabled"
		)
	end

	-- OS-level ReducedMotionEnabled also holds scale steady at 1
	attrs[reducedKey] = false
	mockGuiService.ReducedMotionEnabled = true
	check(
		Motion.isReduced(mockPlayer) == true
			and MapZones.pinPulseScale(0.37, Motion.isReduced(mockPlayer)) == 1,
		"OS ReducedMotionEnabled freezes ping pulse at 1"
	)

	-- Legend filter contrast pairs meet WCAG AA (>= 4.5:1) in both Standard and Colorblind palettes
	local legendContrastPairs = {
		{ "TEXT", "ROW_ACTIVE" },
		{ "MUTED", "CARD" },
		{ "TEXT", "GREEN" },
		{ "MUTED", "TRACK" },
		{ "TEXT", "AMBER" },
		{ "MUTED", "ROW" },
		{ "GOLD", "INK" },
		{ "INFO_TEXT", "INK" },
		{ "WARN_TEXT", "INK" },
		{ "SUCCESS_TEXT", "INK" },
		{ "ON_GOLD", "GOLD" },
	}
	for _, mode in
		{
			{ label = "STANDARD", rgb = UiKit.PALETTE_RGB },
			{ label = "COLORBLIND", rgb = UiKit.COLORBLIND_RGB },
		}
	do
		for _, pair in legendContrastPairs do
			local ratio = UiKit.contrastRatioRgb(mode.rgb[pair[1]], mode.rgb[pair[2]])
			check(
				ratio >= 4.5,
				string.format(
					"%s legend contrast %s on %s = %.2f >= 4.5",
					mode.label,
					pair[1],
					pair[2],
					ratio
				)
			)
		end
	end

	-- Live UiKit.onPaletteChanged callback toggles palette cleanly
	local cbEvents: { boolean } = {}
	UiKit.onPaletteChanged(function(enabled: boolean)
		table.insert(cbEvents, enabled)
	end)
	UiKit.setColorblindSafe(true)
	check(
		#cbEvents == 1
			and cbEvents[1] == true
			and UiKit.PALETTE.GREEN == UiKit.COLORBLIND_PALETTE.GREEN
			and UiKit.PALETTE.SUCCESS_TEXT == UiKit.COLORBLIND_PALETTE.SUCCESS_TEXT,
		"UiKit.onPaletteChanged notifies listeners and updates GREEN/SUCCESS_TEXT for colorblind mode"
	)
	UiKit.setColorblindSafe(false)
	check(
		#cbEvents == 2
			and cbEvents[2] == false
			and UiKit.PALETTE.GREEN == UiKit.STANDARD_PALETTE.GREEN
			and UiKit.PALETTE.SUCCESS_TEXT == UiKit.STANDARD_PALETTE.SUCCESS_TEXT,
		"UiKit.onPaletteChanged restores standard palette tokens cleanly"
	)
end

-- G121: MapScreen & Minimap 360x640 safe-area layout, header overlap guard, SFX & D-pad NextSelection* focus
if type(CLIENT_SOURCES) == "table" then
	local minimapSrc = CLIENT_SOURCES["Minimap.client.luau"] or ""
	local mapSrc = CLIENT_SOURCES["MapScreen.client.luau"] or ""
	check(
		string.find(minimapSrc, 'UiKit.wireFeedback(ring, "click")', 1, true) ~= nil,
		"Minimap ring wires click audio feedback"
	)
	check(
		string.find(mapSrc, "narrowPortrait", 1, true) ~= nil
			and string.find(mapSrc, "UDim2.new(0, 130, 1, -102)", 1, true) ~= nil,
		"MapScreen places MapButton inside 360x640 narrow portrait safe area clear of right HUD stack"
	)
	check(
		string.find(mapSrc, "updateHeaderMetrics", 1, true) ~= nil
			and string.find(mapSrc, "updateFocusOrder", 1, true) ~= nil
			and string.find(mapSrc, "UiKit.wireFocusOrder(filterButtons", 1, true) ~= nil
			and string.find(mapSrc, "GuiService.SelectedObject = button", 1, true) ~= nil,
		"MapScreen updates header metrics around ClearPin, wires D-pad NextSelection*, and restores MapButton focus"
	)
	check(
		string.find(mapSrc, 'UiKit.wireFeedback(button, "click")', 1, true) ~= nil
			and string.find(mapSrc, 'UiKit.wireFeedback(legendToggle, "click")', 1, true) ~= nil
			and string.find(mapSrc, 'UiKit.wireFeedback(clearPinBtn, "click")', 1, true) ~= nil
			and string.find(mapSrc, 'UiKit.wireFeedback(close, "click")', 1, true) ~= nil,
		"MapScreen header and toggle buttons wire click feedback"
	)
	check(
		string.find(mapSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(mapSrc, "ShopCardHelper.connectScrollIntoView(legendScroll", 1, true) ~= nil
			and string.find(mapSrc, "Size = UDim2.new(1, -60, 1, 0)", 1, true) ~= nil,
		"G149: MapScreen connects PreferredTextSize, scrollIntoView on LegendScroll, and widens PinLabel on 360x640"
	)
	check(
		string.find(minimapSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(minimapSrc, "pinDistBadge", 1, true) ~= nil
			and string.find(minimapSrc, "applyTextScale()", 1, true) ~= nil,
		"G149: Minimap scales ZoneLabel, PinDistanceBadge, and North indicator on PreferredTextSize"
	)
end

-- G85: pure minimap chrome clearance across 100 / 120 / 170 sizes
for _, sizePx in { 100, 120, 170 } do
	local clearance = MapZones.minimapClearance(sizePx)
	check(clearance.size == sizePx, "minimapClearance preserves size " .. sizePx)
	local radius = 7

	-- South-rim marker must stay clear of ZoneBadge
	local sx, sy = MapZones.clampedMinimapOffset(0, sizePx * 0.5 - 7, sizePx, radius, {
		showFrontierDot = true,
	})
	local zb = clearance.zoneBadge
	local hitsZone = math.abs(sx - zb.x) < zb.width * 0.5 + radius
		and math.abs(sy - zb.y) < zb.height * 0.5 + radius
	check(not hitsZone, "south-rim marker cleared away from ZoneBadge at size " .. sizePx)
	check(
		math.sqrt(sx * sx + sy * sy) <= sizePx * 0.5 - 7 + 0.01,
		"adjusted south marker stays inside rim at size " .. sizePx
	)

	-- North-west rim marker must stay clear of FrontierAlertDot when visible
	local rimOffset = math.floor(sizePx * 0.146)
	local fx = -sizePx * 0.5 + rimOffset
	local fy = -sizePx * 0.5 + rimOffset
	local nx, ny = MapZones.clampedMinimapOffset(fx, fy, sizePx, radius, {
		showFrontierDot = true,
	})
	local distFrontier = math.sqrt((nx - fx) * (nx - fx) + (ny - fy) * (ny - fy))
	check(
		distFrontier >= clearance.frontierDot.radius + radius + 1.5,
		"north-west marker avoids FrontierAlertDot at size " .. sizePx
	)

	-- Clear east marker keeps exact offset
	local ex, ey = MapZones.clampedMinimapOffset(sizePx * 0.25, 0, sizePx, radius, {
		showFrontierDot = true,
	})
	check(
		math.abs(ex - sizePx * 0.25) < 1e-6 and math.abs(ey) < 1e-6,
		"unobstructed marker keeps exact position at size " .. sizePx
	)
end

-- G186: HudBar, Minimap, and MapScreen remove MIN_READABLE_TEXT & initPal and subscribe to UiKit.onPaletteChanged
do
	local clientSources = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
		or _G.CLIENT_UI_SOURCES
		or CLIENT_UI_SOURCES
	local allClientSources = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
		or _G.ALL_CLIENT_SOURCES
		or ALL_CLIENT_SOURCES
	if type(clientSources) == "table" and type(allClientSources) == "table" then
		local hudBarSrc = allClientSources["HudBar.luau"] or ""
		local minimapSrc = clientSources["Minimap.client.luau"] or ""
		local mapSrc = clientSources["MapScreen.client.luau"] or ""
		for _, pair in
			{
				{ "HudBar.luau", hudBarSrc },
				{ "Minimap.client.luau", minimapSrc },
				{ "MapScreen.client.luau", mapSrc },
			}
		do
			local fname, src = pair[1], pair[2]
			check(#src > 0, "G186: loaded " .. fname)
			check(
				string.find(src, "MIN_READABLE_TEXT", 1, true) == nil,
				"G186: no MIN_READABLE_TEXT in " .. fname
			)
			check(
				string.find(src, "initPal", 1, true) == nil,
				"G186: no load-time initPal cache in " .. fname
			)
			check(
				string.find(src, "local P = UiKit.PALETTE", 1, true) == nil,
				"G186: no static local P = UiKit.PALETTE in " .. fname
			)
			check(
				string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil,
				"G186: UiKit.onPaletteChanged wired in " .. fname
			)
		end
		check(
			string.find(hudBarSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(mapSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil,
			"G186: HudBar and MapScreen enforce UiKit.MIN_BODY_TEXT"
		)
		check(
			string.find(minimapSrc, "local northPx = math.clamp(UiKit.fontSize(12)", 1, true) ~= nil
				and string.find(minimapSrc, "north.Size = UDim2.fromOffset", 1, true) ~= nil
				and string.find(
						minimapSrc,
						"math.max(clearance.zoneBadge.height, zonePx + 4)",
						1,
						true
					)
					~= nil,
			"G199: Minimap resizes north label and zoneBadge vertically at PreferredTextSize Largest (1.4x)"
		)
	end
end

-- G199: Minimap badge/frontier contrast checks across Standard & Colorblind Safe palettes
local UiKit = load("UiKit")
for _, palSpec in
	{
		{ name = "standard", rgb = UiKit.PALETTE_RGB },
		{ name = "colorblind", rgb = UiKit.COLORBLIND_RGB },
	}
do
	check(
		UiKit.contrastRatioRgb(palSpec.rgb.TEXT, palSpec.rgb.INK) >= 4.5,
		"G199: Minimap zoneBadge TEXT on INK contrast >= 4.5:1 (" .. palSpec.name .. ")"
	)
	check(
		UiKit.contrastRatioRgb(palSpec.rgb.GOLD, palSpec.rgb.INK) >= 4.5,
		"G199: Minimap pinDistBadge & north GOLD on INK contrast >= 4.5:1 (" .. palSpec.name .. ")"
	)
	check(
		UiKit.contrastRatioRgb(palSpec.rgb.INK, MapZones.LOCKED_OVERLAY.borderRgb) >= 4.5,
		"G199: Minimap frontierDot ! INK on borderColor contrast >= 4.5:1 (" .. palSpec.name .. ")"
	)
	check(
		UiKit.contrastRatioRgb(palSpec.rgb.MUTED, palSpec.rgb.INK) >= 4.5,
		"G214: Minimap wreck dot MUTED on INK contrast >= 4.5:1 (" .. palSpec.name .. ")"
	)
end

-- G214: Minimap wildColor & MapScreen raw Color3 cleanup / 1.4x legend scroll headroom
do
	local clientSources = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
		or _G.CLIENT_UI_SOURCES
		or CLIENT_UI_SOURCES
	if type(clientSources) == "table" then
		local minimapSrc = clientSources["Minimap.client.luau"] or ""
		local mapSrc = clientSources["MapScreen.client.luau"] or ""
		check(
			string.find(minimapSrc, "wildColor", 1, true) ~= nil
				and string.find(minimapSrc, "Color3.fromRGB(170, 170, 175)", 1, true) == nil
				and string.find(minimapSrc, "Color3.fromRGB(28, 32, 42)", 1, true) == nil,
			"G214: Minimap replaces raw ring/wreck colors with UiKit tokens and colorblind-safe wildColor()"
		)
		check(
			string.find(mapSrc, "Color3.fromRGB(255, 80, 60)", 1, true) == nil
				and string.find(mapSrc, "Color3.fromRGB(92, 128, 76)", 1, true) == nil
				and string.find(mapSrc, "Color3.fromRGB(200, 204, 212)", 1, true) == nil
				and string.find(mapSrc, "dot.BackgroundColor3 = pal.ERROR", 1, true) ~= nil
				and string.find(
						mapSrc,
						"legendScrollPad.PaddingBottom = UDim.new(0, 12)",
						1,
						true
					)
					~= nil,
			"G214: MapScreen updates YouDot/open-legend/canvas via live palette tokens and adds 12 px legend scroll headroom"
		)
		check(
			string.find(minimapSrc, "Color3.fromRGB", 1, true) == nil
				and string.find(mapSrc, "Color3.fromRGB", 1, true) == nil
				and string.find(mapSrc, "wildCanvasColor()", 1, true) ~= nil
				and string.find(mapSrc, "legendSwatchByKey", 1, true) ~= nil,
			"G225: Minimap and MapScreen eliminate all remaining raw Color3.fromRGB tokens via live palette and legend helpers"
		)
	end
end

-- G225: Minimap wildColor accent contrast (>= 4.5:1 on INK) across Standard & Colorblind Safe palettes
for _, palSpec in
	{
		{ name = "standard", tok = "SUCCESS_TEXT", rgb = UiKit.PALETTE_RGB },
		{ name = "colorblind", tok = "INFO_TEXT", rgb = UiKit.COLORBLIND_RGB },
	}
do
	check(
		UiKit.contrastRatioRgb(palSpec.rgb[palSpec.tok], palSpec.rgb.INK) >= 4.5,
		"G225: Minimap wildColor(" .. palSpec.name .. ") " .. palSpec.tok .. " on INK >= 4.5:1"
	)
end
