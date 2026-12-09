--!strict
-- Plates (map lane): the license plate hunt. Small glowing plates hidden around the frontier, each a Part tagged
-- "Plate" with attributes PlateId (P01..), PlateName, PlateHint and Region. Pickup, storage per profile and the
-- Codex page are a HOOK for the build lane (server validated, once per profile): this module only places them.
-- Thirty are placed so far; the last ten belong in Westfield, Ironworks and Pine Ridge once those are walked by eye.
-- Docs: MAP_FUN_PLAN.md ("The 40 license plates").

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local Plates = {}

type Spot = {
	id: string,
	name: string,
	region: string,
	hint: string,
	x: number,
	z: number,
	y: number?,
}

local SPOTS: { Spot } = {
	{
		id = "P01",
		name = "Pit Floor",
		region = "Crusher Quarry",
		hint = "Down the haul ramp, under the bridge.",
		x = 190,
		z = 620,
		y = -46.8,
	},
	{
		id = "P02",
		name = "Quarry Rim",
		region = "Crusher Quarry",
		hint = "Walk the edge before you drive it.",
		x = 300,
		z = 508,
	},
	{
		id = "P03",
		name = "Toll Deck",
		region = "Slag Gorge",
		hint = "Rusty Mile Bridge pays in more than coins.",
		x = 1500,
		z = 400,
	},
	{
		id = "P04",
		name = "Gorge West Rim",
		region = "Slag Gorge",
		hint = "The slag glows brighter from up here.",
		x = 1455,
		z = -250,
	},
	{
		id = "P05",
		name = "Gorge East Rim",
		region = "Slag Gorge",
		hint = "Far end of the gorge, away from the road.",
		x = 1545,
		z = 1050,
	},
	{
		id = "P06",
		name = "Summit Rim",
		region = "Old Smokey",
		hint = "The top step of the mountain.",
		x = 2090,
		z = 600,
		y = 201.2,
	},
	{
		id = "P07",
		name = "Smelter Back Lot",
		region = "Old Smokey",
		hint = "Behind the smelter, where the trucks do not go.",
		x = 2000,
		z = 140,
	},
	{
		id = "P08",
		name = "Smokey East Foot",
		region = "Old Smokey",
		hint = "The side of the volcano nobody drives.",
		x = 2330,
		z = 600,
	},
	{
		id = "P09",
		name = "Water Tower",
		region = "Dustbowl",
		hint = "Climb the town's tallest thing.",
		x = -2120,
		z = 470,
	},
	{
		id = "P10",
		name = "Windmill",
		region = "Dustbowl",
		hint = "Wind still turns it. Wait for the blades.",
		x = -2000,
		z = 470,
	},
	{
		id = "P11",
		name = "Chapel Roof",
		region = "Dustbowl",
		hint = "End of Main Street, up top.",
		x = -2350,
		z = 400,
	},
	{
		id = "P12",
		name = "Boulder Ridge",
		region = "Dustbowl",
		hint = "Where the road bends back on itself.",
		x = -1800,
		z = 700,
	},
	{
		id = "P13",
		name = "Dead End",
		region = "Dustbowl",
		hint = "Past the last dead tree.",
		x = -2300,
		z = 600,
	},
	{
		id = "P14",
		name = "Stilt Shack",
		region = "Bogwater",
		hint = "Dry feet, finally.",
		x = 1290,
		z = 2620,
	},
	{
		id = "P15",
		name = "Bog Middle",
		region = "Bogwater",
		hint = "Dead center of the bog.",
		x = 1100,
		z = 2500,
	},
	{
		id = "P16",
		name = "Far Pond",
		region = "Bogwater",
		hint = "Follow the fireflies at night.",
		x = 1350,
		z = 2750,
	},
	{
		id = "P17",
		name = "Bog West",
		region = "Bogwater",
		hint = "Where the planks stop.",
		x = 850,
		z = 2300,
	},
	{
		id = "P18",
		name = "Lodge Roof",
		region = "Whiteout Valley",
		hint = "Snow piles up on top.",
		x = 200,
		z = 3180,
	},
	{
		id = "P19",
		name = "Frost Gate",
		region = "Whiteout Valley",
		hint = "Just inside the Frost Gate.",
		x = 0,
		z = 2640,
	},
	{
		id = "P20",
		name = "Frozen Lake",
		region = "Whiteout Valley",
		hint = "Slippery, so take it slow.",
		x = 0,
		z = 3000,
	},
	{
		id = "P21",
		name = "Snowbound Drift",
		region = "Whiteout Valley",
		hint = "The far west drifts.",
		x = -450,
		z = 3250,
	},
	{
		id = "P22",
		name = "Fire Lookout",
		region = "Pine Ridge",
		hint = "Twenty-two steps up.",
		x = -1180,
		z = 1640,
	},
	{
		id = "P23",
		name = "Ridge Sawmill",
		region = "Pine Ridge",
		hint = "Where the logs end up.",
		x = -640,
		z = 1110,
	},
	{
		id = "P24",
		name = "Deer Meadow",
		region = "Pine Ridge",
		hint = "They will not mind.",
		x = -980,
		z = 1240,
	},
	{
		id = "P25",
		name = "Iron Crane",
		region = "Ironworks",
		hint = "Top of the big crane.",
		x = 1330,
		z = 1560,
	},
	{
		id = "P26",
		name = "Smokestacks",
		region = "Ironworks",
		hint = "Hot air, cold metal.",
		x = 1480,
		z = 1500,
	},
	{
		id = "P27",
		name = "West Edge",
		region = "The Rim",
		hint = "The map ends here. The plate does not.",
		x = -2350,
		z = -400,
	},
	{
		id = "P28",
		name = "East Edge",
		region = "The Rim",
		hint = "Other side of the world.",
		x = 2350,
		z = -400,
	},
	{
		id = "P29",
		name = "North Edge",
		region = "The Rim",
		hint = "Colder than it looks.",
		x = 0,
		z = 3380,
	},
	{
		id = "P30",
		name = "South West Corner",
		region = "The Rim",
		hint = "Nobody comes out this far.",
		x = -2300,
		z = 3300,
	},
}

local PLATE_COLOR = Color3.fromRGB(255, 214, 64)

local built: { { part: Part, region: string } } = {}

-- Regions that are still frontier. Their plates are hidden while Flags "frontier" is off (Q30).
local FRONTIER_REGIONS = {
	["Crusher Quarry"] = true,
	["Slag Gorge"] = true,
	["Old Smokey"] = true,
	["Dustbowl"] = true,
	["Bogwater"] = true,
	["Whiteout Valley"] = true,
	["The Rim"] = true,
}

-- Plate region names that belong to a Config/Regions area (UPDATE1_SPECS U6). Anything not listed stays hidden.
local AREA_OF = {
	["Crusher Quarry"] = "CrusherQuarry",
	["Old Smokey"] = "OldSmokey",
	Dustbowl = "Dustbowl",
	Bogwater = "Bogwater",
}

function Plates.setFrontierOpen(frontierOn: boolean)
	for _, entry in built do
		if FRONTIER_REGIONS[entry.region] then
			local area = AREA_OF[entry.region]
			local open = frontierOn and area ~= nil and Regions.areaOpen(area, true)
			entry.part.Transparency = if open then 0 else 1
			entry.part.CanTouch = open
			entry.part.CanQuery = open
			if open then
				CollectionService:AddTag(entry.part, "Plate")
			else
				CollectionService:RemoveTag(entry.part, "Plate")
			end
		end
	end
end

function Plates.build(map: Instance)
	local folder = Kit.folder(map, "Plates")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	for _, spot in SPOTS do
		local y = spot.y
		if y == nil then
			local hit =
				Workspace:Raycast(Vector3.new(spot.x, 400, spot.z), Vector3.new(0, -800, 0), params)
			y = if hit then hit.Position.Y + 1.0 else 1.0
		end
		local yaw = math.rad((spot.x * 7 + spot.z * 3) % 360)
		local plate = Props.part(
			folder,
			"Plate_" .. spot.id,
			Vector3.new(3.2, 0.4, 1.7),
			CFrame.new(spot.x, y, spot.z) * CFrame.Angles(0, yaw, 0),
			PLATE_COLOR,
			{ query = true, shadow = false, material = Enum.Material.Neon }
		)
		plate.CanTouch = true
		plate:SetAttribute("PlateId", spot.id)
		plate:SetAttribute("PlateName", spot.name)
		plate:SetAttribute("PlateHint", spot.hint)
		plate:SetAttribute("Region", spot.region)
		CollectionService:AddTag(plate, "Plate")
		table.insert(built, { part = plate, region = spot.region })
	end
end

return Plates
