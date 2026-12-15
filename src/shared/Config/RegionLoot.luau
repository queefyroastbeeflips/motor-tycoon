--!strict
-- RegionLoot (map lane, PLANNER item Z): what each region's salvage spawner should roll. Data only. Weights are
-- relative, ids must exist in Config/SalvageObjects (MapAudit checks both). The spawner lives in WorldService
-- (build lane): it should call RegionLoot.pick(Regions.at(x, z).id, rng) instead of cycling a fixed order.
-- Design: Westfield is small stuff you carry, Ironworks adds cabinets (copper), Pine Ridge is mostly wrecks that
-- need the pickup. Wrecks stay rare enough in town that the first hour is not decided by luck.

local RegionLoot = {}

RegionLoot.tables = {
	Westfield = { Appliance = 40, MetalCrate = 45, ElectricalCabinet = 12, CarWreck = 3 },
	Ironworks = { Appliance = 15, MetalCrate = 35, ElectricalCabinet = 35, CarWreck = 15 },
	PineRidge = { Appliance = 10, MetalCrate = 20, ElectricalCabinet = 10, CarWreck = 60 },
	CrusherQuarry = { Appliance = 5, MetalCrate = 40, ElectricalCabinet = 20, CarWreck = 35 },
	OldSmokey = { Appliance = 5, MetalCrate = 30, ElectricalCabinet = 40, CarWreck = 25 },
	Dustbowl = { Appliance = 10, MetalCrate = 20, ElectricalCabinet = 5, CarWreck = 65 },
	Bogwater = { Appliance = 25, MetalCrate = 20, ElectricalCabinet = 10, CarWreck = 45 },
	WhiteoutValley = { Appliance = 10, MetalCrate = 20, ElectricalCabinet = 30, CarWreck = 40 },
} :: { [string]: { [string]: number } }

local EMPTY_TABLE: { [string]: number } = {}
local function tableOf(regionId: string): { [string]: number }
	local byRegion: { [string]: { [string]: number } } = RegionLoot.tables
	return byRegion[regionId] or EMPTY_TABLE
end

-- Same order every call so a seeded Random gives the same rolls on every server.
local function sortedIds(regionId: string): { string }
	local ids = {}
	for id in tableOf(regionId) do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

function RegionLoot.total(regionId: string): number
	local sum = 0
	for _, weight in tableOf(regionId) do
		sum += weight
	end
	return sum
end

-- Share of draws each id should get, 0..1.
function RegionLoot.share(regionId: string, id: string): number
	local total = RegionLoot.total(regionId)
	local weight = tableOf(regionId)[id]
	if total <= 0 or not weight then
		return 0
	end
	return weight / total
end

function RegionLoot.pick(regionId: string, rng: Random): string?
	local total = RegionLoot.total(regionId)
	if total <= 0 then
		return nil
	end
	local roll = rng:NextNumber() * total
	local running = 0
	local last: string? = nil
	for _, id in sortedIds(regionId) do
		running += (RegionLoot.tables[regionId] :: any)[id]
		last = id
		if roll < running then
			return id
		end
	end
	return last
end

-- Counts of n seeded draws, for the audit.
function RegionLoot.sample(regionId: string, n: number, seed: number): { [string]: number }
	local rng = Random.new(seed)
	local counts: { [string]: number } = {}
	for _ = 1, n do
		local id = RegionLoot.pick(regionId, rng)
		if id then
			counts[id] = (counts[id] or 0) + 1
		end
	end
	return counts
end

return RegionLoot
