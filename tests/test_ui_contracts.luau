-- Offline UI contract tests (G25): checks modal UI contracts (UiKit.fit, UiKit.enforce / 44 px targets,
-- Strings, close path) across every client ScreenGui script plus UiKit layout/enforce runtime guarantees.
local load = newServer({}, nil)
local savedVector2New = (Vector2 :: any).new;
(Vector2 :: any).new = function(x: number?, y: number?): any
	return { X = x or 0, Y = y or 0 }
end
local UiKit = load("UiKit");
(Vector2 :: any).new = savedVector2New
local Strings = load("Strings")
local HudPolish = load("HudPolish")

-- 1. Core UiKit & Strings contract invariants.
check(typeof(UiKit.fit) == "function", "UiKit.fit exported")
check(typeof(UiKit.enforce) == "function", "UiKit.enforce exported")
check(typeof(UiKit.closeOnB) == "function", "UiKit.closeOnB exported")
check(typeof(UiKit.focusOnOpen) == "function", "UiKit.focusOnOpen exported")
check(HudPolish.MIN_TOUCH_TARGET >= 44, "HudPolish minimum touch target >= 44 px")

for key, text in Strings.TEXT do
	check(typeof(text) == "string" and #text > 0, "Strings.TEXT[" .. key .. "] non-empty")
end

-- 2. Static source audit across every src/client/*.client.luau (injected by tools/run_tests.py).
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

-- Modal panels / drawers that open over gameplay MUST use UiKit.fit, >=44 px enforcement, Strings, and close path.
local MODAL_PANELS: { [string]: boolean } = {
	["AuctionUi.client.luau"] = true,
	["ComebackPopup.client.luau"] = true,
	["ReportMenu.client.luau"] = true,
	["ConvoyUi.client.luau"] = true,
	["CrewUi.client.luau"] = true,
	["PassUi.client.luau"] = true,
	["DecorUi.client.luau"] = true,
	["init.client.luau"] = true,
	["JobsUi.client.luau"] = true,
	["MapScreen.client.luau"] = true,
	["PartsUi.client.luau"] = true,
	["PlotAccessUi.client.luau"] = true,
	["RollUi.client.luau"] = true,
	["RouteUi.client.luau"] = true,
	["SettingsUi.client.luau"] = true,
	["SkillsUi.client.luau"] = true,
	["Starter.client.luau"] = true,
	["StatsUi.client.luau"] = true,
	["TradeUi.client.luau"] = true,
	["SeasonPassUi.client.luau"] = true,
	["QuestUi.client.luau"] = true,
	["LegacyUi.client.luau"] = true,
}

-- HUD widgets, bottom bars, notifications, and debug overlays that are NOT centered modals.
local HUD_WIDGETS: { [string]: boolean } = {
	["PassToast.client.luau"] = true,
	["CosmeticNext.client.luau"] = true,
	["LegendGoal.client.luau"] = true,
	["TrialUi.client.luau"] = true,
	["CarShowBoard.client.luau"] = true,
	["HappeningBanner.client.luau"] = true,
	["RegionWelcome.client.luau"] = true,
	["AudioFx.client.luau"] = true,
	["BuildUi.client.luau"] = true,
	["Celebrate.client.luau"] = true,
	["Combo.client.luau"] = true,
	["DailyChip.client.luau"] = true,
	["WeatherChip.client.luau"] = true,
	["NightWreckMarker.client.luau"] = true, -- C179: glowing wreck marker
	["EventResult.client.luau"] = true,
	["WeeklyBoard.client.luau"] = true,
	["TownPerks.client.luau"] = true,
	["GoalsBoard.client.luau"] = true,
	["DriveHud.client.luau"] = true,
	["ExploreHud.client.luau"] = true,
	["Fx.client.luau"] = true,
	["Guide.client.luau"] = true,
	["Headlights.client.luau"] = true,
	["HudDock.client.luau"] = true,
	["LapTimer.client.luau"] = true,
	["Loading.client.luau"] = true,
	["MenuToggle.client.luau"] = true,
	["Minimap.client.luau"] = true,
	["Sprint.client.luau"] = true,
	["TruckHelp.client.luau"] = true,
	["UiAudit.client.luau"] = true,
	["UiSkin.client.luau"] = true,
	["Visuals.client.luau"] = true,
	["WinchUi.client.luau"] = true,
}

-- Interactive HUD widgets that contain tappable buttons must enforce 44 px minimum touch targets.
local ENFORCED_HUD_WIDGETS: { string } = {
	"AudioFx.client.luau",
	"BuildUi.client.luau",
	"GoalsBoard.client.luau",
	"Guide.client.luau",
	"Headlights.client.luau",
	"MapScreen.client.luau",
	"MenuToggle.client.luau",
	"Sprint.client.luau",
	"TownPerks.client.luau",
	"TrialUi.client.luau",
	"WinchUi.client.luau",
}

if type(CLIENT_SOURCES) == "table" then
	local checkedModals = 0
	for filename, source in CLIENT_SOURCES do
		local createsGui = string.find(source, "ScreenGui", 1, true) ~= nil
		if MODAL_PANELS[filename] then
			checkedModals += 1
			check(string.find(source, "UiKit.fit", 1, true) ~= nil, filename .. " uses UiKit.fit")
			check(
				string.find(source, "UiKit.enforce", 1, true) ~= nil,
				filename .. " enforces 44 px targets via UiKit.enforce"
			)
			check(
				string.find(source, "Strings", 1, true) ~= nil,
				filename .. " uses centralized Strings module"
			)
			local hasClose = string.find(source, "UiKit.closeOnB", 1, true) ~= nil
				or string.find(source, "ButtonB", 1, true) ~= nil
				or string.find(source, ".Activated", 1, true) ~= nil
			check(hasClose, filename .. " has a close / dismiss path")
			-- Controller & keyboard navigation contracts (G29): focus group, back key, no ScrollingFrame trap
			local hasFocusNav = string.find(source, "UiKit.focusOnOpen", 1, true) ~= nil
				or string.find(source, "SelectionGroup", 1, true) ~= nil
			check(hasFocusNav, filename .. " configures SelectionGroup / UiKit.focusOnOpen")
			local hasBackKey = string.find(source, "UiKit.closeOnB", 1, true) ~= nil
				or string.find(source, "ButtonB", 1, true) ~= nil
			check(hasBackKey, filename .. " binds ButtonB / Escape back action")
			if string.find(source, "ScrollingFrame", 1, true) ~= nil then
				local noScrollTrap = string.find(source, "Selectable = false", 1, true) ~= nil
					or string.find(source, "UiKit.focusOnOpen", 1, true) ~= nil
				check(noScrollTrap, filename .. " disables ScrollingFrame focus trap")
			end
		elseif createsGui then
			check(
				HUD_WIDGETS[filename] == true,
				"unclassified ScreenGui file in src/client/: "
					.. filename
					.. " (register in MODAL_PANELS or HUD_WIDGETS)"
			)
		end
	end
	check(checkedModals == 22, "all 22 modal panels checked (" .. tostring(checkedModals) .. ")")

	for _, hudFile in ENFORCED_HUD_WIDGETS do
		local src = CLIENT_SOURCES[hudFile]
		check(src ~= nil, "missing HUD widget file: " .. hudFile)
		check(
			string.find(src, "UiKit.enforce", 1, true) ~= nil,
			hudFile .. " enforces 44 px touch targets via UiKit.enforce"
		)
	end

	local initSrc = CLIENT_SOURCES["init.client.luau"]
	check(
		initSrc ~= nil and string.find(initSrc, "GarageInspect", 1, true) ~= nil,
		"init.client.luau mounts GarageInspect"
	)
end

-- 3. GarageInspect module contract checks (G26).
local GarageInspect = load("GarageInspect")
local Vehicles = load("Vehicles")
local Parts = load("Parts")
local IconSheet = load("IconSheet")

check(typeof(GarageInspect.mount) == "function", "GarageInspect.mount exported")
check(typeof(GarageInspect.statsFor) == "function", "GarageInspect.statsFor exported")
check(typeof(GarageInspect.buildDetail) == "function", "GarageInspect.buildDetail exported")
check(typeof(GarageInspect.iconForVehicle) == "function", "GarageInspect.iconForVehicle exported")
check(typeof(GarageInspect.iconForPart) == "function", "GarageInspect.iconForPart exported")
check(typeof(GarageInspect.towRatingFor) == "function", "GarageInspect.towRatingFor exported")
check(typeof(GarageInspect.sanitizeName) == "function", "GarageInspect.sanitizeName exported")
check(GarageInspect.MIN_TOUCH_TARGET >= 44, "GarageInspect touch target >= 44 px")

local garageEmpty = GarageInspect.buildDetail(Vehicles, nil, nil)
check(
	garageEmpty.status == "empty"
		and garageEmpty.emptyMessage == "Spawn or select a truck to inspect",
	"GarageInspect empty state contract"
)

local garageError = GarageInspect.buildDetail(nil, "StarterPickup", nil)
check(
	garageError.status == "error"
		and garageError.errorMessage == "Vehicle data unavailable \u{2014} retry",
	"GarageInspect error state contract"
)

local garageReady = GarageInspect.buildDetail(Vehicles, "StarterPickup", nil)
check(
	garageReady.status == "ready"
		and garageReady.topSpeed == Vehicles.StarterPickup.topSpeed
		and garageReady.maxCargoWeight == Vehicles.StarterPickup.maxCargoWeight
		and IconSheet.TILES[garageReady.iconKey] ~= nil,
	"GarageInspect ready detail contract uses Config/Vehicles and IconSheet"
)

for _, slot in Parts.SLOTS do
	check(
		IconSheet.TILES[GarageInspect.iconForPart(slot)] ~= nil,
		"GarageInspect part icon tile exists for " .. slot
	)
end

-- 4. Controller & keyboard navigation contracts (G29).
check(typeof(UiKit.wireFocusOrder) == "function", "UiKit.wireFocusOrder exported")
local btnA, btnB, btnC = {} :: any, {} :: any, {} :: any
UiKit.wireFocusOrder({ btnA :: GuiObject, btnB :: GuiObject, btnC :: GuiObject }, 1, false)
check(
	btnA.NextSelectionDown == btnB and btnB.NextSelectionUp == btnA,
	"linear focus order links A <-> B"
)
check(
	btnB.NextSelectionDown == btnC and btnC.NextSelectionDown == nil,
	"non-wrapping focus ends cleanly at C"
)

UiKit.wireFocusOrder({ btnA :: GuiObject, btnB :: GuiObject, btnC :: GuiObject }, 1, true)
check(
	btnC.NextSelectionDown == btnA and btnA.NextSelectionUp == btnC,
	"wrapping focus loops C <-> A"
)

local uiKitSrc = CLIENT_SOURCES["init.client.luau"]
check(
	uiKitSrc ~= nil and string.find(uiKitSrc, "Enum.KeyCode.Escape", 1, true) ~= nil,
	"init.client.luau binds Escape alongside ButtonB for modal back navigation"
)

-- 5. Panel button size & audit contract (44 px + zero scroll traps) across every RunUiAudit UI file (G36, G124).
local RUN_UI_AUDIT_BUTTON_FILES: { string } = {
	"AuctionUi.client.luau",
	"AudioFx.client.luau",
	"BuildUi.client.luau",
	"ComebackPopup.client.luau",
	"ConvoyUi.client.luau",
	"CrewUi.client.luau",
	"DecorUi.client.luau",
	"GoalsBoard.client.luau",
	"Guide.client.luau",
	"Headlights.client.luau",
	"init.client.luau",
	"JobsUi.client.luau",
	"LegacyUi.client.luau",
	"LegendGoal.client.luau",
	"MapScreen.client.luau",
	"MenuToggle.client.luau",
	"PartsUi.client.luau",
	"PassUi.client.luau",
	"PlotAccessUi.client.luau",
	"QuestUi.client.luau",
	"ReportMenu.client.luau",
	"RollUi.client.luau",
	"RouteUi.client.luau",
	"SeasonPassUi.client.luau",
	"SettingsUi.client.luau",
	"SkillsUi.client.luau",
	"Sprint.client.luau",
	"Starter.client.luau",
	"StatsUi.client.luau",
	"TownPerks.client.luau",
	"TradeUi.client.luau",
	"TrialUi.client.luau",
	"TruckHelp.client.luau",
	"WinchUi.client.luau",
}

local RUN_UI_AUDIT_HUD_DISPLAY: { string } = {
	"CarShowBoard.client.luau",
	"Celebrate.client.luau",
	"Combo.client.luau",
	"CosmeticNext.client.luau",
	"DailyChip.client.luau",
	"DriveHud.client.luau",
	"EventResult.client.luau",
	"ExploreHud.client.luau",
	"HappeningBanner.client.luau",
	"LapTimer.client.luau",
	"Loading.client.luau",
	"Minimap.client.luau",
	"NightWreckMarker.client.luau",
	"PassToast.client.luau",
	"RegionWelcome.client.luau",
	"WeatherChip.client.luau",
	"WeeklyBoard.client.luau",
}

local function checkStaticButtonSizes(filename: string, source: string)
	local lines = string.split(source, "\n")
	for idx, lineText in lines do
		local isBtn = string.find(lineText, 'Instance.new("TextButton"', 1, true) ~= nil
			or string.find(lineText, 'Instance.new("ImageButton"', 1, true) ~= nil
			or string.find(lineText, "makeButton(", 1, true) ~= nil
		if isBtn then
			local windowParts: { string } = {}
			for j = idx, math.min(#lines, idx + 8) do
				table.insert(windowParts, lines[j])
			end
			local block = table.concat(windowParts, "\n")
			local wStr, hStr =
				string.match(block, "Size%s*=%s*UDim2%.fromOffset%(%s*(%d+)%s*,%s*(%d+)%s*%)")
			if wStr and hStr then
				local w, h = tonumber(wStr) :: number, tonumber(hStr) :: number
				check(
					w >= 44 and h >= 44,
					string.format("%s:%d button literal size %dx%d < 44 px", filename, idx, w, h)
				)
			end
		end
	end
end

if type(CLIENT_SOURCES) == "table" then
	local auditSet: { [string]: boolean } = {}
	for _, f in RUN_UI_AUDIT_BUTTON_FILES do
		auditSet[f] = true
		local src = CLIENT_SOURCES[f]
		check(src ~= nil, "RunUiAudit file present: " .. f)
		check(
			string.find(src, "UiKit.enforce", 1, true) ~= nil,
			f .. " invokes UiKit.enforce for 44 px touch targets"
		)
		checkStaticButtonSizes(f, src)
	end
	for modalName in MODAL_PANELS do
		check(auditSet[modalName] == true, "G124 UiAudit mirror covers modal panel: " .. modalName)
	end
	for _, hudName in ENFORCED_HUD_WIDGETS do
		check(
			auditSet[hudName] == true,
			"G124 UiAudit mirror covers enforced HUD widget: " .. hudName
		)
	end
	for _, f in RUN_UI_AUDIT_HUD_DISPLAY do
		local dSrc = CLIENT_SOURCES[f]
		check(dSrc ~= nil, "RunUiAudit display HUD present: " .. f)
		if dSrc then
			checkStaticButtonSizes(f, dSrc)
		end
	end
	local uiAuditSrc = CLIENT_SOURCES["UiAudit.client.luau"] or ""
	check(
		string.find(uiAuditSrc, "[UiAudit] small", 1, true) ~= nil
			and string.find(uiAuditSrc, "[UiAudit] scroll_trap", 1, true) ~= nil,
		"UiAudit.client.luau reports both undersized buttons (<44 px) and ScrollingFrame traps"
	)
end

-- Runtime mock check: UiKit.enforce clamps any button below 44 px up to >= 44 px.
local function mockUDim2(xs: number, xo: number, ys: number, yo: number): any
	return { X = { Scale = xs, Offset = xo }, Y = { Scale = ys, Offset = yo } }
end
local savedUDim2New = (UDim2 :: any).new;
(UDim2 :: any).new = mockUDim2
local mockBtn: any = {
	Size = mockUDim2(0, 24, 0, 28),
	IsA = function(_, cls: string)
		return cls == "GuiButton"
	end,
}
local mockGui: any = {
	GetDescendants = function()
		return { mockBtn }
	end,
	DescendantAdded = { Connect = function() end },
}
UiKit.enforce(mockGui);
(UDim2 :: any).new = savedUDim2New
check(
	mockBtn.Size.X.Offset >= 44 and mockBtn.Size.Y.Offset >= 44,
	"UiKit.enforce grows undersized buttons to >= 44x44 px"
)

-- 6. Loading, 4-second timeout retry, and empty-state contracts across Auction, Trade, Roll, Jobs, and Stats (G40).
check(Strings.t("LOADING") == "Loading...", "Strings.t('LOADING') resolves to 'Loading...'")
check(Strings.t("RETRY") == "Retry", "Strings.t('RETRY') resolves to 'Retry'")

for _, key in
	{
		"AUCTION_LOAD_ERROR",
		"AUCTION_TIMEOUT_ERROR",
		"TRADE_INCOMPLETE",
		"TRADE_LOAD_ERROR",
		"ROLL_LOAD_ERROR",
		"ROLL_TIMEOUT",
		"ROLL_EMPTY",
		"JOBS_LOAD_ERROR",
		"STATS_LOAD_ERROR",
		"STATS_LOADING_LIST",
		"STATS_EMPTY",
	}
do
	local resolved = Strings.TEXT[key]
	check(
		typeof(resolved) == "string" and #resolved > 0 and Strings.t(key) == resolved,
		"Strings.TEXT[" .. key .. "] resolves non-empty"
	)
end

if type(CLIENT_SOURCES) == "table" then
	local statePanels: {
		{
			file: string,
			loadingMarkers: { string },
			timeoutPattern: string,
			retryMarkers: { string },
			emptyMarkers: { string },
		}
	} =
		{
			{
				file = "AuctionUi.client.luau",
				loadingMarkers = { 'Strings.t("LOADING")' },
				timeoutPattern = "task%.delay%(4",
				retryMarkers = { 'Strings.t("RETRY")' },
				emptyMarkers = { "TradeAuctionHelper.emptyStateText" },
			},
			{
				file = "TradeUi.client.luau",
				loadingMarkers = { 'Strings.t("LOADING")' },
				timeoutPattern = "task%.delay%(4",
				retryMarkers = { 'Strings.t("RETRY")' },
				emptyMarkers = { "TradeAuctionHelper.emptyStateText" },
			},
			{
				file = "RollUi.client.luau",
				loadingMarkers = { 'Strings.t("LOADING")' },
				timeoutPattern = "task%.delay%(4",
				retryMarkers = { 'Strings.t("RETRY")' },
				emptyMarkers = { 'Strings.t("ROLL_EMPTY")' },
			},
			{
				file = "JobsUi.client.luau",
				loadingMarkers = { '"LOADING"', '"Loading' },
				timeoutPattern = "task%.delay%(",
				retryMarkers = { '"RETRY"' },
				emptyMarkers = { 'Strings.t("JOBS_EMPTY")', '"No daily jobs available right now."' },
			},
			{
				file = "StatsUi.client.luau",
				loadingMarkers = { 'Strings.t("LOADING")' },
				timeoutPattern = "task%.delay%(4",
				retryMarkers = { 'Strings.t("RETRY")' },
				emptyMarkers = { 'Strings.t("STATS_EMPTY")', 'BadgeHelper.emptyState("empty")' },
			},
		}

	local function hasAny(source: string, markers: { string }): boolean
		for _, marker in markers do
			if string.find(source, marker, 1, true) ~= nil then
				return true
			end
		end
		return false
	end

	for _, spec in statePanels do
		local src = CLIENT_SOURCES[spec.file]
		check(src ~= nil, spec.file .. " present for G40 state audit")
		if src then
			check(hasAny(src, spec.loadingMarkers), spec.file .. " renders loading state on open")
			check(
				string.find(src, spec.timeoutPattern) ~= nil,
				spec.file .. " sets 4s timeout via task.delay"
			)
			check(hasAny(src, spec.retryMarkers), spec.file .. " renders Retry action on timeout")
			check(hasAny(src, spec.emptyMarkers), spec.file .. " renders explicit empty-state copy")
		end
	end
end

-- 7. Tablet and phone layout contracts: safe-area + min text size 14 px across every modal panel (G49).
check(UiKit.MIN_BODY_TEXT == 14, "UiKit.MIN_BODY_TEXT == 14")
check(UiKit.TYPE_SCALE.BODY >= 14, "UiKit.TYPE_SCALE.BODY >= 14")
check(UiKit.TYPE_SCALE.HEADING >= 14, "UiKit.TYPE_SCALE.HEADING >= 14")
check(UiKit.TYPE_SCALE.TITLE >= 14, "UiKit.TYPE_SCALE.TITLE >= 14")
check(typeof(UiKit.safeAreaInsets) == "function", "UiKit.safeAreaInsets exported")
check(typeof(UiKit.fitRect) == "function", "UiKit.fitRect exported")
check(typeof(UiKit.enforceMinBodyText) == "function", "UiKit.enforceMinBodyText exported")
check(UiKit.enforceMinBodyText(nil) == 14, "enforceMinBodyText(nil) returns 14")
check(UiKit.enforceMinBodyText(11) == 14, "enforceMinBodyText(11) clamps to 14")
check(UiKit.enforceMinBodyText(16) == 16, "enforceMinBodyText(16) preserves 16")

local EXPECTED_VIEWPORTS: { { key: string, w: number, h: number } } = {
	{ key = "PHONE_PORTRAIT", w = 360, h = 640 },
	{ key = "PHONE_LANDSCAPE", w = 640, h = 360 },
	{ key = "TABLET_PORTRAIT", w = 768, h = 1024 },
	{ key = "TABLET_LANDSCAPE", w = 1024, h = 768 },
	{ key = "DESKTOP", w = 1920, h = 1080 },
}

check(typeof(UiKit.VIEWPORTS) == "table", "UiKit.VIEWPORTS exported")
for _, vpSpec in EXPECTED_VIEWPORTS do
	local vp = UiKit.VIEWPORTS[vpSpec.key]
	check(
		vp ~= nil and vp.X == vpSpec.w and vp.Y == vpSpec.h,
		string.format("UiKit.VIEWPORTS.%s == %dx%d", vpSpec.key, vpSpec.w, vpSpec.h)
	)
	local insets = UiKit.safeAreaInsets(vpSpec.w, vpSpec.h)
	check(
		insets.top > 0 and insets.bottom > 0 and insets.left > 0 and insets.right > 0,
		string.format("UiKit.safeAreaInsets(%dx%d) positive on all edges", vpSpec.w, vpSpec.h)
	)
end

local clippedRect = UiKit.fitRect(200, 240, 480, 420)
check(clippedRect.fitsSafeArea == false, "UiKit.fitRect detects clipping on undersized viewport")

if type(CLIENT_SOURCES) == "table" then
	local ConvoyHelper = load("ConvoyHelper")
	local LoadingHelper = load("LoadingHelper")

	local function resolveModalFitSizes(
		filename: string,
		source: string,
		vpW: number,
		vpH: number
	): { { w: number, h: number } }
		local sizes: { { w: number, h: number } } = {}
		for wStr, hStr in string.gmatch(source, "UiKit%.fit%([^,]+,%s*(%d+)%s*,%s*(%d+)%s*%)") do
			local w, h = tonumber(wStr), tonumber(hStr)
			if w and h then
				table.insert(sizes, { w = w, h = h })
			end
		end
		if string.find(source, "UiKit.fit(panel, max.X, max.Y)", 1, true) ~= nil then
			for wStr, hStr in string.gmatch(source, "Vector2%.new%(%s*(%d+)%s*,%s*(%d+)%s*%)") do
				local w, h = tonumber(wStr), tonumber(hStr)
				if w and h and w >= 260 and h >= 220 then
					table.insert(sizes, { w = w, h = h })
				end
			end
		end
		if filename == "ConvoyUi.client.luau" then
			check(
				string.find(source, "ConvoyHelper.PANEL_MAX_W", 1, true) ~= nil,
				"ConvoyUi uses ConvoyHelper.PANEL_MAX_W"
			)
			table.insert(sizes, { w = ConvoyHelper.PANEL_MAX_W, h = ConvoyHelper.PANEL_MAX_H })
		elseif filename == "Starter.client.luau" then
			check(
				string.find(source, "LoadingHelper.welcomeLayout", 1, true) ~= nil,
				"Starter uses LoadingHelper.welcomeLayout"
			)
			local layout = LoadingHelper.welcomeLayout(vpW, vpH, 1)
			table.insert(sizes, { w = layout.maxW, h = layout.maxH })
		elseif filename == "MapScreen.client.luau" then
			local legendStr = string.match(source, "local LEGEND_WIDTH%s*=%s*(%d+)")
			local legendW = if legendStr then tonumber(legendStr) :: number else 200
			local maxHeight = if vpH < 500
				then vpH - 132
				elseif vpW < 1530 then vpH - 222
				else math.floor(vpH * 0.8) - 24
			local mapSize = math.clamp(math.floor(math.min(vpW * 0.92 - 24, maxHeight)), 200, 560)
			table.insert(sizes, { w = mapSize + legendW + 24, h = mapSize + 24 })
		end
		return sizes
	end

	local function hasPrimaryMin14Text(filename: string, source: string): (boolean, string)
		if
			string.find(source, "UiKit.TYPE_SCALE.BODY", 1, true) ~= nil
			or string.find(source, "UiKit.TYPE_SCALE.HEADING", 1, true) ~= nil
			or string.find(source, "UiKit.TYPE_SCALE.TITLE", 1, true) ~= nil
			or string.find(source, "UiKit.enforceMinBodyText", 1, true) ~= nil
		then
			return true, "uses UiKit.TYPE_SCALE / enforceMinBodyText"
		end

		for numStr in string.gmatch(source, "UiKit%.fontSize%(%s*(%d+)%s*%)") do
			local n = tonumber(numStr)
			if n and n >= 14 then
				return true, "uses UiKit.fontSize(" .. numStr .. ")"
			end
		end
		for numStr in string.gmatch(source, "scaledSize%(%s*(%d+)%s*%)") do
			local n = tonumber(numStr)
			if n and n >= 14 then
				return true, "uses scaledSize(" .. numStr .. ")"
			end
		end
		for numStr in string.gmatch(source, "constrainText%([^,]+,%s*(%d+)") do
			local n = tonumber(numStr)
			if n and n >= 14 then
				return true, "uses constrainText >= " .. numStr
			end
		end
		for numStr in string.gmatch(source, "MaxTextSize%s*=%s*(%d+)") do
			local n = tonumber(numStr)
			if n and n >= 14 then
				return true, "uses MaxTextSize = " .. numStr
			end
		end
		for numStr in string.gmatch(source, "TextSize%s*=%s*(%d+)") do
			local n = tonumber(numStr)
			if n and n >= 14 then
				return true, "uses TextSize = " .. numStr
			end
		end

		-- Pure TextScaled = true modals (e.g. DecorUi, PlotAccessUi) without any < 14 px text cap.
		if string.find(source, "TextScaled = true", 1, true) ~= nil then
			local hasLowCap = false
			for numStr in string.gmatch(source, "MaxTextSize%s*=%s*(%d+)") do
				local n = tonumber(numStr)
				if n and n < 14 then
					hasLowCap = true
				end
			end
			if not hasLowCap then
				return true, "uses uncapped TextScaled = true"
			end
		end

		return false, filename .. " missing >= 14 px primary body/heading/button text target"
	end

	local PRIMARY_BUTTON_TEXTSIZE_RE = {
		"button%.TextSize%s*=%s*(%d+)",
		"close%.TextSize%s*=%s*(%d+)",
		"retry%.TextSize%s*=%s*(%d+)",
		"go%.TextSize%s*=%s*(%d+)",
		"made%.TextSize%s*=%s*(%d+)",
		"btn%.TextSize%s*=%s*(%d+)",
	}

	local modalNames: { string } = {}
	for filename in MODAL_PANELS do
		table.insert(modalNames, filename)
	end
	table.sort(modalNames)

	for _, filename in modalNames do
		local source = CLIENT_SOURCES[filename]
		check(source ~= nil, filename .. " present for G49 layout contract")
		if source then
			for _, vpSpec in EXPECTED_VIEWPORTS do
				local fitSpecs = resolveModalFitSizes(filename, source, vpSpec.w, vpSpec.h)
				check(
					#fitSpecs >= 1,
					string.format(
						"%s exposes at least one UiKit.fit size at %s",
						filename,
						vpSpec.key
					)
				)
				local insets = UiKit.safeAreaInsets(vpSpec.w, vpSpec.h)
				for idx, spec in fitSpecs do
					local rect = UiKit.fitRect(vpSpec.w, vpSpec.h, spec.w, spec.h)
					check(
						rect.fitsSafeArea == true,
						string.format(
							"%s fit#%d (%dx%d) fits safe area on %s (%dx%d)",
							filename,
							idx,
							spec.w,
							spec.h,
							vpSpec.key,
							vpSpec.w,
							vpSpec.h
						)
					)
					check(
						rect.left >= 0
							and rect.right <= vpSpec.w
							and rect.top >= 0
							and rect.bottom <= vpSpec.h - insets.bottom + 1e-6,
						string.format(
							"%s fit#%d non-clipping bounds on %s (L=%.1f T=%.1f R=%.1f B=%.1f)",
							filename,
							idx,
							vpSpec.key,
							rect.left,
							rect.top,
							rect.right,
							rect.bottom
						)
					)
					check(
						rect.width >= 260 and rect.height >= 220,
						string.format(
							"%s fit#%d meets minimum 260x220 size on %s",
							filename,
							idx,
							vpSpec.key
						)
					)
				end
			end

			local okText, reason = hasPrimaryMin14Text(filename, source)
			check(okText, filename .. " primary text >= 14 px (" .. reason .. ")")
			for _, pat in PRIMARY_BUTTON_TEXTSIZE_RE do
				for numStr in string.gmatch(source, pat) do
					local n = tonumber(numStr)
					if n then
						check(
							n >= 14,
							string.format(
								"%s primary button literal TextSize %d >= 14",
								filename,
								n
							)
						)
					end
				end
			end
		end
	end
end

-- 4. Client remote contract integrity across every src/client/*.client.luau (Studio QA response).
if type(CLIENT_SOURCES) == "table" then
	local Remotes = load("Remotes")
	local declaredRemotes: { [string]: boolean } = {}
	for _, rName in Remotes.NAMES do
		declaredRemotes[rName] = true
	end
	for filename, source in CLIENT_SOURCES do
		for remoteName in string.gmatch(source, 'Remotes%.get%(%s*"([^"]+)"%s*%)') do
			check(
				declaredRemotes[remoteName] == true,
				filename .. " uses declared remote in Remotes.NAMES: " .. remoteName
			)
		end
	end
	local seasonSrc = CLIENT_SOURCES["SeasonPassUi.client.luau"] or ""
	local crewSrc = CLIENT_SOURCES["CrewUi.client.luau"] or ""
	check(
		string.find(seasonSrc, 'Remotes.get("PassAction")', 1, true) ~= nil,
		"SeasonPassUi fires documented PassAction remote"
	)
	check(
		string.find(crewSrc, 'Remotes.get("CrewAction")', 1, true) ~= nil,
		"CrewUi fires documented CrewAction remote"
	)
	for _, phantom in { "ClaimSeasonReward", "ClaimQuestReward", "HireCrewMember", "UpgradeSkill" } do
		for filename, source in CLIENT_SOURCES do
			check(
				string.find(source, phantom, 1, true) == nil,
				filename .. " never references phantom remote " .. phantom
			)
		end
	end

	-- 8. Mobile HUD Season 1 quick-access contracts in MenuToggle (G74).
	local menuSrc = CLIENT_SOURCES["MenuToggle.client.luau"]
	check(menuSrc ~= nil, "MenuToggle.client.luau present for G74 Season 1 quick-access audit")
	if menuSrc then
		check(string.find(menuSrc, "Strings", 1, true) ~= nil, "MenuToggle uses Strings")
		check(
			string.find(menuSrc, "UiKit.enforce", 1, true) ~= nil,
			"MenuToggle uses UiKit.enforce"
		)
		check(
			string.find(menuSrc, "AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil,
			"MenuToggle sets MenuGrid AutomaticSize = Y for dynamic Season 1 rows"
		)
		local cellWStr, cellHStr =
			string.match(menuSrc, "CellSize%s*=%s*UDim2%.fromOffset%(%s*(%d+)%s*,%s*(%d+)%s*%)")
		local cellW, cellH = tonumber(cellWStr), tonumber(cellHStr)
		check(
			cellW ~= nil and cellH ~= nil and cellW >= 44 and cellH >= 44,
			"MenuToggle UIGridLayout CellSize >= 44 px"
		)
		check(
			string.find(menuSrc, "TextWrapped = true", 1, true) ~= nil
				and string.find(menuSrc, "UITextSizeConstraint", 1, true) ~= nil,
			"MenuToggle wraps and constrains Season 1 tile labels"
		)
		for _, spec in
			{
				{
					gui = "SeasonPassUi",
					ev = "ToggleSeasonPass",
					key = "PASS_TITLE",
					attr = "PassOn",
				},
				{ gui = "CrewUi", ev = "ToggleCrew", key = "CREW_TITLE", attr = "CrewOn" },
				{ gui = "QuestUi", ev = "ToggleQuests", key = "QUEST_TITLE", attr = "QuestOn" },
				{
					gui = "SkillsUi",
					ev = "ToggleSkills",
					key = "SKILLS_TITLE",
					attr = "SkillCount_",
				},
				{
					gui = "LegacyUi",
					ev = "ToggleLegacy",
					key = "LEGACY_TITLE",
					attr = "LegacyStars",
				},
			}
		do
			check(
				string.find(menuSrc, spec.gui, 1, true) ~= nil
					and string.find(menuSrc, spec.ev, 1, true) ~= nil,
				"MenuToggle wires Season 1 tile to " .. spec.gui .. "." .. spec.ev
			)
			check(
				string.find(menuSrc, spec.key, 1, true) ~= nil,
				"MenuToggle uses Strings key " .. spec.key
			)
			check(
				string.find(menuSrc, spec.attr, 1, true) ~= nil,
				"MenuToggle gates Season 1 tile by " .. spec.attr
			)
		end
	end

	-- 9. Season 1 StatsUi quick-open focus chain & HUD popup B-close bindings (G82).
	local statsSrc = CLIENT_SOURCES["StatsUi.client.luau"] or ""
	check(
		string.find(statsSrc, "skillsQuickBtn.NextSelectionDown", 1, true) ~= nil
			and string.find(statsSrc, "legacyQuickBtn.NextSelectionUp", 1, true) ~= nil,
		"StatsUi wires D-pad NextSelection links across Season 1 quick-open buttons"
	)
	for _, hudCloseName in { "TownPerks.client.luau", "GoalsBoard.client.luau" } do
		local hudSrc = CLIENT_SOURCES[hudCloseName] or ""
		check(
			string.find(hudSrc, "UiKit.closeOnB(panel)", 1, true) ~= nil,
			hudCloseName .. " binds ButtonB dismiss on HUD popup panel"
		)
	end

	-- 10. Season 1 mobile layout & touch-target contracts (G90).
	local function checkNoSub14Text(filename: string, src: string)
		for numStr in string.gmatch(src, "%.TextSize%s*=%s*(%d+)") do
			local n = tonumber(numStr)
			if n then
				check(n >= 14, string.format("%s .TextSize %d >= 14", filename, n))
			end
		end
		for numStr in string.gmatch(src, "MaxTextSize%s*=%s*(%d+)") do
			local n = tonumber(numStr)
			if n then
				check(n >= 14, string.format("%s MaxTextSize %d >= 14", filename, n))
			end
		end
		for numStr in string.gmatch(src, "label%(%s*[^,]+,%s*%d+%s*,%s*%d+%s*,%s*(%d+)%s*,") do
			local n = tonumber(numStr)
			if n then
				check(n >= 14, string.format("%s label(..., %d) >= 14", filename, n))
			end
		end
		for numStr in string.gmatch(src, "label%(%s*%d+%s*,%s*%d+%s*,%s*(%d+)%s*,") do
			local n = tonumber(numStr)
			if n then
				check(n >= 14, string.format("%s label(..., %d) >= 14", filename, n))
			end
		end
	end

	local seasonPassSrc = CLIENT_SOURCES["SeasonPassUi.client.luau"]
	local questSrc = CLIENT_SOURCES["QuestUi.client.luau"]
	local crewUiSrc = CLIENT_SOURCES["CrewUi.client.luau"]
	check(seasonPassSrc ~= nil, "SeasonPassUi.client.luau present for G90")
	check(questSrc ~= nil, "QuestUi.client.luau present for G90")
	check(crewUiSrc ~= nil, "CrewUi.client.luau present for G90")

	if seasonPassSrc then
		checkNoSub14Text("SeasonPassUi.client.luau", seasonPassSrc)
		check(
			string.find(seasonPassSrc, "title.Size = UDim2.new(1, -72, 0, 28)", 1, true) ~= nil,
			"SeasonPassUi title clears 44x44 close button"
		)
		check(
			string.find(seasonPassSrc, "levelText.Size = UDim2.new(1, -72, 0, 22)", 1, true) ~= nil,
			"SeasonPassUi levelText clears 44x44 close button"
		)
		local rowHStr = string.match(
			seasonPassSrc,
			"item%.Size%s*=%s*UDim2%.new%(%s*1%s*,%s*%-8%s*,%s*0%s*,%s*(%d+)%s*%)"
		)
		local rowH = tonumber(rowHStr)
		check(
			rowH ~= nil and rowH >= 44 and rowH >= 54,
			"SeasonPassUi reward row height >= 54 px (>= 44 px touch target)"
		)
		check(
			string.find(seasonPassSrc, "b.TextScaled = true", 1, true) ~= nil
				and string.find(seasonPassSrc, "b.TextWrapped = true", 1, true) ~= nil
				and string.find(seasonPassSrc, "UITextSizeConstraint", 1, true) ~= nil
				and string.find(seasonPassSrc, "UIPadding", 1, true) ~= nil,
			"SeasonPassUi reward cells wrap with UITextSizeConstraint and UIPadding"
		)
	end

	if questSrc then
		checkNoSub14Text("QuestUi.client.luau", questSrc)
		check(
			string.find(questSrc, "title.Size = UDim2.new(1, -72, 0, 28)", 1, true) ~= nil,
			"QuestUi title clears 44x44 close button"
		)
		check(
			string.find(questSrc, "hud.Size = UDim2.fromOffset(360", 1, true) == nil
				and string.find(questSrc, "hud.Size = UDim2.new(0.92, 0, 0, 24)", 1, true) ~= nil
				and string.find(questSrc, "hud.AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil
				and string.find(questSrc, "hud.TextWrapped = true", 1, true) ~= nil
				and string.find(questSrc, "MaxSize = Vector2.new(420, 48)", 1, true) ~= nil,
			"QuestUi HUD line is scale-constrained on 360px phones with AutomaticSize.Y"
		)
		check(
			string.find(questSrc, "track.Size = UDim2.new(1, -24, 0, 44)", 1, true) ~= nil
				and string.find(questSrc, "track.TextWrapped = true", 1, true) ~= nil
				and string.find(questSrc, "UITextSizeConstraint", 1, true) ~= nil,
			"QuestUi track button >= 44 px and wraps with UITextSizeConstraint"
		)
	end

	if crewUiSrc then
		checkNoSub14Text("CrewUi.client.luau", crewUiSrc)
		check(
			string.find(crewUiSrc, "title.Size = UDim2.new(1, -72, 0, 28)", 1, true) ~= nil
				and string.find(crewUiSrc, "summary.Size = UDim2.new(1, -72, 0, 22)", 1, true)
					~= nil,
			"CrewUi title and summary clear 44x44 close button"
		)
		check(
			string.find(crewUiSrc, "hint.AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil
				and string.find(crewUiSrc, "hint.TextWrapped = true", 1, true) ~= nil,
			"CrewUi hint uses AutomaticSize.Y and TextWrapped"
		)
		check(
			string.find(crewUiSrc, "hire.Size = UDim2.new(1, -24, 0, 44)", 1, true) ~= nil
				and string.find(crewUiSrc, "hire.TextWrapped = true", 1, true) ~= nil
				and string.find(crewUiSrc, "hireTextConstraint.MaxTextSize = 16", 1, true)
					~= nil,
			"CrewUi hire button >= 44 px and wraps with MaxTextSize = 16"
		)
	end

	-- 11. HUD modal backdrop & gamepad focus-trap contracts across ConvoyUi, StatsUi, and WeeklyBoard (G93).
	local convoySrc = CLIENT_SOURCES["ConvoyUi.client.luau"]
	check(convoySrc ~= nil, "ConvoyUi.client.luau present for G93 audit")
	if convoySrc then
		check(
			string.find(convoySrc, "UiKit.closeOnB(panel)", 1, true) ~= nil
				and string.find(convoySrc, "UiKit.focusOnOpen(panel", 1, true) ~= nil,
			"ConvoyUi wires UiKit.closeOnB and UiKit.focusOnOpen on panel"
		)
		check(
			string.find(convoySrc, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
				and string.find(convoySrc, "backdrop.Selectable = false", 1, true) ~= nil
				and string.find(convoySrc, "backdrop.Visible = panel.Visible", 1, true) ~= nil,
			"ConvoyUi mounts non-selectable ModalBackdrop synced with panel.Visible"
		)
		check(
			string.find(convoySrc, "scrollList.Selectable = false", 1, true) ~= nil,
			"ConvoyUi disables ScrollingFrame focus trap on scrollList"
		)
		check(
			string.find(convoySrc, "closeButton.NextSelectionDown = doneButton", 1, true) ~= nil
				and string.find(convoySrc, "doneButton.NextSelectionUp = closeButton", 1, true)
					~= nil,
			"ConvoyUi wires deterministic D-pad NextSelection links between closeButton and doneButton"
		)
	end

	local statsFocusSrc = CLIENT_SOURCES["StatsUi.client.luau"]
	check(statsFocusSrc ~= nil, "StatsUi.client.luau present for G93 audit")
	if statsFocusSrc then
		check(
			string.find(statsFocusSrc, "UiKit.closeOnB(frame)", 1, true) ~= nil
				and string.find(statsFocusSrc, "UiKit.focusOnOpen(frame", 1, true) ~= nil,
			"StatsUi wires UiKit.closeOnB and UiKit.focusOnOpen on frame"
		)
		check(
			string.find(statsFocusSrc, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
				and string.find(statsFocusSrc, "backdrop.Selectable = false", 1, true) ~= nil
				and string.find(statsFocusSrc, "backdrop.Visible = frame.Visible", 1, true)
					~= nil,
			"StatsUi mounts non-selectable ModalBackdrop synced with frame.Visible"
		)
		check(
			string.find(statsFocusSrc, "bodyScroll.Selectable = false", 1, true) ~= nil
				and string.find(statsFocusSrc, "badgeScroll.Selectable = false", 1, true) ~= nil
				and string.find(statsFocusSrc, "card.Selectable = false", 1, true) ~= nil,
			"StatsUi keeps ScrollingFrames and Badge cards non-selectable"
		)
		check(
			string.find(statsFocusSrc, "badgesTabBtn.NextSelectionRight = close", 1, true) ~= nil
				and string.find(statsFocusSrc, "close.NextSelectionDown = activeTabBtn", 1, true) ~= nil
				and string.find(statsFocusSrc, "rowBtn.NextSelectionUp =", 1, true) ~= nil
				and string.find(statsFocusSrc, "retryControl.NextSelectionUp =", 1, true) ~= nil,
			"StatsUi traps D-pad NextSelection links across tabs, close, titles, and retry"
		)
	end

	local weeklySrc = CLIENT_SOURCES["WeeklyBoard.client.luau"]
	check(weeklySrc ~= nil, "WeeklyBoard.client.luau present for G93 audit")
	if weeklySrc then
		check(
			string.find(weeklySrc, "label.Selectable = false", 1, true) ~= nil
				and string.find(weeklySrc, "label.Active = false", 1, true) ~= nil,
			"WeeklyBoard marks display-only HUD label non-selectable and non-active"
		)
		check(
			string.find(weeklySrc, "SelectionGroup", 1, true) == nil
				and string.find(weeklySrc, "UiKit.focusOnOpen", 1, true) == nil,
			"WeeklyBoard does not steal gamepad focus as a modal"
		)
		local wbSizeStr = string.match(weeklySrc, "label%.TextSize%s*=%s*(%d+)")
		local wbSize = tonumber(wbSizeStr)
		check(wbSize ~= nil and wbSize >= 14, "WeeklyBoard label.TextSize >= 14 px")
	end

	-- 12. Starter, Shop & Garage 360x640 mobile layout, >= 44 px filter/empty reset controls, >= 14 px text, and live palette (G96).
	local starterSrc = CLIENT_SOURCES["Starter.client.luau"]
	check(starterSrc ~= nil, "Starter.client.luau present for G96 mobile & touch audit")
	if starterSrc then
		checkNoSub14Text("Starter.client.luau", starterSrc)
		check(
			string.find(starterSrc, "local P = UiKit.PALETTE", 1, true) == nil,
			"Starter.client.luau removes stale static local P = UiKit.PALETTE cache"
		)
		check(
			string.find(starterSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
			"Starter.client.luau subscribes to UiKit.onPaletteChanged for live palette refresh"
		)
		check(
			string.find(starterSrc, "UiKit.enforceMinBodyText(initialLayout.bodySize)", 1, true)
					~= nil
				and string.find(
					starterSrc,
					"UiKit.enforceMinBodyText(initialLayout.hintSize)",
					1,
					true
				) ~= nil
				and string.find(starterSrc, "UiKit.enforceMinBodyText(layout.bodySize)", 1, true) ~= nil
				and string.find(
						starterSrc,
						"UiKit.enforceMinBodyText(layout.hintSize)",
						1,
						true
					)
					~= nil,
			"Starter.client.luau clamps Welcome body and hint text >= 14 px via UiKit.enforceMinBodyText"
		)
		check(
			string.find(starterSrc, "titleLimit.MinTextSize = UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(starterSrc, "UiKit.MIN_BODY_TEXT, 19", 1, true) ~= nil,
			"Starter.client.luau enforces >= 14 px minimum on Welcome title and DriveHint"
		)
		check(
			string.find(starterSrc, "goLimit.MinSize = Vector2.new(140, 44)", 1, true) ~= nil
				and string.find(starterSrc, "helpLimit.MinSize = Vector2.new(44, 44)", 1, true)
					~= nil,
			"Starter.client.luau enforces >= 44 px UISizeConstraint on Go and HelpButton"
		)
		check(
			string.find(starterSrc, "go.TextWrapped = true", 1, true) ~= nil
				and string.find(starterSrc, "label.AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil
				and string.find(starterSrc, "label.TextWrapped = true", 1, true) ~= nil,
			"Starter.client.luau wraps Welcome Go button and auto-sizes wrapped DriveHint"
		)

		local LoadingHelperMod = load("LoadingHelper")
		local starterPhoneLayout = LoadingHelperMod.welcomeLayout(360, 640, 1)
		local starterPhoneFit =
			UiKit.fitRect(360, 640, starterPhoneLayout.maxW, starterPhoneLayout.maxH)
		check(
			starterPhoneFit.fitsSafeArea == true
				and starterPhoneLayout.buttonHeight >= 44
				and UiKit.enforceMinBodyText(starterPhoneLayout.bodySize) >= 14
				and UiKit.enforceMinBodyText(starterPhoneLayout.hintSize) >= 14,
			"Starter Welcome card fits 360x640 safe area with >= 44 px button and >= 14 px text"
		)
	end

	local ShopCardHelperMod = load("ShopCardHelper")
	local shopPhone = ShopCardHelperMod.mobileMetrics(360, 640)
	local shopPhoneFit = UiKit.fitRect(360, 640, shopPhone.panelMaxW, shopPhone.panelMaxH)
	check(
		shopPhoneFit.fitsSafeArea == true
			and shopPhone.minTextSize >= 14
			and shopPhone.filterBarHeight >= 44
			and shopPhone.filterChipHeight >= 44
			and shopPhone.resetButtonWidth >= 44
			and shopPhone.resetButtonHeight >= 44
			and shopPhone.pinButtonSize >= 44
			and shopPhone.buyButtonWidth >= 44
			and shopPhone.buyButtonHeight >= 44,
		"ShopCardHelper 360x640 metrics keep filter bar, reset CTA, pin, and buy >= 44 px inside safe area"
	)

	local shopInitSrc = CLIENT_SOURCES["init.client.luau"]
	check(shopInitSrc ~= nil, "init.client.luau present for G96 shop audit")
	if shopInitSrc then
		check(
			string.find(shopInitSrc, "filterBar.Size = UDim2.new(1, -16, 0, 44)", 1, true) ~= nil
				and string.find(shopInitSrc, "resetBtn.Size = UDim2.fromOffset(120, 44)", 1, true) ~= nil
				and string.find(shopInitSrc, "rLimit.MaxTextSize = 14", 1, true) ~= nil
				and string.find(shopInitSrc, "ecLimit.MaxTextSize = 15", 1, true) ~= nil,
			"Shop filter bar, ResetFilter CTA (>= 44 px, >= 14 px), and EmptyShopCard copy verified"
		)
		check(
			string.find(shopInitSrc, "pin.Size = UDim2.fromOffset(44, 44)", 1, true) ~= nil
				and string.find(
						shopInitSrc,
						"closeButton.Size = UDim2.fromOffset(44, 44)",
						1,
						true
					)
					~= nil,
			"Shop card Pin and Close buttons enforce >= 44x44 px touch targets"
		)
	end

	local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
		or _G.ALL_CLIENT_SOURCES
		or ALL_CLIENT_SOURCES
	if type(ALL_SOURCES) == "table" and type(ALL_SOURCES["GarageInspect.luau"]) == "string" then
		local garageSrc = ALL_SOURCES["GarageInspect.luau"]
		local garagePhoneFit = UiKit.fitRect(360, 640, 480, 420)
		check(
			garagePhoneFit.fitsSafeArea == true,
			"GarageInspect panel (480x420) fits 360x640 mobile safe area"
		)
		check(
			string.find(garageSrc, "UiKit.fit(panel, 480, 420)", 1, true) ~= nil
				and string.find(garageSrc, "UiKit.enforce(panel)", 1, true) ~= nil
				and string.find(garageSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
			"GarageInspect wires UiKit.fit, UiKit.enforce, and UiKit.onPaletteChanged"
		)
		check(
			string.find(garageSrc, "UDim2.new(1, -24, 0, GarageInspect.MIN_TOUCH_TARGET)", 1, true)
					~= nil
				and string.find(
						garageSrc,
						"UDim2.fromOffset(GarageInspect.MIN_TOUCH_TARGET, GarageInspect.MIN_TOUCH_TARGET)",
						1,
						true
					)
					~= nil,
			"GarageInspect empty/error state action button and Close button enforce >= 44 px targets"
		)

		-- 13. G100: Shop & Garage secondary chip/badge >= 14 px font & live palette contracts.
		if type(initSrc) == "string" then
			check(
				string.find(initSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
				"init.client.luau subscribes Shop & HudToggle chrome to UiKit.onPaletteChanged"
			)
			for _, snippet in
				{
					"chipLimit.MaxTextSize = 14",
					"rarityLimit.MaxTextSize = 14",
					"kLimit.MaxTextSize = 14",
				}
			do
				check(
					string.find(initSrc, snippet, 1, true) ~= nil,
					"init.client.luau enforces " .. snippet
				)
			end
			for numStr in string.gmatch(initSrc, "MaxTextSize%s*=%s*(%d+)") do
				local n = tonumber(numStr)
				check(n ~= nil and n >= 14, "init.client.luau MaxTextSize " .. numStr .. " >= 14")
			end
		end
		check(
			string.find(garageSrc, "stroke.Color = pal.GOLD", 1, true) ~= nil,
			"GarageInspect live palette listener updates panel UIStroke and chrome"
		)
	end

	-- 14. G108: UiKit.enforce, 360x640 fit, NextSelection*, focusOnOpen, and closeOnB across remaining modals.
	local G108_MODALS = {
		{ name = "JobsUi.client.luau", maxW = 480, maxH = 400 },
		{ name = "RollUi.client.luau", maxW = 460, maxH = 440 },
		{ name = "SettingsUi.client.luau", maxW = 380, maxH = 520 },
		{ name = "ReportMenu.client.luau", maxW = 460, maxH = 400 },
		{ name = "PartsUi.client.luau", maxW = 520, maxH = 420 },
		{ name = "DecorUi.client.luau", maxW = 540, maxH = 470 },
	}
	for _, spec in G108_MODALS do
		local modSrc = CLIENT_SOURCES[spec.name]
		check(modSrc ~= nil, "G108 modal present: " .. spec.name)
		local phoneFit = UiKit.fitRect(360, 640, spec.maxW, spec.maxH)
		check(
			phoneFit.fitsSafeArea == true,
			spec.name .. " fits 360x640 mobile safe area (" .. spec.maxW .. "x" .. spec.maxH .. ")"
		)
		if modSrc then
			local hasNextSel = string.find(modSrc, "NextSelection", 1, true) ~= nil
				or string.find(modSrc, "UiKit.wireFocusOrder", 1, true) ~= nil
			check(
				string.find(modSrc, "UiKit.enforce(", 1, true) ~= nil
					and string.find(modSrc, "UiKit.focusOnOpen(", 1, true) ~= nil
					and string.find(modSrc, "UiKit.closeOnB(", 1, true) ~= nil
					and hasNextSel,
				spec.name
					.. " wires UiKit.enforce, focusOnOpen, closeOnB, and NextSelection*/wireFocusOrder"
			)
		end
	end
	local rollSrc = CLIENT_SOURCES["RollUi.client.luau"] or ""
	local _, rollFitCount = string.gsub(rollSrc, "UiKit%.fit%(frame", "")
	check(
		rollFitCount == 1,
		"RollUi calls UiKit.fit once at init (not re-connecting listeners inside layout callback)"
	)

	-- 15. G111: Interactive & passive HUD boards completeness (>= 44 px, ButtonB on collapsible panels, non-modal boards).
	for _, hudScript in { "TownPerks.client.luau", "GoalsBoard.client.luau", "TrialUi.client.luau" } do
		local src = CLIENT_SOURCES[hudScript]
		check(src ~= nil, "G111 HUD panel present: " .. hudScript)
		if src then
			check(
				string.find(src, "UiKit.enforce(", 1, true) ~= nil,
				hudScript .. " enforces >= 44 px touch targets via UiKit.enforce"
			)
		end
	end
	for _, bHud in { "TownPerks.client.luau", "GoalsBoard.client.luau" } do
		local src = CLIENT_SOURCES[bHud] or ""
		check(
			string.find(src, "UiKit.closeOnB(", 1, true) ~= nil
				and string.find(src, "GuiService.SelectedObject = button", 1, true) ~= nil,
			bHud .. " closes collapsible HUD card on B and restores gamepad focus to toggle button"
		)
	end
	for _, boardName in
		{ "CarShowBoard.client.luau", "WeeklyBoard.client.luau", "EventResult.client.luau" }
	do
		local bSrc = CLIENT_SOURCES[boardName] or ""
		check(
			string.find(bSrc, "Selectable = false", 1, true) ~= nil
				and string.find(bSrc, "Active = false", 1, true) ~= nil
				and string.find(bSrc, "TextSize = 13", 1, true) == nil,
			boardName .. " stays non-modal (Selectable/Active false) with >= 14 px text"
		)
	end

	-- 16. G117: ShopUi, GaragePanel, and ContractsUi 360x640 fit, empty state, NextSelection* & gamepad focus return.
	local initSrc = CLIENT_SOURCES["init.client.luau"] or ""
	check(
		UiKit.fitRect(360, 640, 460, 380).fitsSafeArea == true
			and UiKit.fitRect(360, 640, 420, 330).fitsSafeArea == true,
		"ShopFrame (460x380) and ContractFrame (420x330) fit 360x640 mobile safe area"
	)
	check(
		string.find(initSrc, "EmptyContractsCard", 1, true) ~= nil
			and string.find(initSrc, 'Strings.t("CONTRACT_EMPTY")', 1, true) ~= nil,
		"ContractsUi renders EmptyContractsCard with CONTRACT_EMPTY when #contractRows == 0"
	)
	check(
		string.find(initSrc, "UiKit.wireFeedback(contractClose", 1, true) ~= nil
			and string.find(initSrc, "UiKit.wireFeedback(closeButton", 1, true) ~= nil
			and string.find(initSrc, "chip.NextSelectionDown", 1, true) ~= nil
			and string.find(initSrc, "contractClose.NextSelectionDown", 1, true) ~= nil,
		"ShopUi and ContractsUi wire close SFX and D-pad NextSelection* links"
	)
	if type(ALL_SOURCES) == "table" and type(ALL_SOURCES["GarageInspect.luau"]) == "string" then
		local garageSrc = ALL_SOURCES["GarageInspect.luau"]
		check(
			string.find(garageSrc, "GuiService.SelectedObject = button", 1, true) ~= nil,
			"GarageInspect restores gamepad focus to HUD Garage toggle button on panel hide"
		)
	end

	-- 17. G121: RouteUi empty state, 360x640 safe-area, D-pad NextSelection* & gamepad focus return.
	local routeSrc = CLIENT_SOURCES["RouteUi.client.luau"] or ""
	check(
		UiKit.fitRect(360, 640, 520, 420).fitsSafeArea == true,
		"RoutePanel (520x420) fits 360x640 mobile safe area"
	)
	check(
		string.find(routeSrc, "EmptyRoutesCard", 1, true) ~= nil
			and string.find(routeSrc, 'Strings.t("ROUTES_EMPTY")', 1, true) ~= nil,
		"RouteUi renders EmptyRoutesCard with ROUTES_EMPTY when #rows == 0"
	)
	check(
		string.find(routeSrc, 'UiKit.wireFeedback(openButton, "click")', 1, true) ~= nil
			and string.find(routeSrc, "close.NextSelectionDown = close", 1, true) ~= nil
			and string.find(routeSrc, "GuiService.SelectedObject = openButton", 1, true) ~= nil,
		"RouteUi wires openButton SFX, deterministic close NextSelection*, and focus return"
	)

	-- 18. G137: Starter, MenuToggle, and BuildUi gamepad D-pad focus restore & 360x640 thumb-zone clearance.
	if starterSrc then
		check(
			string.find(starterSrc, "priorFocus = GuiService.SelectedObject", 1, true) ~= nil
				and string.find(starterSrc, "GuiService.SelectedObject = priorFocus", 1, true) ~= nil
				and string.find(starterSrc, "go.NextSelectionUp = go", 1, true) ~= nil,
			"Starter wires Welcome D-pad focus lock and restores SelectedObject on close"
		)
		check(
			string.find(starterSrc, "ViewportSize.Y < 500 or camera.ViewportSize.X < 500", 1, true)
					~= nil
				and string.find(starterSrc, "if compactTouch then -156 else -110", 1, true)
					~= nil,
			"Starter includes 360x640 portrait in compact phone check and clears bottom thumb zone for popups"
		)
	end
	if menuSrc then
		check(
			string.find(menuSrc, "UiKit.wireFocusOrder", 1, true) ~= nil
				and string.find(menuSrc, "priorFocus = GuiService.SelectedObject", 1, true) ~= nil
				and string.find(menuSrc, "GuiService.SelectedObject = menu", 1, true) ~= nil
				and string.find(menuSrc, "menu.NextSelectionDown", 1, true) ~= nil,
			"MenuToggle wires sorted D-pad focus grid and restores SelectedObject on close"
		)
		check(
			string.find(menuSrc, "textLimit.MinTextSize = UiKit.MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(menuSrc, "vh < 500 and vw >= 500", 1, true) ~= nil,
			"MenuToggle enforces >= 14 px tile MinTextSize and adapts grid columns for 640x360 thumb clearance"
		)
	end
	local buildSrc = CLIENT_SOURCES["BuildUi.client.luau"] or ""
	check(
		string.find(buildSrc, "UiKit.focusOnOpen(bar", 1, true) ~= nil
			and string.find(buildSrc, "UiKit.wireFocusOrder", 1, true) ~= nil
			and string.find(buildSrc, "GuiService.SelectedObject = open", 1, true) ~= nil,
		"BuildUi wires SelectionGroup focus, row D-pad navigation, and focus restore on stop"
	)
	check(
		string.find(buildSrc, "size.Y < 500 or size.X < 500", 1, true) ~= nil
			and string.find(buildSrc, "UDim2.fromOffset(160, 56)", 1, true) ~= nil
			and string.find(buildSrc, "MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(buildSrc, "MIN_READABLE_TEXT", 1, true) == nil,
		"BuildUi clears 360x640 bottom-left thumb zone and enforces >= 14 px minimum text"
	)

	-- 19. G150: StatsUi PreferredTextSize scaling & D-pad scroll-into-view wiring.
	local statsG150 = CLIENT_SOURCES["StatsUi.client.luau"] or ""
	check(
		string.find(statsG150, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(statsG150, "connectScrollIntoView(bodyScroll", 1, true) ~= nil
			and string.find(statsG150, "connectScrollIntoView(badgeScroll", 1, true) ~= nil,
		"StatsUi scales text/cells on PreferredTextSize and wires scrollIntoView on both scroll panels"
	)

	-- 20. G152: Yard, Route, and Parts modals PreferredTextSize live resize & scroll-into-view audit.
	for _, scriptName in
		{
			"DecorUi.client.luau",
			"PlotAccessUi.client.luau",
			"RouteUi.client.luau",
			"PartsUi.client.luau",
		}
	do
		local src = CLIENT_SOURCES[scriptName] or ""
		check(
			string.find(src, "ShopCardHelper.connectScrollIntoView(list", 1, true) ~= nil
				and string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true)
					~= nil,
			scriptName
				.. " wires ShopCardHelper.connectScrollIntoView(list) and live PreferredTextSize scaling"
		)
	end
	local accessSrc = CLIENT_SOURCES["PlotAccessUi.client.luau"] or ""
	check(
		string.find(accessSrc, "UiKit.wireFocusOrder(rowButtons", 1, true) ~= nil
			and string.find(accessSrc, "close.NextSelectionDown", 1, true) ~= nil
			and string.find(accessSrc, "clear.NextSelectionUp", 1, true) ~= nil,
		"PlotAccessUi wires deterministic D-pad focus order between close, row buttons, and clear"
	)

	-- 21. G154: JobsUi, RollUi, TrialUi, and TruckHelp live PreferredTextSize scaling & 640x360 safe-area clearance.
	for _, scriptName in
		{
			"JobsUi.client.luau",
			"RollUi.client.luau",
			"TrialUi.client.luau",
			"TruckHelp.client.luau",
		}
	do
		local src = CLIENT_SOURCES[scriptName] or ""
		check(
			string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(src, "UiKit.fontSize(", 1, true) ~= nil
				and string.find(src, 'GetPropertyChangedSignal("CurrentCamera")', 1, true)
					~= nil,
			scriptName
				.. " connects PreferredTextSize scaling, UiKit.fontSize, and CurrentCamera rebind"
		)
	end
	local trialSrc = CLIENT_SOURCES["TrialUi.client.luau"] or ""
	local truckHelpSrc = CLIENT_SOURCES["TruckHelp.client.luau"] or ""
	check(
		string.find(trialSrc, "btnOffsetY = if short then -172 else -150", 1, true) ~= nil
			and string.find(trialSrc, "TextTruncate.AtEnd", 1, true) ~= nil,
		"TrialUi clears 640x360 DriveHud/Jobs/Auction zone at -172 and truncates overflow"
	)
	check(
		string.find(truckHelpSrc, "130, 148", 1, true) ~= nil
			and string.find(truckHelpSrc, "if short then 100 else 240", 1, true) ~= nil,
		"TruckHelp caps PreferredTextSize width expansion at 148 px beside Stats at y=100 on 640x360"
	)

	-- 22. G162: MenuToggle, Starter, Guide, and YardPrompts PreferredTextSize wrapping, CurrentCamera rebind & compact-phone clearance.
	if menuSrc then
		check(
			string.find(menuSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(menuSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
				and string.find(menuSrc, "menu.TextWrapped = true", 1, true) ~= nil,
			"G162: MenuToggle wraps Menu button, scales on PreferredTextSize, and rebinds CurrentCamera"
		)
	end
	if starterSrc then
		check(
			string.find(starterSrc, "syncHintMetrics", 1, true) ~= nil
				and string.find(starterSrc, "popTextSize", 1, true) ~= nil,
			"G162: Starter scales HelpButton, DriveHint wrap width, and +$ pop height on PreferredTextSize"
		)
	end
	local yardPromptsSrc = CLIENT_SOURCES["YardPrompts.client.luau"] or ""
	if yardPromptsSrc ~= "" then
		check(
			string.find(yardPromptsSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
				and string.find(
					yardPromptsSrc,
					'GetPropertyChangedSignal("PreferredTextSize")',
					1,
					true
				) ~= nil
				and string.find(yardPromptsSrc, "size.X < 520", 1, true) ~= nil,
			"G162: YardPrompts rebinds CurrentCamera and clamps compact-phone prompt coordinates"
		)
	end

	-- 23. G165: DriveHud, LapTimer, Sprint, and Headlights PreferredTextSize (1.4x) & CurrentCamera rebind.
	for _, hudScript in
		{
			"DriveHud.client.luau",
			"LapTimer.client.luau",
			"Sprint.client.luau",
			"Headlights.client.luau",
		}
	do
		local hudSrc = CLIENT_SOURCES[hudScript] or ""
		check(
			string.find(hudSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(hudSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
				and string.find(hudSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil,
			"G165: "
				.. hudScript
				.. " wires PreferredTextSize, CurrentCamera rebind, and >= 14 px MIN_BODY_TEXT"
		)
	end

	-- 24. G176: WorldArt & FxPlayer live PreferredTextSize (1.4x) scaling, MIN_BODY_TEXT floor, live palette & ReducedMotion FX safety.
	local worldArtSrc = CLIENT_SOURCES["WorldArt.client.luau"] or ""
	check(
		string.find(worldArtSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(worldArtSrc, "UiKit.textScale()", 1, true) ~= nil
			and string.find(worldArtSrc, "UiKit.fontSize(20)", 1, true) ~= nil
			and string.find(worldArtSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(worldArtSrc, "UITextSizeConstraint", 1, true) ~= nil
			and string.find(worldArtSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
		"G176: WorldArt rescales BillboardGui, TextLabel, and UITextSizeConstraint on PreferredTextSize with live palette"
	)

	local allClientForFx = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
		or _G.ALL_CLIENT_SOURCES
		or ALL_CLIENT_SOURCES
	local fxPlayerSrc = if type(allClientForFx) == "table"
		then (allClientForFx["FxPlayer.luau"] or "")
		else ""
	check(
		string.find(fxPlayerSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(fxPlayerSrc, "UiKit.textScale()", 1, true) ~= nil
			and string.find(fxPlayerSrc, "UiKit.fontSize(20)", 1, true) ~= nil
			and string.find(fxPlayerSrc, "UiKit.fontSize(22)", 1, true) ~= nil
			and string.find(fxPlayerSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(fxPlayerSrc, "UITextSizeConstraint", 1, true) ~= nil
			and string.find(fxPlayerSrc, "UiKit.onPaletteChanged", 1, true) ~= nil
			and string.find(fxPlayerSrc, "Motion.isReduced(player)", 1, true) ~= nil
			and string.find(fxPlayerSrc, "FxConfig.qualityMultiplier", 1, true) ~= nil
			and string.find(fxPlayerSrc, 'Settings.ATTR .. "reducedMotion"', 1, true) ~= nil
			and string.find(
					fxPlayerSrc,
					'GetPropertyChangedSignal("ReducedMotionEnabled")',
					1,
					true
				)
				~= nil,
		"G176: FxPlayer scales MoneyPopGui on PreferredTextSize with MIN_BODY_TEXT floor, live palette, and ReducedMotion safety"
	)

	-- Runtime verification of FxPlayer live PreferredTextSize (1x -> 1.4x), live palette, and ReducedMotion safety.
	local prefListeners: { () -> () } = {}
	local reducedListeners: { () -> () } = {}
	local mockGuiService: { [string]: any } = {
		PreferredTextSize = "Enum.PreferredTextSize.Normal",
		ReducedMotionEnabled = false,
		GetPropertyChangedSignal = function(_self: any, prop: string)
			return {
				Connect = function(_s: any, cb: () -> ())
					if prop == "PreferredTextSize" then
						table.insert(prefListeners, cb)
					elseif prop == "ReducedMotionEnabled" then
						table.insert(reducedListeners, cb)
					end
					return { Disconnect = function() end }
				end,
			}
		end,
	}
	local createdBillboards: { any } = {}
	local createdLabels: { any } = {}
	local createdLimits: { any } = {}
	local savedInstNew = Instance.new
	local savedUdim2FromOffset = (UDim2 :: any).fromOffset
	local savedUdim2FromScale = (UDim2 :: any).fromScale
	local savedTweenInfo = TweenInfo
	local tweenCount = 0
	(UDim2 :: any).fromOffset = function(x: number, y: number)
		return { X = { Scale = 0, Offset = x }, Y = { Scale = 0, Offset = y } }
	end
	(UDim2 :: any).fromScale = function(x: number, y: number)
		return { X = { Scale = x, Offset = 0 }, Y = { Scale = y, Offset = 0 } }
	end
	TweenInfo = ({
		new = function(t: number)
			return { Time = t }
		end,
	} :: any) :: any
	Instance.new = function(cls: string)
		local obj: any = {
			ClassName = cls,
			Name = "",
			Parent = nil,
			Destroy = function(self: any)
				self.Parent = nil
			end,
			Emit = function() end,
			GetAttribute = function()
				return nil
			end,
			SetAttribute = function() end,
			FindFirstChild = function()
				return nil
			end,
			IsA = function(_s: any, target: string)
				return cls == target
			end,
		}
		if cls == "BillboardGui" then
			table.insert(createdBillboards, obj)
		elseif cls == "TextLabel" then
			table.insert(createdLabels, obj)
		elseif cls == "UITextSizeConstraint" then
			table.insert(createdLimits, obj)
		end
		return obj
	end
	local mockPlayers: any = {
		LocalPlayer = {
			GetAttribute = function()
				return nil
			end,
			SetAttribute = function() end,
			GetAttributeChangedSignal = function()
				return {
					Connect = function()
						return { Disconnect = function() end }
					end,
				}
			end,
		},
	}
	local mockTweenService: any = {
		Create = function(_self: any, inst: any, _info: any, props: { [string]: any })
			tweenCount += 1
			return {
				Completed = {
					Once = function() end,
				},
				Play = function()
					for k, v in props do
						inst[k] = v
					end
				end,
				Cancel = function() end,
			}
		end,
	}
	local fxLoad = newServer({}, {
		GuiService = mockGuiService,
		Players = mockPlayers,
		TweenService = mockTweenService,
	})
	local fxUiKit = fxLoad("UiKit")
	local fxMod = fxLoad("FxPlayer")
	local fxCount1 = fxMod.play("moneyPop", Vector3.new(0, 4, 0), { amount = 250, force = true })
	check(fxCount1 >= 1 and #createdBillboards == 1, "G176: FxPlayer spawns MoneyPopGui at 1x")
	local bb = createdBillboards[1]
	local lbl = createdLabels[1]
	local lim = createdLimits[1]
	check(
		bb.Size.X.Offset == 140
			and bb.Size.Y.Offset == 36
			and lbl.TextSize == 20
			and lim.MinTextSize == 14
			and lim.MaxTextSize == 22,
		"G176: MoneyPopGui initializes 140x36, TextSize=20, MinTextSize=14, MaxTextSize=22 at 1x"
	)
	mockGuiService.PreferredTextSize = "Enum.PreferredTextSize.Largest"
	for _, cb in prefListeners do
		cb()
	end
	check(
		bb.Size.X.Offset == 196
			and bb.Size.Y.Offset == 51
			and lbl.TextSize == 28
			and lim.MinTextSize == 14
			and lim.MaxTextSize == 31,
		"G176: MoneyPopGui rescales live to 196x51, TextSize=28, MaxTextSize=31 at 1.4x Largest"
	)
	fxUiKit.setColorblindSafe(true)
	check(
		lbl.TextColor3 == fxUiKit.PALETTE.GOLD and lbl.TextStrokeColor3 == fxUiKit.PALETTE.INK,
		"G176: MoneyPopGui updates TextColor3 and TextStrokeColor3 on live palette change"
	)
	mockGuiService.ReducedMotionEnabled = true
	for _, cb in reducedListeners do
		cb()
	end
	local _, isRed, qMult = fxMod.quality()
	check(
		isRed == true and qMult == 0.4 and fxMod.activeAnchorCount() == 0,
		"G176: ReducedMotionEnabled purges active anchors and scales FxConfig.qualityMultiplier to 0.4"
	)
	local tweensBefore = tweenCount
	local fxCountRed = fxMod.play("moneyPop", Vector3.new(0, 4, 0), { amount = 100, force = true })
	check(
		fxCountRed >= 1 and tweenCount == tweensBefore,
		"G176: moneyPop under ReducedMotion skips Motion.tween fade/lift and stays visible"
	)
	fxMod.clearAll()
	Instance.new = savedInstNew;
	(UDim2 :: any).fromOffset = savedUdim2FromOffset;
	(UDim2 :: any).fromScale = savedUdim2FromScale
	TweenInfo = savedTweenInfo
end

-- 25. G182: BuildUi, DecorUi, PartsUi, and PlotAccessUi remove MIN_READABLE_TEXT and initPal caches.
if type(CLIENT_SOURCES) == "table" then
	for _, fname in
		{
			"BuildUi.client.luau",
			"DecorUi.client.luau",
			"PartsUi.client.luau",
			"PlotAccessUi.client.luau",
		}
	do
		local src = CLIENT_SOURCES[fname] or ""
		check(#src > 0, "G182: loaded " .. fname)
		check(
			string.find(src, "MIN_READABLE_TEXT", 1, true) == nil,
			"G182: no MIN_READABLE_TEXT (11 px) in " .. fname
		)
		check(
			string.find(src, "initPal", 1, true) == nil,
			"G182: no load-time initPal cache in " .. fname
		)
		check(
			string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil,
			"G182: UiKit.onPaletteChanged wired in " .. fname
		)
		check(
			string.find(src, "MIN_BODY_TEXT", 1, true) ~= nil,
			"G182: enforces UiKit.MIN_BODY_TEXT floor in " .. fname
		)
	end

	-- 26. G183: StatsUi, RouteUi, and TruckHelp remove MIN_READABLE_TEXT & initPal and wrap at 1.4x.
	for _, fname in { "StatsUi.client.luau", "RouteUi.client.luau", "TruckHelp.client.luau" } do
		local src = CLIENT_SOURCES[fname] or ""
		check(#src > 0, "G183: loaded " .. fname)
		check(
			string.find(src, "MIN_READABLE_TEXT", 1, true) == nil,
			"G183: no MIN_READABLE_TEXT (11 px) in " .. fname
		)
		check(
			string.find(src, "initPal", 1, true) == nil,
			"G183: no load-time initPal cache in " .. fname
		)
		check(
			string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil,
			"G183: UiKit.onPaletteChanged wired in " .. fname
		)
		check(
			string.find(src, "TextWrapped = true", 1, true) ~= nil,
			"G183: PreferredTextSize 1.4x wrapping enabled in " .. fname
		)
	end

	-- 27. G191: init.client.luau removes MIN_READABLE_TEXT and static local P = UiKit.PALETTE cache.
	local initSrc = CLIENT_SOURCES["init.client.luau"] or ""
	check(
		#initSrc > 0
			and string.find(initSrc, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(initSrc, "local P = UiKit.PALETTE", 1, true) == nil
			and string.find(initSrc, "MIN_BODY_TEXT", 1, true) ~= nil,
		"G191: init.client.luau removes MIN_READABLE_TEXT and static local P = UiKit.PALETTE cache"
	)

	-- 28. G194: Global src/client/ audit — zero MIN_READABLE_TEXT callers and global MIN_BODY_TEXT floor.
	check(
		UiKit.MIN_BODY_TEXT >= 14 and UiKit.MIN_READABLE_TEXT >= UiKit.MIN_BODY_TEXT,
		"G194: UiKit.MIN_BODY_TEXT >= 14 and deprecated MIN_READABLE_TEXT alias raised to >= MIN_BODY_TEXT"
	)
	local allClientSources = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
		or _G.ALL_CLIENT_SOURCES
		or ALL_CLIENT_SOURCES
	if type(allClientSources) == "table" then
		for fname, src in allClientSources do
			if fname ~= "UiKit.luau" then
				check(
					string.find(src, "MIN_READABLE_TEXT", 1, true) == nil,
					"G194: zero MIN_READABLE_TEXT callers across src/client/" .. fname
				)
				check(
					string.find(src, "initPal", 1, true) == nil,
					"G194: zero load-time initPal caches across src/client/" .. fname
				)
			end
		end
		for _, g206File in
			{
				"DecorUi.client.luau",
				"PartsUi.client.luau",
				"PlotAccessUi.client.luau",
				"RouteUi.client.luau",
			}
		do
			local gsrc = allClientSources[g206File] or ""
			check(
				#gsrc > 0
					and string.find(gsrc, 'Name = "ModalBackdrop"', 1, true) ~= nil
					and string.find(gsrc, "lastExternalFocus", 1, true) ~= nil
					and string.find(gsrc, "PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil,
				"G206: "
					.. g206File
					.. " wires ModalBackdrop, lastExternalFocus, and 12 px scroll headroom"
			)
		end

		-- G210: init.client.luau modal focus restoration, ModalBackdrop, and 12 px scroll headroom + WorldArt guard
		check(
			string.find(initSrc, 'Name = "ModalBackdrop"', 1, true) ~= nil
				and string.find(initSrc, "lastExternalFocus", 1, true) ~= nil
				and string.find(initSrc, "shopListPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil
				and string.find(initSrc, "yardListPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil
				and string.find(initSrc, "contractListPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil
				and string.find(initSrc, "codexScrollPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil
				and string.find(initSrc, "d.CanvasPosition = Vector2.zero", 1, true) ~= nil,
			"G210: init.client.luau wires ModalBackdrop, lastExternalFocus restoration, and 12 px scroll headroom across Shop, Contracts, Yard, Codex, and Garage panels"
		)
		local worldArtG210 = allClientSources["WorldArt.client.luau"] or ""
		check(
			string.find(worldArtG210, "math.clamp(UiKit.textScale(), 1, 1.4)", 1, true) ~= nil
				and string.find(worldArtG210, "local function applyPalette()", 1, true) ~= nil,
			"G210: WorldArt clamps textScale [1, 1.4] and separates live applyPalette()"
		)

		-- G228: BuildUi, DecorUi, PlotAccessUi, and RouteUi declare --!strict, rebind CurrentCamera, and wrap at 1.4x
		for _, g228File in
			{
				"BuildUi.client.luau",
				"DecorUi.client.luau",
				"PlotAccessUi.client.luau",
				"RouteUi.client.luau",
			}
		do
			local gsrc = allClientSources[g228File] or ""
			check(
				(
					string.sub(gsrc, 1, 10) == "--!strict\n"
					or string.sub(gsrc, 1, 11) == "--!strict\r\n"
				)
					and string.find(gsrc, "TextWrapped = true", 1, true) ~= nil
					and string.find(gsrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil,
				"G228: " .. g228File .. " declares --!strict and enables 1.4x text wrapping"
			)
		end

		-- G229: TowPrompts, PartDress, Visuals, and WorldArt declare --!strict with ReducedMotion & signage palette sync
		for _, g229File in
			{
				"TowPrompts.client.luau",
				"PartDress.luau",
				"Visuals.client.luau",
				"WorldArt.client.luau",
			}
		do
			local gsrc = allClientSources[g229File] or ""
			check(
				string.sub(gsrc, 1, 10) == "--!strict\n"
					or string.sub(gsrc, 1, 11) == "--!strict\r\n",
				"G229: " .. g229File .. " declares --!strict"
			)
		end
		local visSrc229 = allClientSources["Visuals.client.luau"] or ""
		check(
			string.find(visSrc229, "Motion.isReduced", 1, true) ~= nil
				and string.find(visSrc229, "syncReducedMotion", 1, true) ~= nil,
			"G229: Visuals guards BloomEffect/SunRaysEffect under ReducedMotion"
		)
	end
end
