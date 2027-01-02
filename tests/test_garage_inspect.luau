-- Offline tests for GarageInspect detail card building, Config/Vehicles numbers, empty/error states,
-- IconSheet resolution, stats bars, and nickname sanitization (G12 / G26).
local load = newServer({}, nil)
local GarageInspect = load("GarageInspect")
local UiKit = load("UiKit")
local Vehicles = load("Vehicles")
local Parts = load("Parts")
local IconSheet = load("IconSheet")

-- 1. Stat bar calculations (backward compatible + upgraded/clamped).
local baseBars = GarageInspect.statsFor(Vehicles.StarterPickup, nil, nil, nil, nil)
check(#baseBars == 4, "4 stat bars generated")
check(
	baseBars[1].id == "speed" and baseBars[1].valueText == "55 studs/s",
	"base StarterPickup speed"
)
check(
	baseBars[2].id == "capacity" and baseBars[2].valueText == "600 lbs",
	"base StarterPickup capacity"
)
check(baseBars[3].id == "offroad" and baseBars[3].valueText == "40%", "base StarterPickup off-road")
check(baseBars[4].id == "condition" and baseBars[4].valueText == "100%", "default 100% condition")

local upgradedBars = GarageInspect.statsFor(Vehicles.StarterPickup, 1.3, 0.4, 1800, 72)
check(upgradedBars[1].valueText == "72 studs/s", "upgraded speed includes PartSpeed")
check(upgradedBars[2].valueText == "1800 lbs", "capacity includes bed bonus / trailer")
check(upgradedBars[3].valueText == "80%", "mud traction includes PartMud")
check(upgradedBars[4].valueText == "72%", "condition reflects ConditionPct")

local clamped = GarageInspect.statsFor(Vehicles.MudCrawler, 2.0, 0.8, 9999, 150)
check(clamped[3].fill == 1, "mud traction clamped to 1.0")
check(clamped[4].fill == 1, "condition clamped to 1.0")

-- 2. Nickname sanitization.
check(GarageInspect.sanitizeName("  Rusty Hauler  ") == "Rusty Hauler", "trims whitespace")
check(#GarageInspect.sanitizeName("ABCDEFGHIJKLMNOPQRSTUVWXYZ") == 20, "caps nickname length at 20")
check(GarageInspect.sanitizeName("   ") == "", "blank nickname clears to empty")

-- 3. Real Config/Vehicles detail building across every vehicle definition.
for vehicleId, vehicleDef in Vehicles do
	local detail = GarageInspect.buildDetail(Vehicles, vehicleId, nil)
	check(detail.status == "ready", vehicleId .. " builds ready detail")
	check(detail.topSpeed == vehicleDef.topSpeed, vehicleId .. " topSpeed matches Config/Vehicles")
	check(
		detail.maxCargoWeight == vehicleDef.maxCargoWeight,
		vehicleId .. " maxCargoWeight matches Config/Vehicles"
	)
	check(
		detail.cargoSlots == vehicleDef.cargoSlots,
		vehicleId .. " cargoSlots matches Config/Vehicles"
	)
	check(
		detail.offRoadPct == math.floor(vehicleDef.offRoad * 100 + 0.5),
		vehicleId .. " offRoad matches Config/Vehicles"
	)
	check(detail.canTow == vehicleDef.canTow, vehicleId .. " canTow matches Config/Vehicles")
	check(
		detail.canLiftPallets == vehicleDef.canLiftPallets,
		vehicleId .. " canLiftPallets matches Config/Vehicles"
	)
	check(IconSheet.TILES[detail.iconKey] ~= nil, vehicleId .. " iconKey exists in IconSheet.TILES")
	check(detail.stats ~= nil and #detail.stats == 4, vehicleId .. " includes 4 stat bars")
end

-- Specific capability checks for TowTruck, Flatbed, MudCrawler, Forklift.
local towDetail = GarageInspect.buildDetail(Vehicles, "TowTruck", nil)
check(towDetail.iconKey == "Winch", "TowTruck uses Winch icon")
check(towDetail.towRatingText == "Tow Ready", "TowTruck is Tow Ready")
check(
	string.find(towDetail.haulCapabilityText or "", "2 slots", 1, true) ~= nil,
	"TowTruck haul capability shows 2 slots"
)

local flatbedDetail = GarageInspect.buildDetail(Vehicles, "Flatbed", nil)
check(flatbedDetail.iconKey == "Bed", "Flatbed uses Bed icon")
check(flatbedDetail.towRatingText == "Cargo Only", "Flatbed is Cargo Only")
check(
	flatbedDetail.topSpeed == 42 and flatbedDetail.maxCargoWeight == 1400,
	"Flatbed Config numbers"
)

local mudDetail = GarageInspect.buildDetail(Vehicles, "MudCrawler", nil)
check(mudDetail.offRoadPct == 95 and mudDetail.topSpeed == 38, "MudCrawler Config numbers")

local forkliftDetail = GarageInspect.buildDetail(Vehicles, "Forklift", nil)
check(forkliftDetail.iconKey == "Frame", "Forklift uses Frame icon")
check(forkliftDetail.towRatingText == "Pallet Lift", "Forklift shows Pallet Lift")

-- Live upgrades & attributes applied in detail card.
local liveDetail = GarageInspect.buildDetail(Vehicles, "StarterPickup", {
	customName = "Ol' Reliable",
	partSpeed = 1.16,
	partMud = 0.4,
	cargoWeight = 450,
	cargoCapacity = 1200,
	conditionPct = 65,
	towSlowdown = 0.3,
	trailerHitched = true,
	inMud = true,
})
check(liveDetail.status == "ready", "live StarterPickup ready")
check(liveDetail.topSpeed == 64, "live StarterPickup boosted speed")
check(liveDetail.offRoadPct == 80, "live StarterPickup boosted mud rating")
check(liveDetail.maxCargoWeight == 1200, "live StarterPickup trailer/bed capacity")
check(liveDetail.conditionPct == 65, "live StarterPickup condition")
check(
	string.find(liveDetail.towRatingText or "", "30% drag", 1, true) ~= nil,
	"live StarterPickup WinchBumper tow drag reflected"
)
check(
	string.find(liveDetail.subtitle, "Bed: 450 / 1200 lbs (4 slots)", 1, true) ~= nil,
	"live subtitle shows bed weight, capacity, and slots"
)
check(
	string.find(liveDetail.subtitle, "Trailer hitched", 1, true) ~= nil,
	"live subtitle shows hitched state"
)
check(string.find(liveDetail.subtitle, "In mud", 1, true) ~= nil, "live subtitle shows mud state")
check(
	string.find(liveDetail.headerTitle, "Ol' Reliable", 1, true) ~= nil,
	"header title reflects custom nickname"
)

-- 4. Empty & error states.
local emptyNil = GarageInspect.buildDetail(Vehicles, nil, nil)
check(emptyNil.status == "empty", "nil vehicleId returns empty state")
check(emptyNil.emptyMessage == "Spawn or select a truck to inspect", "empty state message exact")
check(IconSheet.TILES[emptyNil.iconKey] ~= nil, "empty state uses valid IconSheet tile")

local emptyBlank = GarageInspect.buildDetail(Vehicles, "", nil)
check(emptyBlank.status == "empty", "blank vehicleId returns empty state")

local errNoConfig = GarageInspect.buildDetail(nil, "StarterPickup", nil)
check(errNoConfig.status == "error", "missing Vehicles config returns error state")
check(
	errNoConfig.errorMessage == "Vehicle data unavailable \u{2014} retry",
	"error state message exact"
)

local errUnknown = GarageInspect.buildDetail(Vehicles, "GhostRig9000", nil)
check(errUnknown.status == "error", "unknown vehicleId returns error state")
check(
	errUnknown.errorMessage == "Vehicle data unavailable \u{2014} retry",
	"unknown vehicle error message exact"
)

local errForced = GarageInspect.buildDetail(Vehicles, "StarterPickup", { errorReason = "timeout" })
check(errForced.status == "error", "forced errorReason returns error state")

-- 5. IconSheet resolution for parts and vehicles + touch target minimum.
for _, slot in Parts.SLOTS do
	local key = GarageInspect.iconForPart(slot)
	check(key == IconSheet.keyForPart(slot), "iconForPart delegates to IconSheet for " .. slot)
	check(IconSheet.TILES[key] ~= nil, "part icon tile exists for " .. slot)
end

for vehicleId, _ in Vehicles do
	local key = GarageInspect.iconForVehicle(vehicleId)
	check(
		key == IconSheet.keyForShopItem(vehicleId, "Vehicle"),
		"iconForVehicle delegates to IconSheet for " .. vehicleId
	)
	check(IconSheet.TILES[key] ~= nil, "vehicle icon tile exists for " .. vehicleId)
end

check(GarageInspect.iconForVehicle(nil) == "Wheel", "nil vehicle icon falls back to Wheel")
check(GarageInspect.MIN_TOUCH_TARGET >= 44, "GarageInspect touch target minimum >= 44 px")

-- 6. Pure statRatio math (0, negative, NaN, midpoint, exact max, > max, non-positive max).
check(GarageInspect.statRatio(0, 100) == 0, "statRatio(0, 100) == 0")
check(GarageInspect.statRatio(-25, 100) == 0, "statRatio(-25, 100) clamps negative to 0")
check(GarageInspect.statRatio(0 / 0, 100) == 0, "statRatio(NaN, 100) safely returns 0")
check(GarageInspect.statRatio(50, 0 / 0) == 0, "statRatio(50, NaN) safely returns 0")
check(GarageInspect.statRatio(50, 0) == 0, "statRatio(50, 0) safely returns 0")
check(GarageInspect.statRatio(50, -10) == 0, "statRatio(50, -10) safely returns 0")
check(GarageInspect.statRatio(50, 100) == 0.5, "statRatio(50, 100) == 0.5 midpoint")
check(GarageInspect.statRatio(100, 100) == 1, "statRatio(100, 100) == 1 exact max")
check(GarageInspect.statRatio(175, 100) == 1, "statRatio(175, 100) clamps > max to 1")

-- 7. Colorblind-safe vs default palette bar colors across low/mid/high thresholds.
local stdLow = GarageInspect.statBarColor(0, false)
local stdMidLow = GarageInspect.statBarColor(0.3, false)
local stdMid = GarageInspect.statBarColor(0.5, false)
local stdHigh = GarageInspect.statBarColor(0.9, false)
check(
	stdLow == UiKit.STANDARD_PALETTE.ERROR
		and stdMidLow == UiKit.STANDARD_PALETTE.WARN_TEXT
		and stdMid == UiKit.STANDARD_PALETTE.INFO_TEXT
		and stdHigh == UiKit.STANDARD_PALETTE.SUCCESS_TEXT,
	"default statBarColor maps low/mid/high to standard semantic tokens"
)
check(
	stdLow ~= stdMidLow and stdMidLow ~= stdMid and stdMid ~= stdHigh and stdLow ~= stdHigh,
	"default statBarColor thresholds are mutually distinct"
)

local cbLow = GarageInspect.statBarColor(0, true)
local cbMidLow = GarageInspect.statBarColor(0.3, true)
local cbMid = GarageInspect.statBarColor(0.5, true)
local cbHigh = GarageInspect.statBarColor(0.9, true)
check(
	cbLow == UiKit.COLORBLIND_PALETTE.ERROR
		and cbMidLow == UiKit.COLORBLIND_PALETTE.WARN_TEXT
		and cbMid == UiKit.COLORBLIND_PALETTE.INFO_TEXT
		and cbHigh == UiKit.COLORBLIND_PALETTE.SUCCESS_TEXT,
	"colorblind-safe statBarColor maps low/mid/high to colorblind semantic tokens"
)
check(
	cbLow ~= cbMidLow and cbMidLow ~= cbMid and cbMid ~= cbHigh and cbLow ~= cbHigh,
	"colorblind-safe statBarColor thresholds are mutually distinct"
)
check(
	cbLow ~= stdLow and cbMidLow ~= stdMidLow and cbMid ~= stdMid and cbHigh ~= stdHigh,
	"colorblind-safe statBarColor differs from standard palette at every threshold"
)
check(GarageInspect.statBarColor(0 / 0, true) == cbLow, "statBarColor safely treats NaN ratio as 0")

-- Client_ColorblindSafe player attribute respected when colorblindSafe param is omitted.
local cbAttr = true
local attrLoad = newServer({}, {
	Players = {
		LocalPlayer = {
			GetAttribute = function(_self: any, key: string)
				if key == "Client_ColorblindSafe" then
					return cbAttr
				end
				return nil
			end,
		},
	},
})
local AttrInspect = attrLoad("GarageInspect")
local AttrUiKit = attrLoad("UiKit")
check(
	AttrInspect.statBarColor(0.9) == AttrUiKit.COLORBLIND_PALETTE.SUCCESS_TEXT,
	"statBarColor reads Client_ColorblindSafe=true from LocalPlayer"
)
cbAttr = false
check(
	AttrInspect.statBarColor(0.9) == AttrUiKit.STANDARD_PALETTE.SUCCESS_TEXT,
	"statBarColor reads Client_ColorblindSafe=false from LocalPlayer"
)

-- 8. buildStatBars for Speed, Haul, and Toughness (VehicleDef, VehicleDetail, edge values).
local pickupBars = GarageInspect.buildStatBars(Vehicles.StarterPickup, false)
local pickupDetailBars =
	GarageInspect.buildStatBars(GarageInspect.buildDetail(Vehicles, "StarterPickup", nil), false)
check(#pickupBars == 3 and #pickupDetailBars == 3, "buildStatBars returns 3 bars")
check(
	pickupBars[1].id == "speed" and pickupBars[2].id == "haul" and pickupBars[3].id == "toughness",
	"buildStatBars ids are speed, haul, toughness"
)
for idx = 1, 3 do
	check(
		pickupBars[idx].ratio == pickupDetailBars[idx].ratio
			and pickupBars[idx].value == pickupDetailBars[idx].value
			and pickupBars[idx].maxValue == pickupDetailBars[idx].maxValue,
		"buildStatBars matches between VehicleDef and VehicleDetail for bar " .. idx
	)
end

local zeroBars = GarageInspect.buildStatBars({ speed = 0, haul = -50, toughness = 0 / 0 }, false)
check(
	zeroBars[1].ratio == 0 and zeroBars[2].ratio == 0 and zeroBars[3].ratio == 0,
	"buildStatBars clamps 0, negative, and NaN to ratio 0"
)
check(
	zeroBars[1].color == stdLow and zeroBars[2].color == stdLow and zeroBars[3].color == stdLow,
	"buildStatBars zero/invalid stats get low color"
)

local midBarsDefault = GarageInspect.buildStatBars({
	speed = GarageInspect.STAT_MAX.speed * 0.5,
	haul = GarageInspect.STAT_MAX.haul * 0.5,
	toughness = GarageInspect.STAT_MAX.toughness * 0.5,
}, false)
local midBarsCb = GarageInspect.buildStatBars({
	speed = GarageInspect.STAT_MAX.speed * 0.5,
	haul = GarageInspect.STAT_MAX.haul * 0.5,
	toughness = GarageInspect.STAT_MAX.toughness * 0.5,
}, true)
check(
	midBarsDefault[1].ratio == 0.5
		and midBarsDefault[2].ratio == 0.5
		and midBarsDefault[3].ratio == 0.5,
	"buildStatBars midpoint values yield 0.5 ratio"
)
check(
	midBarsDefault[1].color == stdMid and midBarsCb[1].color == cbMid,
	"buildStatBars applies colorblindSafe flag to bar color"
)

local exactMaxBars = GarageInspect.buildStatBars({
	speed = GarageInspect.STAT_MAX.speed,
	haul = GarageInspect.STAT_MAX.haul,
	toughness = GarageInspect.STAT_MAX.toughness,
}, true)
local overMaxBars = GarageInspect.buildStatBars({
	speed = GarageInspect.STAT_MAX.speed * 2,
	haul = GarageInspect.STAT_MAX.haul * 2,
	toughness = GarageInspect.STAT_MAX.toughness * 2,
}, true)
for idx = 1, 3 do
	check(exactMaxBars[idx].ratio == 1, "buildStatBars exact max clamps to 1")
	check(overMaxBars[idx].ratio == 1, "buildStatBars > max clamps to 1")
	check(exactMaxBars[idx].color == cbHigh, "buildStatBars exact max uses high color")
	check(exactMaxBars[idx].barSize ~= nil, "buildStatBars provides barSize UDim2")
end

-- 9. Motion.tween wiring in GarageInspect (static & runtime UI fill animation).
local allSources = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
if typeof(allSources) == "table" and typeof(allSources["GarageInspect.luau"]) == "string" then
	local giSrc = allSources["GarageInspect.luau"]
	check(
		string.find(giSrc, "Motion.tween", 1, true) ~= nil,
		"GarageInspect.luau wires stat bar fills through Motion.tween"
	)
	check(
		string.find(giSrc, "TweenService", 1, true) == nil,
		"GarageInspect.luau never touches TweenService directly"
	)
end

local tweenCalls: { { instance: any, info: any, props: { [string]: any } } } = {}
local mockMotion = {
	tween = function(instance: any, info: any, props: { [string]: any })
		table.insert(tweenCalls, { instance = instance, info = info, props = props })
		return nil
	end,
}
local mockTruck = {
	IsA = function(_self: any, className: string)
		return className == "Model"
	end,
	GetAttribute = function(_self: any, key: string)
		if key == "OwnerUserId" then
			return 42
		elseif key == "VehicleType" then
			return "StarterPickup"
		elseif key == "ConditionPct" then
			return 80
		end
		return nil
	end,
}
local mockWorkspace = {
	GetChildren = function()
		return { mockTruck }
	end,
	CurrentCamera = { ViewportSize = { X = 1280, Y = 720 } },
}
local origTweenInfo = TweenInfo
local origUDim2 = UDim2
TweenInfo = {
	new = function(timeSec: number, style: any, dir: any)
		return { Time = timeSec, EasingStyle = style, EasingDirection = dir }
	end,
} :: any
UDim2 = {
	new = function(xs, xo, ys, yo)
		return {
			X = { Scale = xs or 0, Offset = xo or 0 },
			Y = { Scale = ys or 0, Offset = yo or 0 },
		}
	end,
	fromOffset = function(xo: number, yo: number)
		return { X = { Scale = 0, Offset = xo }, Y = { Scale = 0, Offset = yo } }
	end,
	fromScale = function(xs: number, ys: number)
		return { X = { Scale = xs, Offset = 0 }, Y = { Scale = ys, Offset = 0 } }
	end,
} :: any

local uiLoad = newServer({ Motion = mockMotion }, { Workspace = mockWorkspace })
local UiGarage = uiLoad("GarageInspect")
local UiKitUi = uiLoad("UiKit")
local fakePanel = Instance.new("Frame")
local fakeBody = Instance.new("ScrollingFrame")
local fakeTitle = Instance.new("TextLabel")
local fakePlayer = { UserId = 42 }

UiGarage.refreshBody(
	fakePanel,
	fakeBody,
	fakeTitle,
	fakePlayer,
	Vehicles,
	Parts,
	nil,
	nil,
	{},
	{},
	nil,
	nil
)

check(#tweenCalls == 4, "refreshBody triggers Motion.tween for all 4 stat bars")
check(
	tweenCalls[1].info ~= nil and tweenCalls[1].info.Time == 0.28,
	"stat bar Motion.tween uses 0.28s duration"
)
check(
	tweenCalls[1].instance.Size.X.Scale == 0,
	"first render starts stat bar fill at 0 scale before tweening"
)
local expectedSpeedRatio =
	UiGarage.statRatio(Vehicles.StarterPickup.topSpeed, UiGarage.STAT_MAX.speed)
check(
	tweenCalls[1].props.Size.X.Scale == expectedSpeedRatio,
	"first render tweens stat bar fill to target ratio"
)
check(
	tweenCalls[1].props.BackgroundColor3 == UiGarage.statBarColor(expectedSpeedRatio),
	"stat bar Motion.tween updates BackgroundColor3 to semantic bar color"
)

-- Second render starts from prior ratio instead of resetting to 0.
tweenCalls = {}
UiKitUi.setColorblindSafe(true)
UiGarage.refreshBody(
	fakePanel,
	fakeBody,
	fakeTitle,
	fakePlayer,
	Vehicles,
	Parts,
	nil,
	nil,
	{},
	{},
	nil,
	nil
)
check(
	tweenCalls[1].instance.Size.X.Scale == expectedSpeedRatio,
	"subsequent refresh starts stat bar fill at prior ratio"
)
check(
	tweenCalls[1].props.BackgroundColor3 == UiGarage.statBarColor(expectedSpeedRatio, true),
	"subsequent refresh picks up colorblind-safe bar color"
)

-- G55 + Season 1 garage menu quick-open targets (AI_LANES C110-C114).
local buggyDetail = UiGarage.buildDetail(Vehicles, "RecoveryBuggy", nil)
check(
	buggyDetail.status == "ready"
		and buggyDetail.iconKey == IconSheet.keyForVehicle("RecoveryBuggy")
		and buggyDetail.canTow == true
		and buggyDetail.offRoadPct == 70,
	"RecoveryBuggy Garage detail card & icon"
)
local wreckerDetail = UiGarage.buildDetail(Vehicles, "HeavyWrecker", nil)
check(
	wreckerDetail.status == "ready"
		and wreckerDetail.iconKey == IconSheet.keyForVehicle("HeavyWrecker")
		and wreckerDetail.canTow == true
		and wreckerDetail.maxCargoWeight == 700,
	"HeavyWrecker Garage detail card & icon"
)

-- G62 Turntable angle & wear estimate helpers.
check(
	math.abs(UiGarage.turntableAngle(350, 1, true, false) - 18) < 1e-6,
	"turntableAngle advances smoothly and wraps at 360"
)
check(
	UiGarage.turntableAngle(45, 2, true, true) == 45,
	"turntableAngle freezes auto-spin when reducedMotion is active"
)
check(
	UiGarage.turntableAngle(-45, 0, false, false) == 315,
	"turntableAngle wraps negative manual step cleanly"
)
local healthyWear = UiGarage.wearSummary(100, 4500)
check(
	not healthyWear.isWorn and healthyWear.estimatedBill == 0 and healthyWear.speedLossPct == 0,
	"100% condition reports healthy with zero repair bill"
)
local wornWear = UiGarage.wearSummary(20, 50000)
check(
	wornWear.isWorn and wornWear.estimatedBill > 0 and wornWear.speedLossPct > 0,
	"20% condition reports worn estimate and speed loss"
)

-- G69 Touch & mouse drag turntable math & pointer type checks.
check(
	math.abs(UiGarage.turntableDragDelta(150, 300) - 120) < 1e-6,
	"half-width right swipe rotates +120 deg"
)
check(
	math.abs(UiGarage.turntableDragDelta(-75, 300) + 60) < 1e-6,
	"quarter-width left swipe rotates -60 deg"
)
check(
	UiGarage.turntableDragDelta(5000, 300) == 180
		and UiGarage.turntableDragDelta(-5000, 300) == -180,
	"drag delta clamped to [-180, 180]"
)
check(UiGarage.turntableDragDelta(0 / 0, 300) == 0, "NaN drag delta safely returns 0")
check(
	UiGarage.isTurntablePointer(Enum.UserInputType.Touch) == true
		and UiGarage.isTurntablePointer(Enum.UserInputType.MouseButton1) == true
		and UiGarage.isTurntablePointer(Enum.UserInputType.Keyboard) == false,
	"isTurntablePointer accepts Touch and MouseButton1 only"
)
local CLIENT_UI_SRCS = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
if type(CLIENT_UI_SRCS) == "table" and type(CLIENT_UI_SRCS["GarageInspect.luau"]) == "string" then
	local giSrc = CLIENT_UI_SRCS["GarageInspect.luau"]
	check(
		string.find(giSrc, "TurntableViewport", 1, true) ~= nil
			and string.find(giSrc, "isTurntablePointer", 1, true) ~= nil
			and string.find(giSrc, "turntableDragDelta", 1, true) ~= nil,
		"GarageInspect wires touch/pointer drag rotation on TurntableViewport"
	)
	check(
		string.find(giSrc, "wearAccentColor", 1, true) ~= nil
			and string.find(giSrc, "onPaletteChanged", 1, true) ~= nil,
		"GarageInspect uses wearAccentColor and live UiKit.onPaletteChanged refresh"
	)
	local smallCount = 0
	for numStr in string.gmatch(giSrc, "\n%s*(1[0-3])%s*[%)\n]") do
		local n = tonumber(numStr)
		if n and n < 14 then
			smallCount += 1
		end
	end
	check(
		smallCount == 0,
		"G100: GarageInspect has zero <14 px max text constraints on labels/chips/swatches"
	)
	check(
		string.find(giSrc, "connectScrollIntoView", 1, true) ~= nil
			and string.find(giSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true)
				~= nil,
		"G145: GarageInspect connects scrollIntoView and live PreferredTextSize refresh"
	)
	check(
		string.find(giSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(giSrc, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(giSrc, "local P = UiKit.PALETTE", 1, true) == nil
			and string.find(giSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil,
		"G168: GarageInspect enforces UiKit.MIN_BODY_TEXT floor, removes static P cache, and rebinds CurrentCamera"
	)
end

-- G145: PreferredTextSize Largest (1.4x) scales section headers and text constraints in refreshBody.
do
	local created: { { cls: string, inst: any } } = {}
	local origNew = (Instance :: any).new;
	(Instance :: any).new = function(cls: string)
		local obj = origNew(cls)
		table.insert(created, { cls = cls, inst = obj })
		return obj
	end
	local largeLoader = newServer(
		{ Motion = mockMotion },
		{ Workspace = mockWorkspace, GuiService = { PreferredTextSize = "Largest" } }
	)
	local LargeGarage = largeLoader("GarageInspect")
	local largePanel = Instance.new("Frame")
	local largeBody = Instance.new("ScrollingFrame")
	local largeTitle = Instance.new("TextLabel")
	LargeGarage.refreshBody(
		largePanel,
		largeBody,
		largeTitle,
		fakePlayer,
		Vehicles,
		Parts,
		nil,
		nil,
		{},
		{},
		nil,
		nil
	);
	(Instance :: any).new = origNew
	local foundScaledHeader = false
	local foundScaledConstraint = false
	local foundConditionHintCard = false
	local foundConditionHintLabel = false
	local allMinAtLeast14 = true
	for _, rec in created do
		if
			rec.cls == "Frame"
			and rec.inst.Name == "ConditionHintCard"
			and type(rec.inst.Size) == "table"
			and type(rec.inst.Size.Y) == "table"
			and type(rec.inst.Size.Y.Offset) == "number"
			and rec.inst.Size.Y.Offset >= 40
		then
			foundConditionHintCard = true
		elseif
			rec.cls == "TextLabel"
			and rec.inst.Name == "ConditionHintLabel"
			and rec.inst.TextWrapped == true
			and type(rec.inst.TextSize) == "number"
			and rec.inst.TextSize >= 20
		then
			foundConditionHintLabel = true
		elseif
			rec.cls == "TextLabel"
			and type(rec.inst.Size) == "table"
			and type(rec.inst.Size.Y) == "table"
			and type(rec.inst.Size.Y.Offset) == "number"
			and rec.inst.Size.Y.Offset >= 28
		then
			foundScaledHeader = true
		elseif rec.cls == "UITextSizeConstraint" then
			if type(rec.inst.MaxTextSize) == "number" and rec.inst.MaxTextSize >= 19 then
				foundScaledConstraint = true
			end
			if
				type(rec.inst.MaxTextSize) == "number"
				and rec.inst.MaxTextSize >= 14
				and type(rec.inst.MinTextSize) == "number"
				and rec.inst.MinTextSize < 14
			then
				allMinAtLeast14 = false
			end
		end
	end
	check(
		foundScaledHeader and foundScaledConstraint,
		"G145: GarageInspect scales section headers and UITextSizeConstraints at PreferredTextSize Largest (1.4x)"
	)
	check(
		foundConditionHintCard and foundConditionHintLabel and allMinAtLeast14,
		"G168: GarageInspect ConditionHintCard grows for 1.4x wrapped text and keeps MinTextSize >= 14 px"
	)
end

-- G86: wearAccentColor uses WCAG AA semantic palette tokens across standard & colorblind palettes
check(
	UiGarage.wearAccentColor(95, false) == UiKitUi.STANDARD_PALETTE.SUCCESS_TEXT
		and UiGarage.wearAccentColor(55, false) == UiKitUi.STANDARD_PALETTE.WARN_TEXT
		and UiGarage.wearAccentColor(15, false) == UiKitUi.STANDARD_PALETTE.ERROR,
	"wearAccentColor returns standard SUCCESS_TEXT / WARN_TEXT / ERROR across thresholds"
)
check(
	UiGarage.wearAccentColor(95, true) == UiKitUi.COLORBLIND_PALETTE.SUCCESS_TEXT
		and UiGarage.wearAccentColor(55, true) == UiKitUi.COLORBLIND_PALETTE.WARN_TEXT
		and UiGarage.wearAccentColor(15, true) == UiKitUi.COLORBLIND_PALETTE.ERROR,
	"wearAccentColor returns colorblind SUCCESS_TEXT / WARN_TEXT / ERROR across thresholds"
)

local targets = UiGarage.seasonMenuTargets()
check(#targets == 5, "5 Season 1 quick-open menu buttons registered in GarageInspect")
local firedEvents: { [string]: number } = {}
local fakePlayerGui = {}
for _, target in targets do
	fakePlayerGui[target.gui] = {
		[target.event] = {
			Fire = function()
				firedEvents[target.event] = (firedEvents[target.event] or 0) + 1
			end,
		},
	}
	local firedOk = UiGarage.fireToggleEvent(fakePlayerGui, target.gui, target.event)
	check(firedOk and firedEvents[target.event] == 1, "fires " .. target.gui .. "." .. target.event)
end
check(
	not UiGarage.fireToggleEvent(fakePlayerGui, "MissingUi", "ToggleMissing"),
	"missing toggle safe"
)

-- G200: GarageInspect swatch/pill contrast via SkinSwatches.readableTextOn & 1.4x pill/swatch/buyButton headroom
if type(CLIENT_UI_SRCS) == "table" and type(CLIENT_UI_SRCS["GarageInspect.luau"]) == "string" then
	local giSrc = CLIENT_UI_SRCS["GarageInspect.luau"]
	check(
		string.find(giSrc, "SkinSwatches.readableTextOn(entry.color)", 1, true) ~= nil
			and string.find(giSrc, "SkinSwatches.readableTextOn(sk.color)", 1, true) ~= nil
			and string.find(giSrc, "local pillW = math.max(96, UiKit.fontSize(72))", 1, true) ~= nil
			and string.find(
					giSrc,
					"local swatchH = math.max(54, UiKit.fontSize(30) + 18)",
					1,
					true
				)
				~= nil,
		"G200: GarageInspect selects >=4.5:1 foreground on swatches and expands pill/swatch dimensions for 1.4x wrap headroom"
	)
	check(
		string.find(giSrc, "Color3.fromRGB", 1, true) == nil
			and string.find(giSrc, "viewport.BackgroundColor3 = pal.INK", 1, true) ~= nil
			and string.find(giSrc, "viewport.Ambient = pal.MUTED", 1, true) ~= nil
			and string.find(giSrc, "viewport.LightColor = pal.TEXT", 1, true) ~= nil,
		"G226: GarageInspect migrates ViewportFrame background and lighting to live UiKit palette tokens"
	)
end
local ShopCardHelperUi = load("ShopCardHelper")
local m14 = ShopCardHelperUi.mobileMetrics(360, 640, 1.4)
check(
	m14.buyButtonWidth > 96 and m14.compactRowHeight >= 140,
	"G200: ShopCardHelper expands buyButtonWidth and compactRowHeight at 1.4x on 360x640"
)

TweenInfo = origTweenInfo
UDim2 = origUDim2
