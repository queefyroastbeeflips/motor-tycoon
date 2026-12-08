--!strict
-- Westfield: the starter town (map lane M2). Everything here is decor around the existing gray-box hubs, which
-- WorldService still builds and owns (the dealer, shops, garage, boards and stations are NOT moved).
--   * a building facade with a real sign behind each of the five shop-row hubs
--   * sidewalks along HubStreet, lamp posts that glow at night, a fuel station with a canopy and two pumps
--   * oil drums and tires by the Starter Garage, and "WESTFIELD" signs at both Main Street gates
-- Roads (HubStreet, TownSpine, GarageRoad, YardRing, YardMiddle) are data in Config/Roads and are built by
-- World/Roads. Buildings go under Map.Buildings (MapAudit checks them against yards, roads and hubs); small
-- decor goes under Map.Props.

local Props = require(script.Parent.Props)
local HubDetail = require(script.Parent.HubDetail)
local TownFurniture = require(script.Parent.TownFurniture)
local ShopDetail = require(script.Parent.ShopDetail)

local Westfield = {}

type Shop = { id: string, name: string, x: number, width: number, color: Color3 }

-- x matches the makeShop / makeDealer calls in WorldService. Buildings sit just behind the stands (stands end
-- at z -26, buildings span z -24..-10) and keep 1 stud clear of the TownSpine (x 7..17).
local SHOPS: { Shop } = {
	{
		id = "MillersHardware",
		name = "Miller's Hardware",
		x = -50,
		width = 22,
		color = Color3.fromRGB(150, 92, 66),
	},
	{
		id = "IronworksEquipment",
		name = "Ironworks Equipment",
		x = -25,
		width = 22,
		color = Color3.fromRGB(110, 118, 128),
	},
	{
		id = "LocalScrapDealer",
		name = "Local Scrap Dealer",
		x = 0,
		width = 12,
		color = Color3.fromRGB(88, 128, 92),
	},
	{
		id = "CountyTrailerSales",
		name = "County Trailer Sales",
		x = 27,
		width = 18,
		color = Color3.fromRGB(176, 150, 96),
	},
	{
		id = "WestfieldMotors",
		name = "Westfield Motors",
		x = 50,
		width = 22,
		color = Color3.fromRGB(96, 112, 160),
	},
}

local BUILDING_Z = -17 -- centre; depth 14 gives z -24..-10
local BUILDING_DEPTH = 14
local BUILDING_HEIGHT = ShopDetail.HEIGHT

local DARK = Color3.fromRGB(38, 42, 48)
local WHITE = Color3.fromRGB(245, 245, 240)
local GLASS = Color3.fromRGB(150, 190, 210)

local function buildShop(buildings: Instance, shop: Shop)
	local model = Instance.new("Model")
	model.Name = "Building_" .. shop.id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local front = BUILDING_Z - BUILDING_DEPTH / 2 -- -24, the face toward the street
	Props.part(
		model,
		"Body",
		Vector3.new(shop.width, BUILDING_HEIGHT, BUILDING_DEPTH),
		CFrame.new(shop.x, BUILDING_HEIGHT / 2, BUILDING_Z),
		shop.color,
		{ collide = true, query = true, material = Enum.Material.Brick }
	)
	Props.part(
		model,
		"Roof",
		Vector3.new(shop.width + 1, 1, BUILDING_DEPTH + 1),
		CFrame.new(shop.x, BUILDING_HEIGHT + 0.5, BUILDING_Z),
		DARK,
		{ collide = true, query = true, material = Enum.Material.Concrete }
	)
	-- Door and two windows on the street face (thin, no collision).
	Props.part(model, "Door", Vector3.new(3, 6.5, 0.3), CFrame.new(shop.x, 3.25, front - 0.1), DARK)
	local windowX = shop.width / 2 - 2.5
	for _, side in { -1, 1 } do
		Props.part(
			model,
			"Window",
			Vector3.new(3, 3, 0.3),
			CFrame.new(shop.x + side * windowX, 4.5, front - 0.1),
			GLASS,
			{ material = Enum.Material.Glass }
		)
	end
	-- The real sign, text matching the shop (and the hub label) in front of it.
	Props.sign(
		model,
		"Sign",
		shop.name,
		Vector3.new(shop.width - 2, 2.4, 0.4),
		Vector3.new(shop.x, BUILDING_HEIGHT - 2.4, front - 0.2),
		Vector3.new(0, 0, -1),
		DARK,
		WHITE
	)
	model.Parent = buildings
end

local function buildSidewalks(props: Instance)
	local concrete = Color3.fromRGB(172, 172, 168)
	local function walk(name: string, x0: number, x1: number, z: number, depth: number)
		Props.part(
			props,
			name,
			Vector3.new(x1 - x0, 0.3, depth),
			CFrame.new((x0 + x1) / 2, 0.15, z),
			concrete,
			{ material = Enum.Material.Concrete }
		)
	end
	-- Shop side (z -38..-34), split around the TownSpine (x 7..17).
	walk("Sidewalk_ShopsWest", -70, 7, -36, 4)
	walk("Sidewalk_ShopsEast", 17, 70, -36, 4)
	-- Board side (z -53..-50).
	walk("Sidewalk_BoardsWest", -70, 7, -51.5, 3)
	walk("Sidewalk_BoardsEast", 17, 70, -51.5, 3)
end

local function buildLamps(props: Instance)
	for _, x in { -62, -38, -14, 38, 62 } do
		Props.lamp(props, Vector3.new(x, 0, -36)) -- shop-side sidewalk
		Props.lamp(props, Vector3.new(x, 0, -51.5)) -- board-side sidewalk
	end
	for _, x in { -30, 30, 80 } do
		Props.lamp(props, Vector3.new(x, 0, 19)) -- north of GarageRoad
	end
end

-- Westfield Fuel: pad, canopy on four pillars, two pumps, a fascia sign. Footprint x 118..138, z -2..6, which
-- stays 1.5 studs clear of GarageRoad (z 7.5..16.5) and 11 studs east of the salvage ring object at (105, 0)
-- (MapAudit failed the first try, x 104..124 covered it).
local function buildFuelStation(buildings: Instance, props: Instance)
	local model = Instance.new("Model")
	model.Name = "Building_WestfieldFuel"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local concrete = Color3.fromRGB(150, 150, 148)
	local red = Color3.fromRGB(190, 55, 50)

	Props.part(
		props,
		"FuelPad",
		Vector3.new(22, 0.3, 10),
		CFrame.new(128, 0.15, 2),
		concrete,
		{ material = Enum.Material.Concrete }
	)
	for _, px in { 119.5, 136.5 } do
		for _, pz in { -1, 5 } do
			Props.part(
				model,
				"Pillar",
				Vector3.new(1, 9, 1),
				CFrame.new(px, 4.5, pz),
				WHITE,
				{ collide = true, query = true }
			)
		end
	end
	Props.part(
		model,
		"Canopy",
		Vector3.new(20, 1, 8),
		CFrame.new(128, 9.5, 2),
		red,
		{ collide = true, query = true }
	)
	for _, x in { 123, 133 } do
		Props.part(
			model,
			"Pump",
			Vector3.new(1.6, 4, 1.2),
			CFrame.new(x, 2, 2),
			Color3.fromRGB(220, 220, 220),
			{ collide = true, query = true }
		)
	end
	Props.sign(
		model,
		"Sign",
		"Westfield Fuel",
		Vector3.new(16, 1.6, 0.3),
		Vector3.new(128, 9.5, 6.2),
		Vector3.new(0, 0, 1),
		DARK,
		WHITE
	)
	model.Parent = buildings
end

-- Oil drums and a tire stack next to the Starter Garage (x 40..50, z -3..3). Clear of the pickup delivery
-- spot (45, 22) and of GarageRoad.
local function buildGarageProps(props: Instance)
	local drum = Color3.fromRGB(60, 90, 140)
	for i, z in { -2, 0.5, 3 } do
		Props.cylinder(
			props,
			"OilDrum" .. i,
			3,
			2.2,
			Vector3.new(37, 0, z),
			drum,
			{ collide = true }
		)
	end
	local rubber = Color3.fromRGB(30, 30, 32)
	for i = 0, 2 do
		local tire = Props.cylinder(
			props,
			"Tire" .. (i + 1),
			0.9,
			3,
			Vector3.new(54, i * 0.9, 1),
			rubber,
			{ collide = true }
		)
		tire.Material = Enum.Material.Plastic
	end
end

-- "WESTFIELD" at both Main Street gates, facing traffic that drives toward town.
local function buildGateSigns(props: Instance)
	local function gate(name: string, x: number, outward: Vector3)
		-- The sign face is 14 long along z; posts stand at its two ends.
		for _, dz in { -7, 7 } do
			Props.cylinder(
				props,
				name .. "_Post",
				8,
				0.8,
				Vector3.new(x, 0, -66 + dz),
				Color3.fromRGB(70, 70, 74),
				{ collide = true }
			)
		end
		Props.sign(
			props,
			name,
			"WESTFIELD",
			Vector3.new(14, 3.4, 0.5),
			Vector3.new(x, 6.5, -66),
			outward,
			Color3.fromRGB(40, 70, 110),
			WHITE
		)
	end -- Facing the traffic that drives toward town.
	gate("GateSign_East", 300, Vector3.new(1, 0, 0))
	gate("GateSign_West", -300, Vector3.new(-1, 0, 0))
end

function Westfield.build(map: Instance)
	local buildings = map:FindFirstChild("Buildings")
	if not buildings then
		local made = Instance.new("Folder")
		made.Name = "Buildings"
		made.Parent = map
		buildings = made
	end
	local props = map:FindFirstChild("Props")
	if not props then
		local made = Instance.new("Folder")
		made.Name = "Props"
		made.Parent = map
		props = made
	end
	local b = buildings :: Instance
	local p = props :: Instance

	for _, shop in SHOPS do
		buildShop(b, shop)
		ShopDetail.build(p, shop)
	end
	ShopDetail.plaza(p)
	HubDetail.build(p)
	TownFurniture.build(p)
	buildFuelStation(b, p)
	buildSidewalks(p)
	buildLamps(p)
	buildGarageProps(p)
	buildGateSigns(p)
	Props.startNightLights()
end

return Westfield
