--!strict
-- ShopDetail (map lane art pass): the dressing that makes each Westfield shop read as its own place instead of
-- five brick boxes. Everything is thin decor under Map.Props (no collision, no query, no shadow), so the build
-- lane's hubs, the road audit and trucks are untouched. Per shop: cornice, striped awning, framed windows and
-- door, a planter, a blade sign on a bracket, and a few props that say what the shop sells.
-- Part cost is roughly 30 per shop, 150 for the street.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local ShopDetail = {}

export type Shop = { id: string, name: string, x: number, width: number, color: Color3 }

local FRONT = -24 -- face of every shop building toward the street
local DARK = Color3.fromRGB(38, 42, 48)
local WHITE = Color3.fromRGB(245, 245, 240)
local WOOD = Color3.fromRGB(124, 88, 58)
local LEAF = Color3.fromRGB(78, 120, 64)

local function lighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function darken(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

local function box(
	parent: Instance,
	name: string,
	size: Vector3,
	x: number,
	y: number,
	z: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Kit.decor(parent, name, size, Vector3.new(x, y, z), color, material)
end

-- Roofline: a lighter cornice strip across the front and a low parapet lip along the back.
local function cornice(parent: Instance, shop: Shop)
	local trim = lighten(shop.color, 0.35)
	box(parent, "Cornice", Vector3.new(shop.width + 1.6, 0.9, 1.4), shop.x, 12.2, FRONT - 0.5, trim)
	box(
		parent,
		"CorniceShadow",
		Vector3.new(shop.width + 1.2, 0.5, 0.8),
		shop.x,
		11.5,
		FRONT - 0.2,
		darken(shop.color, 0.3)
	)
end

-- Striped fabric awning, tilted so the outer edge hangs lower. Stripes alternate the shop colour and cream.
local function awning(parent: Instance, shop: Shop, stripe: Color3, y: number)
	local count = math.max(4, math.floor(shop.width / 2.4))
	local w = (shop.width - 1) / count
	local left = shop.x - (shop.width - 1) / 2
	local tilt = CFrame.Angles(math.rad(-18), 0, 0)
	for i = 1, count do
		local part = Kit.decor(
			parent,
			"Awning",
			Vector3.new(w, 0.3, 2),
			CFrame.new(left + (i - 0.5) * w, y, FRONT - 1.05) * tilt,
			if i % 2 == 0 then WHITE else stripe,
			Enum.Material.Fabric
		)
		part.Name = "Awning" .. i
	end
	-- Valance: a thin hanging strip along the lower edge.
	box(
		parent,
		"AwningValance",
		Vector3.new(shop.width - 1, 0.7, 0.2),
		shop.x,
		y - 0.55,
		FRONT - 2.0,
		darken(stripe, 0.15),
		Enum.Material.Fabric
	)
end

-- Dark frame behind each window, a door frame with a step, and a planter under the left window.
local function frames(parent: Instance, shop: Shop)
	local windowX = shop.width / 2 - 2.5
	for _, side in { -1, 1 } do
		box(
			parent,
			"WindowFrame",
			Vector3.new(3.8, 3.8, 0.3),
			shop.x + side * windowX,
			4.5,
			FRONT - 0.05,
			DARK
		)
		box(
			parent,
			"WindowSill",
			Vector3.new(4.2, 0.35, 0.8),
			shop.x + side * windowX,
			2.5,
			FRONT - 0.4,
			lighten(shop.color, 0.5),
			Enum.Material.Concrete
		)
	end
	box(
		parent,
		"DoorFrame",
		Vector3.new(4, 7, 0.3),
		shop.x,
		3.5,
		FRONT - 0.05,
		lighten(shop.color, 0.5)
	)
	box(
		parent,
		"DoorStep",
		Vector3.new(4.6, 0.4, 1.6),
		shop.x,
		0.2,
		FRONT - 0.9,
		Color3.fromRGB(150, 150, 146),
		Enum.Material.Concrete
	)
	box(
		parent,
		"PlanterBox",
		Vector3.new(3.4, 0.9, 1),
		shop.x - windowX,
		3.0,
		FRONT - 0.9,
		WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"PlanterLeaves",
		Vector3.new(3.2, 0.7, 0.8),
		shop.x - windowX,
		3.7,
		FRONT - 0.9,
		LEAF
	)
end

-- A blade sign hanging from a bracket at the right corner, readable from along the street.
local function bladeSign(parent: Instance, shop: Shop, label: string, color: Color3)
	local cx = shop.x + shop.width / 2 + 0.2
	box(parent, "Bracket", Vector3.new(0.3, 0.3, 3), cx, 9.3, FRONT - 1.5, DARK)
	box(parent, "BladeRope", Vector3.new(0.12, 0.8, 0.12), cx, 8.8, FRONT - 2.6, DARK)
	Props.sign(
		parent,
		"BladeSign",
		label,
		Vector3.new(2.6, 2.6, 0.3),
		Vector3.new(cx, 7.4, FRONT - 2.6),
		Vector3.new(1, 0, 0),
		color,
		WHITE
	)
end

local function crate(parent: Instance, x: number, z: number, size: number, color: Color3): Part
	return box(
		parent,
		"Crate",
		Vector3.new(size, size, size),
		x,
		size / 2,
		z,
		color,
		Enum.Material.Wood
	)
end

local function barrel(parent: Instance, x: number, z: number, color: Color3)
	Props.cylinder(
		parent,
		"Barrel",
		2.6,
		1.9,
		Vector3.new(x, 0, z),
		color,
		{ material = Enum.Material.Metal }
	)
end

-- Miller's Hardware: timber and tools out front, a ladder on the wall, a stack of lumber.
local function millers(parent: Instance, shop: Shop)
	local x = shop.x
	for i = 0, 3 do
		box(
			parent,
			"Lumber",
			Vector3.new(6, 0.5, 0.9),
			x + 11,
			0.3 + i * 0.55,
			FRONT - 1.5,
			Color3.fromRGB(190, 150, 100),
			Enum.Material.Wood
		)
	end
	crate(parent, x - 9.8, FRONT - 1.4, 2.2, WOOD)
	local top = crate(parent, x - 9.8, FRONT - 1.4, 1.5, Color3.fromRGB(150, 110, 70))
	top.Position = Vector3.new(x - 9.8, 2.95, FRONT - 1.4)
	-- Ladder leaning on the left wall side.
	for _, dx in { -0.6, 0.6 } do
		box(
			parent,
			"LadderRail",
			Vector3.new(0.2, 9, 0.2),
			x - 7.4 + dx,
			4.5,
			FRONT - 0.3,
			WOOD,
			Enum.Material.Wood
		)
	end
	for i = 1, 6 do
		box(
			parent,
			"LadderRung",
			Vector3.new(1.2, 0.15, 0.15),
			x - 7.4,
			i * 1.4,
			FRONT - 0.3,
			WOOD,
			Enum.Material.Wood
		)
	end
	-- Hanging shovel and hammer shapes on the wall by the door.
	box(
		parent,
		"ToolHandle",
		Vector3.new(0.2, 3, 0.2),
		x + 3.2,
		6.8,
		FRONT - 0.2,
		WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"ToolHead",
		Vector3.new(1.2, 0.8, 0.2),
		x + 3.2,
		8.4,
		FRONT - 0.2,
		Color3.fromRGB(150, 150, 156),
		Enum.Material.Metal
	)
end

-- Ironworks Equipment: steel beams, a chimney with smoke, a big gear sign on the roof, sparks-orange trim.
local function ironworks(parent: Instance, shop: Shop)
	local x = shop.x
	local steel = Color3.fromRGB(86, 92, 100)
	local orange = Color3.fromRGB(214, 110, 40)
	box(
		parent,
		"BeamLow",
		Vector3.new(6, 0.7, 0.7),
		x - 7,
		0.4,
		FRONT - 1.6,
		steel,
		Enum.Material.Metal
	)
	box(
		parent,
		"BeamHigh",
		Vector3.new(6, 0.7, 0.7),
		x - 7,
		1.2,
		FRONT - 1.6,
		steel,
		Enum.Material.Metal
	)
	barrel(parent, x + 9.5, FRONT - 1.4, orange)
	barrel(parent, x + 9.5, FRONT - 3.6, darken(orange, 0.25))
	-- Chimney on the back half of the roof with steady smoke.
	local stack = box(
		parent,
		"Chimney",
		Vector3.new(2.2, 7, 2.2),
		x + 4,
		16,
		-19,
		Color3.fromRGB(96, 70, 62),
		Enum.Material.Brick
	)
	box(parent, "ChimneyCap", Vector3.new(2.8, 0.5, 2.8), x + 4, 19.5, -19, DARK)
	Kit.smoke(stack, 6, 2.5, Color3.fromRGB(96, 96, 100))
	-- Orange safety stripe along the base of the facade.
	box(parent, "SafetyStripe", Vector3.new(shop.width, 0.6, 0.2), x, 0.9, FRONT - 0.1, orange)
	-- Gear: a disc with eight teeth above the door.
	local hub = Props.cylinder(
		parent,
		"GearHub",
		0.5,
		3,
		Vector3.new(x, 0, 0),
		steel,
		{ material = Enum.Material.Metal }
	)
	hub.CFrame = CFrame.new(x - 0, 11.9, FRONT - 0.9) * CFrame.Angles(math.pi / 2, 0, math.pi / 2)
	hub.Size = Vector3.new(0.5, 3.4, 3.4)
	for i = 0, 7 do
		local a = i * math.pi / 4
		box(
			parent,
			"GearTooth",
			Vector3.new(0.6, 0.6, 0.6),
			x + math.cos(a) * 2,
			11.9 + math.sin(a) * 2,
			FRONT - 0.9,
			steel,
			Enum.Material.Metal
		)
	end
end

-- Local Scrap Dealer: junk heaps, a leaning engine block shape, hazard-yellow trim, a corrugated lean-to.
local function dealer(parent: Instance, shop: Shop)
	local x = shop.x
	local yellow = Color3.fromRGB(230, 190, 50)
	local rust = Color3.fromRGB(150, 82, 52)
	box(parent, "HazardStripe", Vector3.new(shop.width, 0.7, 0.2), x, 1.0, FRONT - 0.1, yellow)
	-- Scrap heap: a tilted pile of plates and tires.
	for i = 1, 5 do
		local plate = Kit.decor(
			parent,
			"ScrapPlate",
			Vector3.new(2.6, 0.25, 1.8),
			CFrame.new(x - 8.5 - (i % 2) * 0.8, 0.4 + i * 0.4, FRONT - 1.8)
				* CFrame.Angles(math.rad(i * 9), math.rad(i * 31), math.rad(i * 7)),
			if i % 2 == 0 then rust else Color3.fromRGB(110, 114, 120),
			Enum.Material.CorrodedMetal
		)
		plate.Name = "ScrapPlate" .. i
	end
	Props.cylinder(
		parent,
		"ScrapTire",
		0.9,
		2.6,
		Vector3.new(x - 11, 0, FRONT - 1.8),
		Color3.fromRGB(30, 30, 32)
	)
	Props.cylinder(
		parent,
		"ScrapTire2",
		0.9,
		2.6,
		Vector3.new(x - 11, 0.9, FRONT - 1.8),
		Color3.fromRGB(30, 30, 32)
	)
	barrel(parent, x - 9, FRONT - 3.6, rust)
	-- Corrugated lean-to roof on the side wall, with two posts.
	box(
		parent,
		"LeanTo",
		Vector3.new(5, 0.3, 4),
		x - 8.5,
		6.2,
		FRONT + 2.5,
		Color3.fromRGB(120, 124, 128),
		Enum.Material.CorrodedMetal
	)
	for _, dz in { 0.5, 4.5 } do
		box(parent, "LeanToPost", Vector3.new(0.4, 6, 0.4), x - 10.8, 3, FRONT + dz, DARK)
	end
end

-- County Trailer Sales: a string of pennants, a small display trailer, tall price board.
local function trailers(parent: Instance, shop: Shop)
	local x = shop.x
	local flags = {
		Color3.fromRGB(210, 60, 50),
		WHITE,
		Color3.fromRGB(60, 110, 190),
		Color3.fromRGB(230, 190, 50),
	}
	box(parent, "PennantWire", Vector3.new(shop.width + 6, 0.12, 0.12), x, 10.6, FRONT - 3.4, DARK)
	local n = math.floor((shop.width + 6) / 1.5)
	for i = 1, n do
		local f = Kit.decor(
			parent,
			"Pennant",
			Vector3.new(0.9, 1.1, 0.1),
			CFrame.new(x - (shop.width + 6) / 2 + (i - 0.5) * 1.5, 10.0, FRONT - 3.4),
			flags[(i - 1) % #flags + 1] :: Color3
		)
		f.Name = "Pennant" .. i
	end
	-- A little display trailer by the east side.
	box(
		parent,
		"DisplayBed",
		Vector3.new(4, 0.5, 7),
		x + 12,
		1.4,
		FRONT - 4.5,
		Color3.fromRGB(90, 94, 100),
		Enum.Material.Metal
	)
	box(
		parent,
		"DisplayWall",
		Vector3.new(4, 1.2, 0.3),
		x + 12,
		2.2,
		FRONT - 1.1,
		Color3.fromRGB(176, 150, 96),
		Enum.Material.Wood
	)
	for _, dz in { -6.2, -2.8 } do
		Props.cylinder(
			parent,
			"DisplayWheel",
			0.6,
			1.8,
			Vector3.new(x + 12, 0.3, FRONT + dz - 0.5),
			Color3.fromRGB(30, 30, 32)
		)
	end
	crate(parent, x + 8.6, FRONT - 1.4, 2, Color3.fromRGB(176, 150, 96))
end

-- Westfield Motors: a showroom glass band, a podium with a spotlight-white plinth, flag poles, a banner.
local function motors(parent: Instance, shop: Shop)
	local x = shop.x
	local blue = shop.color
	box(
		parent,
		"ShowroomGlass",
		Vector3.new(shop.width - 1, 2.4, 0.2),
		x,
		7.2,
		FRONT - 0.15,
		Color3.fromRGB(150, 190, 210),
		Enum.Material.Glass
	)
	box(parent, "ShowroomBase", Vector3.new(shop.width - 0.6, 0.5, 0.3), x, 5.8, FRONT - 0.1, DARK)
	box(
		parent,
		"Plinth",
		Vector3.new(7, 0.5, 4),
		x + 12,
		0.25,
		FRONT - 3.5,
		Color3.fromRGB(210, 210, 206),
		Enum.Material.Concrete
	)
	box(parent, "PlinthStripe", Vector3.new(7.2, 0.15, 4.2), x + 12, 0.55, FRONT - 3.5, blue)
	for _, dx in { -9, 9 } do
		Props.cylinder(
			parent,
			"FlagPole",
			11,
			0.35,
			Vector3.new(x + dx, 0, FRONT - 2.5),
			Color3.fromRGB(190, 190, 194),
			{ material = Enum.Material.Metal }
		)
		local flag = box(
			parent,
			"Flag",
			Vector3.new(0.12, 2, 3.2),
			x + dx,
			10.2,
			FRONT - 4.1,
			if dx < 0 then Color3.fromRGB(190, 55, 50) else blue
		)
		flag.Name = "Flag" .. (if dx < 0 then "L" else "R")
	end
	box(parent, "BannerLeft", Vector3.new(0.2, 4.5, 1.2), x - 7.2, 5.2, FRONT - 0.2, blue)
	box(
		parent,
		"BannerRight",
		Vector3.new(0.2, 4.5, 1.2),
		x + 7.2,
		5.2,
		FRONT - 0.2,
		Color3.fromRGB(190, 55, 50)
	)
end

local SPECIFIC: { [string]: (Instance, Shop) -> () } = {
	MillersHardware = millers,
	IronworksEquipment = ironworks,
	LocalScrapDealer = dealer,
	CountyTrailerSales = trailers,
	WestfieldMotors = motors,
}

local STRIPE: { [string]: Color3 } = {
	MillersHardware = Color3.fromRGB(176, 70, 52),
	IronworksEquipment = Color3.fromRGB(214, 110, 40),
	LocalScrapDealer = Color3.fromRGB(230, 190, 50),
	CountyTrailerSales = Color3.fromRGB(60, 110, 190),
	WestfieldMotors = Color3.fromRGB(190, 55, 50),
}

local BLADE: { [string]: string } = {
	MillersHardware = "TOOLS",
	IronworksEquipment = "STEEL",
	LocalScrapDealer = "SCRAP",
	CountyTrailerSales = "TRAILERS",
	WestfieldMotors = "CARS",
}

function ShopDetail.build(props: Instance, shop: Shop)
	local folder = Instance.new("Folder")
	folder.Name = "ShopDetail_" .. shop.id
	cornice(folder, shop)
	awning(folder, shop, STRIPE[shop.id] or shop.color, 8.2)
	frames(folder, shop)
	bladeSign(folder, shop, BLADE[shop.id] or "SHOP", darken(STRIPE[shop.id] or shop.color, 0.35))
	local extra = SPECIFIC[shop.id]
	if extra then
		extra(folder, shop)
	end
	folder.Parent = props
end

return ShopDetail
