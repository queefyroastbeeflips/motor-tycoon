--!strict
-- TownFurniture (map lane art pass): the things a real main street has on the pavement. Benches, bins, hydrants,
-- a bus shelter, newspaper boxes, bike racks and a drinking fountain along the shop-side sidewalk (z -38..-34),
-- and a Westfield Fuel dress-up (price pole, air pump, cooler, tire display, oil rack, shop booth).
-- Decor only, under Map.Props. Keeps clear of the TownSpine road (x 4..20) and of the shop stands.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local TownFurniture = {}

local DARK = Color3.fromRGB(38, 42, 48)
local WOOD = Color3.fromRGB(124, 88, 58)
local STEEL = Color3.fromRGB(110, 116, 124)
local GREEN = Color3.fromRGB(52, 92, 66)
local RED = Color3.fromRGB(190, 55, 50)

local function box(
	parent: Instance,
	name: string,
	size: Vector3,
	at: Vector3,
	color: Color3,
	material: Enum.Material?
)
	return Kit.decor(parent, name, size, at, color, material)
end

local function bench(parent: Instance, x: number, z: number)
	box(
		parent,
		"BenchSeat",
		Vector3.new(4.6, 0.35, 1.5),
		Vector3.new(x, 1.6, z),
		WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"BenchBack",
		Vector3.new(4.6, 1.3, 0.3),
		Vector3.new(x, 2.5, z + 0.7),
		WOOD,
		Enum.Material.Wood
	)
	for _, dx in { -1.9, 1.9 } do
		box(
			parent,
			"BenchLeg",
			Vector3.new(0.35, 1.6, 1.3),
			Vector3.new(x + dx, 0.8, z),
			DARK,
			Enum.Material.Metal
		)
	end
end

local function bin(parent: Instance, x: number, z: number)
	Props.cylinder(
		parent,
		"Bin",
		2.4,
		1.6,
		Vector3.new(x, 0, z),
		GREEN,
		{ material = Enum.Material.Metal, collide = false, query = false, shadow = false }
	)
	box(
		parent,
		"BinLid",
		Vector3.new(1.8, 0.2, 1.8),
		Vector3.new(x, 2.5, z),
		DARK,
		Enum.Material.Metal
	)
end

local function hydrant(parent: Instance, x: number, z: number)
	Props.cylinder(
		parent,
		"Hydrant",
		2.2,
		1,
		Vector3.new(x, 0, z),
		RED,
		{ material = Enum.Material.Metal, collide = false, query = false, shadow = false }
	)
	box(
		parent,
		"HydrantCap",
		Vector3.new(1.3, 0.4, 1.3),
		Vector3.new(x, 2.3, z),
		RED,
		Enum.Material.Metal
	)
	box(
		parent,
		"HydrantNozzle",
		Vector3.new(1.8, 0.4, 0.4),
		Vector3.new(x, 1.4, z),
		RED,
		Enum.Material.Metal
	)
end

local function newsBox(parent: Instance, x: number, z: number, color: Color3)
	box(
		parent,
		"NewsBox",
		Vector3.new(1.4, 2.4, 1.2),
		Vector3.new(x, 1.2, z),
		color,
		Enum.Material.Metal
	)
	box(
		parent,
		"NewsWindow",
		Vector3.new(1, 0.9, 0.1),
		Vector3.new(x, 1.9, z - 0.62),
		Color3.fromRGB(190, 215, 225),
		Enum.Material.Glass
	)
end

local function bikeRack(parent: Instance, x: number, z: number)
	for i = 0, 3 do
		box(
			parent,
			"RackLoop",
			Vector3.new(0.2, 1.4, 0.2),
			Vector3.new(x + i * 1.1, 0.7, z),
			STEEL,
			Enum.Material.Metal
		)
		box(
			parent,
			"RackTop",
			Vector3.new(0.2, 0.2, 1.2),
			Vector3.new(x + i * 1.1, 1.4, z),
			STEEL,
			Enum.Material.Metal
		)
	end
end

local function busShelter(parent: Instance, x: number, z: number)
	box(
		parent,
		"ShelterRoof",
		Vector3.new(8, 0.4, 3.4),
		Vector3.new(x, 7, z),
		DARK,
		Enum.Material.Metal
	)
	box(
		parent,
		"ShelterBack",
		Vector3.new(8, 5.4, 0.2),
		Vector3.new(x, 3.9, z + 1.6),
		Color3.fromRGB(150, 190, 200),
		Enum.Material.Glass
	)
	for _, dx in { -3.9, 3.9 } do
		box(
			parent,
			"ShelterPost",
			Vector3.new(0.3, 7, 0.3),
			Vector3.new(x + dx, 3.5, z - 1.5),
			STEEL,
			Enum.Material.Metal
		)
		box(
			parent,
			"ShelterSide",
			Vector3.new(0.2, 5.4, 3),
			Vector3.new(x + dx, 3.9, z),
			Color3.fromRGB(150, 190, 200),
			Enum.Material.Glass
		)
	end
	box(
		parent,
		"ShelterBench",
		Vector3.new(5, 0.35, 1.2),
		Vector3.new(x, 1.8, z + 0.8),
		WOOD,
		Enum.Material.Wood
	)
	Props.sign(
		parent,
		"BusSign",
		"BUS",
		Vector3.new(2.4, 1.4, 0.2),
		Vector3.new(x + 6, 6.5, z - 1.5),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(40, 90, 150),
		Color3.new(1, 1, 1)
	)
	box(
		parent,
		"BusPole",
		Vector3.new(0.3, 6.5, 0.3),
		Vector3.new(x + 6, 3.25, z - 1.5),
		STEEL,
		Enum.Material.Metal
	)
end

local function fountain(parent: Instance, x: number, z: number)
	box(
		parent,
		"FountainBase",
		Vector3.new(1.4, 3, 1.4),
		Vector3.new(x, 1.5, z),
		Color3.fromRGB(150, 148, 140),
		Enum.Material.Concrete
	)
	box(
		parent,
		"FountainBowl",
		Vector3.new(2, 0.5, 2),
		Vector3.new(x, 3.2, z),
		STEEL,
		Enum.Material.Metal
	)
end

-- Shop-side pavement: furniture lives on z -37..-35.5 between shop stands (which start at z -34).
local function street(parent: Instance)
	local z = -36.2
	bench(parent, -62, z)
	bin(parent, -57, z)
	newsBox(parent, -40.5, z, Color3.fromRGB(60, 90, 140))
	newsBox(parent, -38.9, z, Color3.fromRGB(190, 150, 50))
	bench(parent, -17, z)
	hydrant(parent, -11.5, z)
	bin(parent, 24, z)
	bench(parent, 33.5, z)
	fountain(parent, 40.5, z)
	bikeRack(parent, 58, z)
	bin(parent, 64, z)
	bench(parent, 69, z)
	-- Left of the town spine road, a bus shelter on the board side where the Contract Board crowd waits.
	busShelter(parent, -28, -51.6)
	bench(parent, 36, -51.6)
	bin(parent, 41, -51.6)
end

local function clear(x: number, z: number, margin: number): boolean
	return not Roads.inCorridor(Vector3.new(x, 0, z), margin)
end

-- Westfield Fuel pad is x 117..139, z -3..7, canopy 9.5 high, pumps at x 123 and 133.
local function fuel(parent: Instance)
	-- Tall price pole by the road side.
	box(
		parent,
		"PricePole",
		Vector3.new(0.8, 24, 0.8),
		Vector3.new(110, 12, -5.5),
		STEEL,
		Enum.Material.Metal
	)
	Props.sign(
		parent,
		"PriceSign",
		"FUEL",
		Vector3.new(6, 3, 0.4),
		Vector3.new(110, 25, -5.5),
		Vector3.new(0, 0, -1),
		RED,
		Color3.new(1, 1, 1)
	)
	Props.sign(
		parent,
		"PriceBoard",
		"$ 3.19",
		Vector3.new(6, 2.4, 0.4),
		Vector3.new(110, 21.6, -5.5),
		Vector3.new(0, 0, -1),
		DARK,
		Color3.fromRGB(255, 210, 80)
	)
	-- Tire display, oil rack and cooler under the east end of the canopy.
	for i = 0, 2 do
		Props.cylinder(
			parent,
			"DisplayTire",
			0.8,
			2.6,
			Vector3.new(139.5, i * 0.8, 1),
			DARK,
			{ collide = false, query = false, shadow = false, material = Enum.Material.Rubber }
		)
	end
	box(
		parent,
		"OilRack",
		Vector3.new(0.8, 3, 3),
		Vector3.new(138.6, 1.5, 4.6),
		STEEL,
		Enum.Material.Metal
	)
	for i = 0, 5 do
		box(
			parent,
			"OilCan",
			Vector3.new(0.6, 0.7, 0.5),
			Vector3.new(138.6, 0.9 + (i % 3) * 0.9, 3.7 + (i // 3) * 1.8),
			Color3.fromRGB(230, 190, 50),
			Enum.Material.Metal
		)
	end
	box(
		parent,
		"Cooler",
		Vector3.new(2.6, 2.4, 1.4),
		Vector3.new(116.2, 1.2, 4.4),
		Color3.fromRGB(60, 120, 190),
		Enum.Material.Metal
	)
	box(
		parent,
		"CoolerLid",
		Vector3.new(2.7, 0.2, 1.5),
		Vector3.new(116.2, 2.5, 4.4),
		Color3.new(1, 1, 1),
		Enum.Material.Metal
	)
	-- Air pump and a vending machine at the near end.
	box(
		parent,
		"AirPump",
		Vector3.new(0.8, 3.2, 0.8),
		Vector3.new(116.5, 1.6, -1.5),
		Color3.fromRGB(230, 120, 40),
		Enum.Material.Metal
	)
	box(
		parent,
		"Vending",
		Vector3.new(2, 4, 1.6),
		Vector3.new(116.2, 2, 0.6),
		Color3.fromRGB(180, 40, 40),
		Enum.Material.Metal
	)
	box(
		parent,
		"VendingGlass",
		Vector3.new(1.4, 2.4, 0.1),
		Vector3.new(116.2, 2.4, -0.25),
		Color3.fromRGB(190, 215, 225),
		Enum.Material.Glass
	)
	-- Little shop booth north of the pad (skipped when it would sit on a road).
	if clear(128, 14, 6) then
		box(
			parent,
			"BoothBody",
			Vector3.new(10, 6, 6),
			Vector3.new(128, 3, 14),
			Color3.fromRGB(215, 205, 180),
			Enum.Material.Concrete
		)
		box(
			parent,
			"BoothRoof",
			Vector3.new(11.4, 0.6, 7.4),
			Vector3.new(128, 6.3, 14),
			RED,
			Enum.Material.Metal
		)
		box(
			parent,
			"BoothWindow",
			Vector3.new(6, 2.6, 0.2),
			Vector3.new(128, 3.6, 10.9),
			Color3.fromRGB(190, 215, 225),
			Enum.Material.Glass
		)
		box(
			parent,
			"BoothDoor",
			Vector3.new(1.8, 3.8, 0.2),
			Vector3.new(132.8, 1.9, 10.9),
			Color3.fromRGB(86, 62, 44),
			Enum.Material.Wood
		)
		Props.sign(
			parent,
			"BoothSign",
			"OPEN",
			Vector3.new(3, 1, 0.2),
			Vector3.new(128, 5.4, 10.8),
			Vector3.new(0, 0, -1),
			Color3.fromRGB(30, 30, 34),
			Color3.fromRGB(90, 230, 120)
		)
	end
end

function TownFurniture.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "TownFurniture"
	street(folder)
	fuel(folder)
	folder.Parent = props
end

return TownFurniture
