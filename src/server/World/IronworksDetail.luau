--!strict
-- IronworksDetail (map lane art pass): the warehouse row used to be six identical gray boxes. Each one now has
-- ribbed siding, a painted number band, a loading canopy, roof vents and a skylight strip, pallets and crates on
-- the dock, and yellow bollards. Decor only (no collision, no query, no shadow) under Map.Props, about 45 parts each.
-- Geometry matches Ironworks.buildWarehouse: centre x + 45, body z 1440..1504, height 16, dock z 1432..1440.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local IronworksDetail = {}

local FRONT = 1440
local DARK = Color3.fromRGB(46, 50, 56)
local SAFETY = Color3.fromRGB(240, 190, 40)
local WOOD = Color3.fromRGB(150, 112, 74)
local BAND_COLORS = {
	Color3.fromRGB(214, 110, 40),
	Color3.fromRGB(60, 110, 190),
	Color3.fromRGB(190, 55, 50),
	Color3.fromRGB(70, 140, 96),
}

local function box(
	parent: Instance,
	name: string,
	size: Vector3,
	x: number,
	y: number,
	z: number,
	color: Color3,
	material: Enum.Material?
)
	return Kit.decor(parent, name, size, Vector3.new(x, y, z), color, material)
end

local function warehouse(parent: Instance, index: number, x: number)
	local cx = x + 45
	local band = BAND_COLORS[(index - 1) % #BAND_COLORS + 1] :: Color3
	local ribColor = band:Lerp(Color3.fromRGB(60, 64, 70), 0.75)

	-- Corrugated look: thin vertical ribs across the front.
	for i = 0, 14 do
		box(
			parent,
			"Rib",
			Vector3.new(0.5, 15, 0.25),
			cx - 42 + i * 6,
			8.5,
			FRONT - 0.05,
			ribColor,
			Enum.Material.CorrodedMetal
		)
	end
	-- Painted band under the roofline, and a hazard strip at the foot.
	box(parent, "Band", Vector3.new(90.4, 1.6, 0.3), cx, 15, FRONT - 0.1, band)
	box(parent, "FootStripe", Vector3.new(90.4, 0.6, 0.3), cx, 1.2, FRONT - 0.1, SAFETY)
	-- Big painted number to the right of the doors.
	local number = Props.sign(
		parent,
		"BigNumber",
		tostring(index),
		Vector3.new(5, 6, 0.3),
		Vector3.new(cx + 39, 8, FRONT - 0.3),
		Vector3.new(0, 0, -1),
		band,
		Color3.fromRGB(245, 245, 240)
	)
	number.CanCollide = false
	number.CanQuery = false

	-- Loading canopy over the three doors on two posts each end.
	box(parent, "Canopy", Vector3.new(76, 0.5, 6), cx, 12, FRONT - 3, DARK, Enum.Material.Metal)
	for _, dx in { -37, 37 } do
		box(
			parent,
			"CanopyPost",
			Vector3.new(0.6, 10, 0.6),
			cx + dx,
			6,
			FRONT - 5.6,
			DARK,
			Enum.Material.Metal
		)
	end
	box(parent, "CanopyEdge", Vector3.new(76, 0.8, 0.3), cx, 11.6, FRONT - 6, band)

	-- Roof: a skylight strip and three round vents.
	box(
		parent,
		"Skylight",
		Vector3.new(60, 0.4, 6),
		cx,
		17.2,
		1470,
		Color3.fromRGB(150, 190, 210),
		Enum.Material.Glass
	)
	for _, dx in { -28, 0, 28 } do
		local vent = Props.cylinder(
			parent,
			"RoofVent",
			2,
			2.6,
			Vector3.new(cx + dx, 17, 1488),
			Color3.fromRGB(120, 124, 130),
			{ material = Enum.Material.Metal }
		)
		vent.CanCollide = false
		vent.CanQuery = false
		vent.CastShadow = false
	end

	-- Dock clutter: pallets with crates, kept clear of the doors' centre lines.
	for i, dx in { -20, -8, 14, 33 } do
		box(
			parent,
			"Pallet",
			Vector3.new(3.4, 0.5, 3.4),
			cx + dx,
			1.85,
			FRONT - 3,
			WOOD,
			Enum.Material.Wood
		)
		local size = 2 + (i + index) % 2
		box(
			parent,
			"DockCrate",
			Vector3.new(size, size, size),
			cx + dx,
			2.1 + size / 2,
			FRONT - 3,
			Color3.fromRGB(176, 140, 90),
			Enum.Material.Wood
		)
	end
	-- Yellow bollards along the dock front (the road side is z < 1432).
	for k = 0, 8 do
		local bollard = Props.cylinder(
			parent,
			"Bollard",
			2,
			0.7,
			Vector3.new(cx - 40 + k * 10, 0, FRONT - 7.3),
			SAFETY
		)
		bollard.CanCollide = false
		bollard.CanQuery = false
		bollard.CastShadow = false
	end
end

function IronworksDetail.warehouses(props: Instance, xs: { number })
	local folder = Instance.new("Folder")
	folder.Name = "WarehouseDetail"
	for i, x in xs do
		warehouse(folder, i, x)
	end
	folder.Parent = props
end

return IronworksDetail
