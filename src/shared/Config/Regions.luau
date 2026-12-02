--!strict
-- Regions: the three launch regions and the map bounds (map lane, docs/MAP_LANE.md, docs/WORLD_LAYOUT.md).
-- World axes: +X is east, +Z is north. Westfield (spawn, yards at z -240..-96) sits south-center, so
-- Ironworks is north-east and Pine Ridge north-west. The whole map is 3000 x 3000 studs; ground is y = 0.

export type Region = {
	id: string,
	name: string,
	center: Vector3, -- y is always 0
	width: number, -- size along X
	depth: number, -- size along Z
	groundColor: Color3,
	groundMaterial: Enum.Material,
	roadColor: Color3,
	accent: Color3,
	ambientSoundId: string, -- slot for M7; empty until real audio is chosen
}

local Regions = {}

Regions.MAP = { minX = -1500, maxX = 1500, minZ = -500, maxZ = 2500 }

-- Ground used outside every region.
Regions.WILDERNESS = {
	id = "Wilderness",
	name = "Open Country",
	groundColor = Color3.fromRGB(128, 140, 92),
	groundMaterial = Enum.Material.Grass,
}

Regions.list = {
	{
		id = "Westfield",
		name = "Westfield",
		center = Vector3.new(0, 0, -20),
		width = 640,
		depth = 640,
		groundColor = Color3.fromRGB(116, 146, 90),
		groundMaterial = Enum.Material.Grass,
		roadColor = Color3.fromRGB(78, 80, 84),
		accent = Color3.fromRGB(70, 90, 160),
		ambientSoundId = "",
	},
	{
		id = "Ironworks",
		name = "Ironworks District",
		center = Vector3.new(900, 0, 1300),
		width = 900,
		depth = 700,
		groundColor = Color3.fromRGB(104, 106, 110),
		groundMaterial = Enum.Material.Concrete,
		roadColor = Color3.fromRGB(62, 64, 68),
		accent = Color3.fromRGB(200, 120, 40),
		ambientSoundId = "",
	},
	{
		id = "PineRidge",
		name = "Pine Ridge",
		center = Vector3.new(-850, 0, 1350),
		width = 1000,
		depth = 1000,
		groundColor = Color3.fromRGB(58, 92, 54),
		groundMaterial = Enum.Material.Grass,
		roadColor = Color3.fromRGB(72, 72, 74),
		accent = Color3.fromRGB(120, 85, 50),
		ambientSoundId = "",
	},
} :: { Region }

function Regions.contains(region: Region, x: number, z: number): boolean
	return math.abs(x - region.center.X) <= region.width / 2
		and math.abs(z - region.center.Z) <= region.depth / 2
end

-- The region a world position is in, or nil in open country.
function Regions.at(x: number, z: number): Region?
	for _, region in Regions.list do
		if Regions.contains(region, x, z) then
			return region
		end
	end
	return nil
end

function Regions.get(id: string): Region?
	for _, region in Regions.list do
		if region.id == id then
			return region
		end
	end
	return nil
end

function Regions.inMap(x: number, z: number, margin: number?): boolean
	local m = margin or 0
	local map = Regions.MAP
	return x >= map.minX + m and x <= map.maxX - m and z >= map.minZ + m and z <= map.maxZ - m
end

return Regions
