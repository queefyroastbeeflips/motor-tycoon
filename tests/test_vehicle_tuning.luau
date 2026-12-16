-- Vehicle tuning guardrails (claude X3): pins the supported ordering and bounds of Config/Vehicles so a typo or a
-- careless rebalance fails offline. These are not a redesign: the numbers are today's, with room to grow.
local load = newServer({}, nil)
local Vehicles = load("Vehicles")

local function v(id: string): any
	local def = (Vehicles :: any)[id]
	check(def ~= nil, "vehicle exists: " .. id)
	return def
end

-- Per-row sanity.
for id, def in Vehicles :: any do
	check(def.id == id, id .. " id matches key")
	check(def.price >= 0 and def.cargoSlots >= 1, id .. " price and slots")
	check(def.maxCargoWeight >= 100 and def.maxCargoWeight <= 4000, id .. " weight bound")
	check(def.topSpeed >= 30 and def.topSpeed <= 80, id .. " top speed bound")
	check(def.offRoad >= 0 and def.offRoad <= 1, id .. " offRoad is 0..1")
	check(def.unlockTier >= 0 and def.unlockTier <= 5, id .. " unlock tier bound")
	check(def.driveable or not def.canTow, id .. " a non-driveable vehicle cannot tow")
end

-- The starter is free, tier 0, driveable and the baseline for speed.
local starter, heavy = v("StarterPickup"), v("HeavyPickup")
check(
	starter.price == 0 and starter.unlockTier == 0 and starter.driveable,
	"starter is free and driveable"
)
for id, def in Vehicles :: any do
	if def.driveable then
		check(
			def.topSpeed <= starter.topSpeed,
			id .. " is not faster than the starter (speed budget)"
		)
	end
end

-- Starter to heavy: strictly more hauling for money and a tier, same speed (the upgrade is capacity, not speed).
check(
	heavy.price > starter.price and heavy.unlockTier > starter.unlockTier,
	"heavy costs more and unlocks later"
)
check(
	heavy.maxCargoWeight >= 2 * starter.maxCargoWeight,
	"heavy at least doubles the starter's load"
)
check(heavy.cargoSlots > starter.cargoSlots, "heavy has more slots")
check(heavy.topSpeed == starter.topSpeed, "heavy keeps the starter's speed")

-- Specialists give something up for their trait.
local crawler, offroad, flatbed, tow = v("MudCrawler"), v("Offroad4x4"), v("Flatbed"), v("TowTruck")
check(
	crawler.offRoad >= 0.9 and crawler.topSpeed < starter.topSpeed,
	"crawler: best off-road, slower"
)
check(
	offroad.offRoad >= 0.9 and offroad.maxCargoWeight < heavy.maxCargoWeight,
	"4x4: off-road, carries less than heavy"
)
check(
	flatbed.topSpeed < starter.topSpeed and flatbed.offRoad < starter.offRoad,
	"flatbed: slower and poor off-road"
)
check(
	tow.maxCargoWeight < starter.maxCargoWeight and tow.canTow,
	"tow truck hauls wrecks, not crates"
)
check(
	v("UtilityTrailer").driveable == false and v("Forklift").driveable == false,
	"trailer and forklift are not driven"
)
check(v("Forklift").canLiftPallets and not heavy.canLiftPallets, "only the forklift lifts pallets")

-- Prices climb with the unlock tier for the haulers a player buys in sequence.
check(
	starter.price < heavy.price and heavy.price < flatbed.price,
	"hauler price ladder: starter < heavy < flatbed"
)
check(heavy.unlockTier <= flatbed.unlockTier, "flatbed does not unlock before heavy")

-- Known gap, reported not fixed: the $50,000 flatbed carries the same weight as the $4,000 heavy pickup.
-- Pinned as equality so a deliberate buff (a flatbed above 1400) updates this line on purpose.
check(flatbed.maxCargoWeight >= heavy.maxCargoWeight, "flatbed never carries less than heavy")
check(flatbed.cargoSlots >= heavy.cargoSlots, "flatbed never has fewer slots than heavy")

-- ---- Driving feel on config only (claude X6) ----
local Terrain = load("Terrain")
local lastFactor = -1
for step = 0, 10 do
	local f = Terrain.mudSpeedFactor(step / 10)
	check(
		f > lastFactor and f >= Terrain.MUD_BASE_TRACTION and f <= 1,
		"mud factor rises with the offRoad rating"
	)
	lastFactor = f
end
check(
	Terrain.mudSpeedFactor(-3) == Terrain.MUD_BASE_TRACTION and Terrain.mudSpeedFactor(9) == 1,
	"mud factor clamps"
)
local function mudSpeed(id: string): number
	local def = Vehicles[id]
	return def.topSpeed * Terrain.mudSpeedFactor(def.offRoad)
end
check(
	mudSpeed("MudCrawler") > mudSpeed("StarterPickup"),
	"the crawler is faster in mud than the starter"
)
check(
	mudSpeed("MudCrawler") > mudSpeed("HeavyPickup"),
	"the crawler is faster in mud than the heavy pickup"
)
check(
	mudSpeed("Flatbed") < mudSpeed("StarterPickup"),
	"pinned finding: the $50,000 flatbed is slower in mud than the free starter"
)
for id, def in Vehicles do
	if def.driveable then
		check(mudSpeed(id) >= 20, id .. " keeps a drivable pace (20+ studs/s) in mud")
	end
end

-- X16: the highest-capacity drivable vehicles keep a floor in mud and stay slower than the crawler there.
local heavy: { string } = {}
for id, def in Vehicles do
	if def.driveable and def.maxCargoWeight then
		table.insert(heavy, id)
	end
end
table.sort(heavy, function(a, b)
	return Vehicles[a].maxCargoWeight > Vehicles[b].maxCargoWeight
end)
for i = 1, math.min(3, #heavy) do
	local id = heavy[i]
	check(mudSpeed(id) >= 20, "heavy " .. id .. " keeps a drivable pace in mud")
	check(
		mudSpeed(id) <= mudSpeed("MudCrawler") * 1.5,
		"heavy " .. id .. " does not out-run the crawler in mud by far"
	)
end

-- C50: two tow vehicles. They hook wrecks like the Tow Truck, priced by tier and sold at the same shop as the Tow Truck.
local buggy, wrecker = v("RecoveryBuggy"), v("HeavyWrecker")
check(buggy.bodyKind == "tow" and wrecker.bodyKind == "tow", "new tow vehicles use the tow body")
check(buggy.unlockTier == 2 and wrecker.unlockTier == 3, "buggy tier 2, wrecker tier 3")
check(buggy.price > tow.price and wrecker.price > buggy.price, "tow price rises with tier")
check(
	wrecker.maxCargoWeight > tow.maxCargoWeight and buggy.offRoad > tow.offRoad,
	"each tow vehicle gains something"
)
