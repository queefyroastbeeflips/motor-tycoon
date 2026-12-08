--!strict
-- RegionSpawnService (docs/ECONOMY_CHECK.md E2, the launch blocker): fills the map lane's salvage spots
-- (World/SalvageSpots: Parts tagged "SalvageSpot" with Region, Kind "Small"/"Wreck" and Level) with salvage, once each.
-- Wreck spots get a Car Wreck; Small spots roll their region's mix (RegionLoot.tables minus wrecks, or the open
-- country fallback in Config/RegionEconomy). After that SalvageService respawns every object in place on its own timer,
-- so this service never runs a loop. Areas behind the frontier barrier wait until Workspace FrontierOpen is true.
-- Each object keeps its spot's region as SpawnRegion, which sets its pay (RegionEconomy richness and extras).
-- Off unless Flags.regionSpawner.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Flags = require(script.Parent.Parent.Flags)
local RegionEconomy = require(ReplicatedStorage.Shared.Config.RegionEconomy)
local RegionLoot = require(ReplicatedStorage.Shared.Config.RegionLoot)
local WorldService = require(script.Parent.WorldService)

local RegionSpawnService = {}

local TAG = "SalvageSpot"

local filled: { [Instance]: Model } = {}
local folder: Folder? = nil

local function fill(spot: Instance)
	if filled[spot] or not spot:IsA("BasePart") or not folder then
		return
	end
	local region = spot:GetAttribute("Region")
	if
		typeof(region) ~= "string"
		or not RegionEconomy.spotOpen(region, Workspace:GetAttribute("FrontierOpen") == true)
	then
		return
	end
	local level = spot:GetAttribute("Level")
	local y = if typeof(level) == "number" then level else 0
	local typeId = RegionEconomy.spotType(
		region,
		spot:GetAttribute("Kind"),
		RegionLoot.tables[region],
		math.random()
	)
	local position = Vector3.new(spot.Position.X, y, spot.Position.Z)
	local ok, model = pcall(WorldService.spawnSalvage, typeId, position, folder)
	if not ok then
		warn(
			"[RegionSpawn] could not fill "
				.. tostring(spot:GetAttribute("SpotId"))
				.. ": "
				.. tostring(model)
		)
		return
	end
	model:SetAttribute("SpawnRegion", region)
	model:SetAttribute("SpotId", spot:GetAttribute("SpotId"))
	filled[spot] = model
end

local function fillAll()
	for _, spot in CollectionService:GetTagged(TAG) do
		fill(spot)
	end
end

-- How many spots hold salvage, by region (for the Studio dev hook and tests).
function RegionSpawnService.counts(): { [string]: number }
	local out: { [string]: number } = {}
	for spot in filled do
		local region = tostring(spot:GetAttribute("Region"))
		out[region] = (out[region] or 0) + 1
	end
	return out
end

function RegionSpawnService.start()
	if not Flags.enabled("regionSpawner") then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "RegionSalvage"
	f.Parent = Workspace
	folder = f
	fillAll()
	local parts: { string } = {}
	for region, n in RegionSpawnService.counts() do
		table.insert(parts, region .. " " .. n)
	end
	table.sort(parts)
	print(
		"[RegionSpawn] filled "
			.. (if #parts > 0 then table.concat(parts, ", ") else "no spots (map not built?)")
	)
	CollectionService:GetInstanceAddedSignal(TAG):Connect(fill)
	Workspace:GetAttributeChangedSignal("FrontierOpen"):Connect(fillAll)
end

return RegionSpawnService
