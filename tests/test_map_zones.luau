-- Offline tests for MapZones metadata, frontier lock states, and 7-tile map legend (G20).
local load = newServer({}, nil)
local Regions = load("Regions")
local MapZones = load("MapZones")

-- 1. Coverage against all non-secret Regions.list entries (secret regions stay off the map).
local fullOk, missingId = MapZones.hasFullCoverage()
check(
	fullOk and missingId == nil,
	"MapZones covers every non-secret region: " .. tostring(missingId)
)

local visible = MapZones.visibleRegions()
local nonSecretCount = 0
for _, region in Regions.list do
	if region.secret then
		check(MapZones.get(region.id) == nil, "secret region excluded from MapZones: " .. region.id)
	else
		nonSecretCount += 1
		local meta = MapZones.get(region.id)
		check(meta ~= nil, "missing MapZones entry for " .. region.id)
		check(
			typeof(meta.shortTag) == "string" and #meta.shortTag > 0,
			region.id .. " has shortTag"
		)
		check(typeof(meta.iconTag) == "string" and #meta.iconTag > 0, region.id .. " has iconTag")
		check(
			meta.iconFile == ("assets/ui/map/region_" .. region.id .. ".png"),
			region.id .. " iconFile matches convention"
		)
		check(#meta.bandRgb == 3 and #meta.fillRgb == 3, region.id .. " has RGB triplets")
		for _, channel in meta.bandRgb do
			check(channel >= 0 and channel <= 255, region.id .. " bandRgb channel in 0..255")
		end
	end
end
check(#visible == nonSecretCount and nonSecretCount == 7, "exactly 7 non-secret visible regions")

-- 2. lockedOverlay & open state when FrontierOpen is false vs true.
for _, id in { "Westfield", "Ironworks", "PineRidge" } do
	local closedState = MapZones.regionState(id, false)
	local openState = MapZones.regionState(id, true)
	check(closedState.open and not closedState.lockedOverlay, id .. " open when FrontierOpen=false")
	check(openState.open and not openState.lockedOverlay, id .. " open when FrontierOpen=true")
end

-- CrusherQuarry is listed as Regions.OPEN.CrusherQuarry = true (opens when FrontierOpen=true).
local quarryClosed = MapZones.regionState("CrusherQuarry", false)
check(
	not quarryClosed.open and quarryClosed.lockedOverlay,
	"CrusherQuarry shows lockedOverlay when FrontierOpen=false"
)
local quarryOpen = MapZones.regionState("CrusherQuarry", true)
check(
	quarryOpen.open and not quarryOpen.lockedOverlay,
	"CrusherQuarry opens when FrontierOpen=true"
)

-- OldSmokey, Dustbowl, Bogwater stay closed under Regions.OPEN even when FrontierOpen=true.
for _, id in { "OldSmokey", "Dustbowl", "Bogwater" } do
	local sOff = MapZones.regionState(id, false)
	local sOn = MapZones.regionState(id, true)
	check(not sOff.open and sOff.lockedOverlay, id .. " lockedOverlay when FrontierOpen=false")
	check(not sOn.open and sOn.lockedOverlay, id .. " lockedOverlay when FrontierOpen=true")
end

check(MapZones.hasLockedFrontier(false), "hasLockedFrontier true when FrontierOpen=false")
check(MapZones.hasLockedFrontier(true), "hasLockedFrontier true while closed frontier areas exist")

-- 3. Locked overlay descriptor check.
check(
	MapZones.LOCKED_OVERLAY.assetFile == "assets/ui/map/zone_locked_overlay.png",
	"locked overlay file path"
)
check(
	MapZones.LOCKED_OVERLAY.badgeFile == "assets/ui/map/zone_lock_badge.png",
	"locked badge file path"
)
check(#MapZones.LOCKED_OVERLAY.label > 0, "locked overlay has label")

-- 4. 7-tile map legend checks.
local legend = MapZones.legendItems()
check(#legend == 7, "map legend has exactly 7 tiles")
local seenKeys: { [string]: boolean } = {}
for i, item in legend do
	check(typeof(item.key) == "string" and #item.key > 0, "legend[" .. i .. "] has key")
	check(not seenKeys[item.key], "duplicate legend key " .. item.key)
	seenKeys[item.key] = true
	check(typeof(item.label) == "string" and #item.label > 0, item.key .. " has label")
	check(
		item.assetFile == ("assets/ui/map/legend_" .. item.key .. ".png"),
		item.key .. " assetFile matches convention"
	)
	check(#item.swatchRgb == 3, item.key .. " has RGB swatch")
end

-- 5. Waypoint pin & distance readout helpers (G31)
check(MapZones.distanceMeters(0, 0) == 0, "0 studs == 0 m")
check(MapZones.distanceMeters(100, 0) == 28, "100 studs == 28 m")
check(
	MapZones.formatPinDistance(0, 0, 100, 0, "Westfield") == "Pin: Westfield - 28 m",
	"formatPinDistance includes pin label and distance"
)
check(
	MapZones.formatPinDistance(0, 0, 100, 0, nil) == "Pin: 28 m",
	"formatPinDistance handles nil pin label"
)
local cx, cz = MapZones.clampToWorld(999999, -999999)
check(
	cx <= Regions.MAP.maxX and cz >= Regions.MAP.minZ,
	"clampToWorld bounds coordinates inside MAP"
)
check(MapZones.pinPulseScale(1.25, true) == 1, "reducedMotion freezes pin pulse scale to 1")
check(MapZones.pinPulseScale(0.4, false) >= 0.9, "normal mode computes valid pin pulse scale")
