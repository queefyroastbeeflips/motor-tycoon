--!strict
-- ShopDetail (map lane art pass v2): makes the Westfield shop row read as one market street instead of boxes in a
-- field. Each shop is a real building (Westfield.buildShop) with the build lane's blue stand set in front of it, so
-- here the stand becomes a covered stall: a long striped canopy runs from the facade over the stand, with a valance
-- and two front posts. Plus cornice, framed windows, planter, blade sign, and a few props per shop in the free strip
-- beside the stand (|dx| from the shop centre 7..11 studs; the stand fills dx -6..6 and z -34..-26).
-- Also lays one paved plaza under the whole row. Decor only (no collision, no query, no shadow), under Map.Props.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local ShopDetail = {}

export type Shop = { id: string, name: string, x: number, width: number, color: Color3 }

ShopDetail.HEIGHT = 14 -- building height; Westfield builds the body to this
local HEIGHT = ShopDetail.HEIGHT
local FRONT = -24 -- face of every shop building toward the street
local CANOPY_DEPTH = 10.6 -- from the facade out past the stand front (z -34.6)
local DARK = Color3.fromRGB(38, 42, 48)
local WHITE = Color3.fromRGB(245, 245, 240)
local WOOD = Color3.fromRGB(124, 88, 58)
local LEAF = Color3.fromRGB(78, 120, 64)
local STEEL = Color3.fromRGB(86, 92, 100)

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

local function cornice(parent: Instance, shop: Shop)
	local trim = lighten(shop.color, 0.35)
	box(
		parent,
		"Cornice",
		Vector3.new(shop.width + 1.6, 0.9, 1.4),
		shop.x,
		HEIGHT + 0.2,
		FRONT - 0.5,
		trim
	)
	box(
		parent,
		"CorniceShadow",
		Vector3.new(shop.width + 1.2, 0.5, 0.8),
		shop.x,
		HEIGHT - 0.5,
		FRONT - 0.2,
		darken(shop.color, 0.3)
	)
end

-- The covered stall: striped canopy sloping down from the facade over the stand, valance and two posts.
local function canopy(parent: Instance, shop: Shop, stripe: Color3)
	local count = math.max(5, math.floor(shop.width / 2.2))
	local w = (shop.width - 1) / count
	local left = shop.x - (shop.width - 1) / 2
	local top, drop = 9.6, 1.1
	local tilt = CFrame.Angles(-math.atan2(drop, CANOPY_DEPTH), 0, 0)
	for i = 1, count do
		local part = Kit.decor(
			parent,
			"Canopy" .. i,
			Vector3.new(w, 0.3, CANOPY_DEPTH),
			CFrame.new(left + (i - 0.5) * w, top - drop / 2, FRONT - CANOPY_DEPTH / 2) * tilt,
			if i % 2 == 0 then WHITE else stripe,
			Enum.Material.Fabric
		)
		part.Name = "Canopy" .. i
	end
	box(
		parent,
		"CanopyValance",
		Vector3.new(shop.width - 1, 0.8, 0.2),
		shop.x,
		top - drop - 0.35,
		FRONT - CANOPY_DEPTH,
		darken(stripe, 0.15),
		Enum.Material.Fabric
	)
	for _, side in { -1, 1 } do
		box(
			parent,
			"CanopyPost",
			Vector3.new(0.5, top - drop, 0.5),
			shop.x + side * (shop.width / 2 - 0.8),
			(top - drop) / 2,
			FRONT - CANOPY_DEPTH + 0.3,
			WHITE,
			Enum.Material.Metal
		)
	end
end

-- Windows beside the stand (the stand hides the middle), frames, sills, a planter, and the door frame.
local function frames(parent: Instance, shop: Shop)
	local windowX = shop.width / 2 - 2.5
	for _, side in { -1, 1 } do
		box(
			parent,
			"WindowFrame",
			Vector3.new(3.8, 4.2, 0.3),
			shop.x + side * windowX,
			5,
			FRONT - 0.05,
			DARK
		)
		box(
			parent,
			"WindowSill",
			Vector3.new(4.2, 0.35, 0.8),
			shop.x + side * windowX,
			2.8,
			FRONT - 0.4,
			lighten(shop.color, 0.5),
			Enum.Material.Concrete
		)
		box(
			parent,
			"WindowGlass",
			Vector3.new(3.2, 3.6, 0.2),
			shop.x + side * windowX,
			5,
			FRONT - 0.2,
			Color3.fromRGB(150, 190, 210),
			Enum.Material.Glass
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
		"PlanterBox",
		Vector3.new(3.4, 0.9, 1),
		shop.x - windowX,
		3.3,
		FRONT - 0.9,
		WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"PlanterLeaves",
		Vector3.new(3.2, 0.7, 0.8),
		shop.x - windowX,
		4.0,
		FRONT - 0.9,
		LEAF
	)
end

-- A blade sign on a bracket at the right corner, readable from along the street.
local function bladeSign(parent: Instance, shop: Shop, label: string, color: Color3)
	local cx = shop.x + shop.width / 2 + 0.2
	box(parent, "Bracket", Vector3.new(0.3, 0.3, 3), cx, 12, FRONT - 1.5, DARK)
	box(parent, "BladeRope", Vector3.new(0.12, 0.8, 0.12), cx, 11.5, FRONT - 2.6, DARK)
	Props.sign(
		parent,
		"BladeSign",
		label,
		Vector3.new(2.6, 2.6, 0.3),
		Vector3.new(cx, 10.1, FRONT - 2.6),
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

local function millers(parent: Instance, shop: Shop)
	local x = shop.x
	-- Right strip: a lumber stack lying along the street.
	for i = 0, 3 do
		box(
			parent,
			"Lumber",
			Vector3.new(1.8, 0.5, 5.5),
			x + 8.8,
			0.3 + i * 0.55,
			FRONT - 3.2,
			Color3.fromRGB(190, 150, 100),
			Enum.Material.Wood
		)
	end
	-- Left strip: two crates and a ladder leaning on the wall.
	crate(parent, x - 8.4, FRONT - 1.4, 2.2, WOOD)
	local top = crate(parent, x - 8.4, FRONT - 1.4, 1.5, Color3.fromRGB(150, 110, 70))
	top.Position = Vector3.new(x - 8.4, 2.95, FRONT - 1.4)
	for _, dx in { -0.6, 0.6 } do
		box(
			parent,
			"LadderRail",
			Vector3.new(0.2, 8, 0.2),
			x - 10 + dx,
			4,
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
			x - 10,
			i * 1.2,
			FRONT - 0.3,
			WOOD,
			Enum.Material.Wood
		)
	end
	-- Tools hung on the wall at the right end.
	box(
		parent,
		"ToolHandle",
		Vector3.new(0.2, 3, 0.2),
		x + 10.2,
		6.3,
		FRONT - 0.2,
		WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"ToolHead",
		Vector3.new(1.2, 0.8, 0.2),
		x + 10.2,
		8,
		FRONT - 0.2,
		Color3.fromRGB(150, 150, 156),
		Enum.Material.Metal
	)
end

local function ironworks(parent: Instance, shop: Shop)
	local x = shop.x
	local orange = Color3.fromRGB(214, 110, 40)
	-- Left strip: steel beams stacked along the street.
	for i = 0, 1 do
		box(
			parent,
			"Beam",
			Vector3.new(0.8, 0.7, 6),
			x - 8.8,
			0.4 + i * 0.75,
			FRONT - 3.4,
			STEEL,
			Enum.Material.Metal
		)
		box(
			parent,
			"Beam",
			Vector3.new(0.8, 0.7, 6),
			x - 9.9,
			0.4 + i * 0.75,
			FRONT - 3.4,
			STEEL,
			Enum.Material.Metal
		)
	end
	-- Right strip: barrels and an anvil block.
	barrel(parent, x + 8.4, FRONT - 1.6, orange)
	barrel(parent, x + 10, FRONT - 1.8, darken(orange, 0.25))
	box(
		parent,
		"AnvilBase",
		Vector3.new(1.6, 1, 2.4),
		x + 9,
		0.5,
		FRONT - 4.4,
		DARK,
		Enum.Material.Metal
	)
	box(
		parent,
		"AnvilTop",
		Vector3.new(2.6, 0.6, 1.2),
		x + 9,
		1.3,
		FRONT - 4.4,
		STEEL,
		Enum.Material.Metal
	)
	-- Forge chimney on the back half of the roof, smoking.
	local stack = box(
		parent,
		"Chimney",
		Vector3.new(2.2, 7, 2.2),
		x + 4,
		HEIGHT + 4.5,
		-19,
		Color3.fromRGB(96, 70, 62),
		Enum.Material.Brick
	)
	box(parent, "ChimneyCap", Vector3.new(2.8, 0.5, 2.8), x + 4, HEIGHT + 8.2, -19, DARK)
	Kit.smoke(stack, 6, 2.5, Color3.fromRGB(96, 96, 100))
	box(parent, "SafetyStripe", Vector3.new(shop.width, 0.6, 0.2), x, 0.9, FRONT - 0.1, orange)
	-- Gear on the wall beside the stand.
	local hub = Props.cylinder(
		parent,
		"GearHub",
		0.5,
		3.4,
		Vector3.new(0, 0, 0),
		STEEL,
		{ material = Enum.Material.Metal }
	)
	hub.CFrame = CFrame.new(x - 9, 7.5, FRONT - 0.5) * CFrame.Angles(math.pi / 2, 0, math.pi / 2)
	for i = 0, 7 do
		local a = i * math.pi / 4
		box(
			parent,
			"GearTooth",
			Vector3.new(0.6, 0.6, 0.6),
			x - 9 + math.cos(a) * 2,
			7.5 + math.sin(a) * 2,
			FRONT - 0.5,
			STEEL,
			Enum.Material.Metal
		)
	end
end

local function dealer(parent: Instance, shop: Shop)
	local x = shop.x
	local yellow = Color3.fromRGB(230, 190, 50)
	local rust = Color3.fromRGB(150, 82, 52)
	box(parent, "HazardStripe", Vector3.new(shop.width, 0.7, 0.2), x, 1.0, FRONT - 0.1, yellow)
	-- West alley (x -13.5..-6): a scrap heap, tires, a drum and a lean-to.
	for i = 1, 5 do
		local plate = Kit.decor(
			parent,
			"ScrapPlate" .. i,
			Vector3.new(2.6, 0.25, 1.8),
			CFrame.new(x - 8.2 - (i % 2) * 0.8, 0.4 + i * 0.4, FRONT - 1.8)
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

local function trailers(parent: Instance, shop: Shop)
	local x = shop.x
	local flags = {
		Color3.fromRGB(210, 60, 50),
		WHITE,
		Color3.fromRGB(60, 110, 190),
		Color3.fromRGB(230, 190, 50),
	}
	-- Pennants strung along the canopy front.
	local span = shop.width + 2
	box(
		parent,
		"PennantWire",
		Vector3.new(span, 0.12, 0.12),
		x,
		10.9,
		FRONT - CANOPY_DEPTH - 0.4,
		DARK
	)
	local n = math.floor(span / 1.5)
	for i = 1, n do
		local f = Kit.decor(
			parent,
			"Pennant" .. i,
			Vector3.new(0.9, 1.1, 0.1),
			CFrame.new(x - span / 2 + (i - 0.5) * 1.5, 10.3, FRONT - CANOPY_DEPTH - 0.4),
			flags[(i - 1) % #flags + 1] :: Color3
		)
		f.Name = "Pennant" .. i
	end
	-- Display trailer beside the stand (x +4..+10 of the shop, the strip east of the stand).
	box(
		parent,
		"DisplayBed",
		Vector3.new(3.6, 0.5, 7),
		x + 7.8,
		1.4,
		FRONT - 4.5,
		Color3.fromRGB(90, 94, 100),
		Enum.Material.Metal
	)
	box(
		parent,
		"DisplayWall",
		Vector3.new(3.6, 1.2, 0.3),
		x + 7.8,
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
			Vector3.new(x + 7.8, 0.3, FRONT + dz - 0.5),
			Color3.fromRGB(30, 30, 32)
		)
	end
	crate(parent, x - 8, FRONT - 1.4, 1.8, Color3.fromRGB(176, 150, 96))
end

local function motors(parent: Instance, shop: Shop)
	local x = shop.x
	local blue = shop.color
	local red = Color3.fromRGB(190, 55, 50)
	-- Right strip: a display plinth with a stripe, and a flag pole at each end of the frontage.
	box(
		parent,
		"Plinth",
		Vector3.new(4.4, 0.5, 5.5),
		x + 8.8,
		0.25,
		FRONT - 3.5,
		Color3.fromRGB(210, 210, 206),
		Enum.Material.Concrete
	)
	box(parent, "PlinthStripe", Vector3.new(4.6, 0.15, 5.7), x + 8.8, 0.55, FRONT - 3.5, blue)
	for _, dx in { -9.5, 10 } do
		Props.cylinder(
			parent,
			"FlagPole",
			11,
			0.35,
			Vector3.new(x + dx, 0, FRONT - 1.2),
			Color3.fromRGB(190, 190, 194),
			{ material = Enum.Material.Metal }
		)
		local flag = box(
			parent,
			"Flag",
			Vector3.new(0.12, 2, 3.2),
			x + dx,
			10.2,
			FRONT - 2.8,
			if dx < 0 then red else blue
		)
		flag.Name = if dx < 0 then "FlagL" else "FlagR"
	end
	-- Showroom banners on the wall either side of the stand.
	box(parent, "BannerLeft", Vector3.new(1.2, 5, 0.2), x - 8.4, 6, FRONT - 0.2, blue)
	box(parent, "BannerRight", Vector3.new(1.2, 5, 0.2), x + 8.4, 6, FRONT - 0.2, red)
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
	canopy(folder, shop, STRIPE[shop.id] or shop.color)
	frames(folder, shop)
	bladeSign(folder, shop, BLADE[shop.id] or "SHOP", darken(STRIPE[shop.id] or shop.color, 0.35))
	local extra = SPECIFIC[shop.id]
	if extra then
		extra(folder, shop)
	end
	folder.Parent = props
end

-- One paved market plaza under the row: the hubs, stands and buildings stand on it, the TownSpine (x 7..17) runs
-- through it. z -34..-9 stays clear of the garage and yard office (z -3..3) and joins the shop-side sidewalk.
function ShopDetail.plaza(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "ShopPlaza"
	local paving = Color3.fromRGB(158, 152, 142)
	local trim = Color3.fromRGB(120, 116, 108)
	for _, slab in { { -72, 6 }, { 18, 72 } } do
		local x0, x1 = slab[1], slab[2]
		Kit.decor(
			folder,
			"PlazaPaving",
			Vector3.new(x1 - x0, 0.2, 25),
			Vector3.new((x0 + x1) / 2, 0.1, -21.5),
			paving,
			Enum.Material.Cobblestone
		)
		Kit.decor(
			folder,
			"PlazaKerb",
			Vector3.new(x1 - x0, 0.3, 0.6),
			Vector3.new((x0 + x1) / 2, 0.15, -9.3),
			trim,
			Enum.Material.Concrete
		)
	end
	folder.Parent = props
end

return ShopDetail
