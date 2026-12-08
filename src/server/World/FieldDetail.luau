--!strict
-- FieldDetail (map lane art pass): the edges of Westfield were empty lawn. This puts a few farm-field touches in the
-- outer band, away from the roads: hay bale stacks, short fence runs, scarecrows and old haycarts. Decor only (no
-- collide, no query, no shadow) under Map.Props, roughly 120 parts, placed with Kit.scatter so nothing lands on a road.

local Kit = require(script.Parent.Kit)

local FieldDetail = {}

local HAY = Color3.fromRGB(212, 182, 98)
local HAY_DARK = Color3.fromRGB(184, 152, 78)
local WOOD = Color3.fromRGB(122, 90, 58)
local OLD_WOOD = Color3.fromRGB(96, 78, 60)
local CLOTH = Color3.fromRGB(70, 96, 150)
local STRAW = Color3.fromRGB(226, 200, 120)
local COAT = Color3.fromRGB(120, 60, 52)

-- Outer band of Westfield (the town core and the shop yards stay untouched).
local BANDS: { { number } } = {
	{ -310, -230, -330, 280 },
	{ 230, 310, -330, 280 },
	{ -230, 230, -335, -285 },
	{ -230, 230, 235, 285 },
}

local function yaw(random: Random): number
	return math.rad(random:NextNumber(0, 360))
end

local function hayStack(parent: Instance, at: Vector3, random: Random)
	local a = yaw(random)
	local base = CFrame.new(at) * CFrame.Angles(0, a, 0)
	for i = -1, 1 do
		Kit.decor(
			parent,
			"HayBale",
			Vector3.new(4, 2.6, 2.6),
			base * CFrame.new(i * 2.8, 1.3, 0),
			if random:NextInteger(0, 1) == 0 then HAY else HAY_DARK,
			Enum.Material.Grass
		)
	end
	Kit.decor(
		parent,
		"HayBale",
		Vector3.new(4, 2.6, 2.6),
		base * CFrame.new(0, 3.9, 0),
		HAY,
		Enum.Material.Grass
	)
end

local function fenceRun(parent: Instance, at: Vector3, random: Random)
	local a = yaw(random)
	local base = CFrame.new(at) * CFrame.Angles(0, a, 0)
	local posts = 5
	for i = 0, posts - 1 do
		Kit.decor(
			parent,
			"FencePost",
			Vector3.new(0.7, 4, 0.7),
			base * CFrame.new(i * 6, 2, 0),
			OLD_WOOD,
			Enum.Material.Wood
		)
	end
	for _, h in { 1.6, 3.0 } do
		Kit.decor(
			parent,
			"FenceRail",
			Vector3.new((posts - 1) * 6 + 0.6, 0.4, 0.35),
			base * CFrame.new((posts - 1) * 3, h, 0),
			WOOD,
			Enum.Material.Wood
		)
	end
end

local function scarecrow(parent: Instance, at: Vector3, random: Random)
	local base = CFrame.new(at) * CFrame.Angles(0, yaw(random), 0)
	Kit.decor(
		parent,
		"ScarecrowPost",
		Vector3.new(0.6, 8, 0.6),
		base * CFrame.new(0, 4, 0),
		OLD_WOOD,
		Enum.Material.Wood
	)
	Kit.decor(
		parent,
		"ScarecrowArms",
		Vector3.new(6, 0.5, 0.5),
		base * CFrame.new(0, 6, 0),
		WOOD,
		Enum.Material.Wood
	)
	Kit.decor(
		parent,
		"ScarecrowCoat",
		Vector3.new(2.2, 2.6, 1.2),
		base * CFrame.new(0, 5.6, 0),
		COAT,
		Enum.Material.Fabric
	)
	Kit.decor(
		parent,
		"ScarecrowHead",
		Vector3.new(1.4, 1.4, 1.4),
		base * CFrame.new(0, 7.8, 0),
		STRAW,
		Enum.Material.Fabric
	)
	Kit.decor(
		parent,
		"ScarecrowHat",
		Vector3.new(2.4, 0.3, 2.4),
		base * CFrame.new(0, 8.6, 0),
		CLOTH,
		Enum.Material.Fabric
	)
	Kit.decor(
		parent,
		"ScarecrowHatTop",
		Vector3.new(1.3, 1.1, 1.3),
		base * CFrame.new(0, 9.2, 0),
		CLOTH,
		Enum.Material.Fabric
	)
end

local function hayCart(parent: Instance, at: Vector3, random: Random)
	local base = CFrame.new(at) * CFrame.Angles(0, yaw(random), 0)
	Kit.decor(
		parent,
		"CartBed",
		Vector3.new(9, 0.6, 5),
		base * CFrame.new(0, 2.4, 0),
		WOOD,
		Enum.Material.Wood
	)
	for _, s in { -1, 1 } do
		Kit.decor(
			parent,
			"CartSide",
			Vector3.new(9, 1.6, 0.4),
			base * CFrame.new(0, 3.5, s * 2.3),
			OLD_WOOD,
			Enum.Material.Wood
		)
		local wheel = Kit.decor(
			parent,
			"CartWheel",
			Vector3.new(0.5, 4.4, 4.4),
			base * CFrame.new(-1, 2.2, s * 2.8) * CFrame.Angles(0, math.rad(90), 0),
			OLD_WOOD,
			Enum.Material.Wood
		)
		wheel.Shape = Enum.PartType.Cylinder
	end
	Kit.decor(
		parent,
		"CartHay",
		Vector3.new(7.6, 2.2, 4.2),
		base * CFrame.new(0, 4.0, 0),
		HAY,
		Enum.Material.Grass
	)
	Kit.decor(
		parent,
		"CartTongue",
		Vector3.new(6, 0.4, 0.4),
		base * CFrame.new(7, 1.6, 0) * CFrame.Angles(0, 0, math.rad(-12)),
		OLD_WOOD,
		Enum.Material.Wood
	)
end

function FieldDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "FieldDetail"
	for index, band in BANDS do
		local seed = 7100 + index * 31
		Kit.scatter(4, seed, band[1], band[2], band[3], band[4], 14, nil, function(p, random)
			hayStack(folder, p, random)
		end)
		Kit.scatter(3, seed + 1, band[1], band[2], band[3], band[4], 14, nil, function(p, random)
			fenceRun(folder, p, random)
		end)
		Kit.scatter(1, seed + 2, band[1], band[2], band[3], band[4], 14, nil, function(p, random)
			scarecrow(folder, p, random)
		end)
		Kit.scatter(1, seed + 3, band[1], band[2], band[3], band[4], 16, nil, function(p, random)
			hayCart(folder, p, random)
		end)
	end
	folder.Parent = props
end

return FieldDetail
