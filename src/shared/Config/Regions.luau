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
	surface: string?, -- Surface attribute for the region's ground overlay ("Mud", "Sand", "Snow", "Rock")
	secret: boolean?, -- left off the map screen
}

local Regions = {}

-- Ground v2 (Session E): 4,800 x 3,900 studs, room for the six frontier areas.
Regions.MAP = { minX = -2400, maxX = 2400, minZ = -500, maxZ = 3400 }

-- Rectangles with no ground slab under them (pits and gorges). Whatever is built there sits at its own depth.
Regions.HOLES = {
	{ id = "CrusherPit", minX = 70, maxX = 430, minZ = 520, maxZ = 880 },
	{ id = "SlagGorge", minX = 1470, maxX = 1530, minZ = -300, maxZ = 1100 },
}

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
	{
		id = "CrusherQuarry",
		name = "Crusher Quarry",
		center = Vector3.new(250, 0, 700),
		width = 440,
		depth = 440,
		groundColor = Color3.fromRGB(140, 134, 124),
		groundMaterial = Enum.Material.Slate,
		roadColor = Color3.fromRGB(121, 88, 56),
		accent = Color3.fromRGB(226, 178, 40),
		ambientSoundId = "",
		surface = "Rock",
	},
	{
		id = "OldSmokey",
		name = "Old Smokey",
		center = Vector3.new(2000, 0, 600),
		width = 800,
		depth = 900,
		groundColor = Color3.fromRGB(52, 48, 48),
		groundMaterial = Enum.Material.Basalt,
		roadColor = Color3.fromRGB(121, 88, 56),
		accent = Color3.fromRGB(255, 110, 30),
		ambientSoundId = "",
		surface = "Rock",
	},
	{
		id = "Dustbowl",
		name = "The Dustbowl",
		center = Vector3.new(-2000, 0, 400),
		width = 800,
		depth = 900,
		groundColor = Color3.fromRGB(196, 168, 112),
		groundMaterial = Enum.Material.Sand,
		roadColor = Color3.fromRGB(150, 116, 74),
		accent = Color3.fromRGB(190, 120, 60),
		ambientSoundId = "",
		surface = "Sand",
	},
	{
		id = "Bogwater",
		name = "Bogwater",
		center = Vector3.new(1100, 0, 2500),
		width = 700,
		depth = 700,
		groundColor = Color3.fromRGB(70, 74, 52),
		groundMaterial = Enum.Material.Mud,
		roadColor = Color3.fromRGB(96, 70, 44),
		accent = Color3.fromRGB(150, 200, 90),
		ambientSoundId = "",
		surface = "Mud",
	},
	{
		id = "WhiteoutValley",
		name = "Whiteout Valley",
		center = Vector3.new(0, 0, 3000),
		width = 1400,
		depth = 800,
		groundColor = Color3.fromRGB(236, 240, 244),
		groundMaterial = Enum.Material.Snow,
		roadColor = Color3.fromRGB(200, 206, 214),
		accent = Color3.fromRGB(120, 180, 230),
		ambientSoundId = "",
		surface = "Snow",
		secret = true,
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

-- UPDATE1_SPECS U6: which unfinished areas may open when the server flag "frontier" is on. The flag is the master
-- switch (off = every area here stays closed); this list says which areas it opens. Update 1 opens only the Quarry.
-- Old Smokey opens in Update 2, the Dustbowl in Season 1. Whiteout Valley is secret and never opens through this.
Regions.OPEN = {
	CrusherQuarry = true,
	OldSmokey = false,
	Dustbowl = false,
	Bogwater = false,
	WhiteoutValley = false,
} :: { [string]: boolean }

-- True when the area is open to players. Areas not in the frontier list (the launch regions) are always open.
function Regions.areaOpen(id: string, frontierOn: boolean): boolean
	local listed = Regions.OPEN[id]
	if listed == nil then
		return true
	end
	return frontierOn and listed
end

function Regions.inMap(x: number, z: number, margin: number?): boolean
	local m = margin or 0
	local map = Regions.MAP
	return x >= map.minX + m and x <= map.maxX - m and z >= map.minZ + m and z <= map.maxZ - m
end

return Regions
