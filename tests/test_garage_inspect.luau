-- Offline tests for GarageInspect detail card building, Config/Vehicles numbers, empty/error states,
-- IconSheet resolution, stats bars, and nickname sanitization (G12 / G26).
local load = newServer({}, nil)
local GarageInspect = load("GarageInspect")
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
