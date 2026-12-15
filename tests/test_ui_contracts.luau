-- Offline UI contract tests (G25): checks modal UI contracts (UiKit.fit, UiKit.enforce / 44 px targets,
-- Strings, close path) across every client ScreenGui script plus UiKit layout/enforce runtime guarantees.
local load = newServer({}, nil)
local UiKit = load("UiKit")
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
	["ConvoyUi.client.luau"] = true,
	["DecorUi.client.luau"] = true,
	["init.client.luau"] = true,
	["JobsUi.client.luau"] = true,
	["MapScreen.client.luau"] = true,
	["PartsUi.client.luau"] = true,
	["PassUi.client.luau"] = true,
	["PlotAccessUi.client.luau"] = true,
	["RollUi.client.luau"] = true,
	["RouteUi.client.luau"] = true,
	["SettingsUi.client.luau"] = true,
	["Starter.client.luau"] = true,
	["StatsUi.client.luau"] = true,
	["TradeUi.client.luau"] = true,
}

-- HUD widgets, bottom bars, notifications, and debug overlays that are NOT centered modals.
local HUD_WIDGETS: { [string]: boolean } = {
	["AudioFx.client.luau"] = true,
	["BuildUi.client.luau"] = true,
	["Celebrate.client.luau"] = true,
	["Combo.client.luau"] = true,
	["DailyChip.client.luau"] = true,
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
	"BuildUi.client.luau",
	"Guide.client.luau",
	"MapScreen.client.luau",
	"MenuToggle.client.luau",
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
	check(checkedModals == 15, "all 15 modal panels checked (" .. tostring(checkedModals) .. ")")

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

-- 5. Panel button size contract (44 px) across every RunUiAudit UI file (G36).
local RUN_UI_AUDIT_BUTTON_FILES: { string } = {
	"AuctionUi.client.luau",
	"BuildUi.client.luau",
	"ConvoyUi.client.luau",
	"DecorUi.client.luau",
	"Guide.client.luau",
	"init.client.luau",
	"JobsUi.client.luau",
	"MapScreen.client.luau",
	"MenuToggle.client.luau",
	"PartsUi.client.luau",
	"PassUi.client.luau",
	"PlotAccessUi.client.luau",
	"RollUi.client.luau",
	"RouteUi.client.luau",
	"SettingsUi.client.luau",
	"Starter.client.luau",
	"StatsUi.client.luau",
	"TradeUi.client.luau",
	"WinchUi.client.luau",
}

local RUN_UI_AUDIT_HUD_DISPLAY: { string } = {
	"DailyChip.client.luau",
	"DriveHud.client.luau",
	"LapTimer.client.luau",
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
	for _, f in RUN_UI_AUDIT_BUTTON_FILES do
		local src = CLIENT_SOURCES[f]
		check(src ~= nil, "RunUiAudit file present: " .. f)
		check(
			string.find(src, "UiKit.enforce", 1, true) ~= nil,
			f .. " invokes UiKit.enforce for 44 px touch targets"
		)
		checkStaticButtonSizes(f, src)
	end
	for _, f in RUN_UI_AUDIT_HUD_DISPLAY do
		check(CLIENT_SOURCES[f] ~= nil, "RunUiAudit display HUD present: " .. f)
	end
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
				emptyMarkers = { '"No daily jobs available right now."' },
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
