--!strict
-- DustbowlDetail (map lane art pass): the ghost town was bare dirt between its false fronts. This adds what a street
-- like that would have: boardwalks and hitching rails in front of every building, a barrel at each porch, a stone well
-- near the chapel, a wanted-poster board, a broken wagon, and a few bleached cattle skulls out in the scrub. Decor only
-- (no collide, no query), under Map.Props, roughly 190 parts. Street geometry mirrors Dustbowl.buildTown.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local DustbowlDetail = {}

local STREET_Z = 400 -- DustMain runs along this z; buildings stand 30 studs either side
local COLUMN_X = { -2090, -2145, -2200, -2255 }
local PLANK = Color3.fromRGB(128, 100, 72)
local OLD_WOOD = Color3.fromRGB(96, 78, 60)
local BARREL = Color3.fromRGB(110, 80, 56)
local STONE = Color3.fromRGB(150, 146, 138)
local BONE = Color3.fromRGB(226, 220, 204)
local DARK = Color3.fromRGB(44, 46, 52)
local PAPER = Color3.fromRGB(222, 206, 160)
local INK = Color3.fromRGB(70, 36, 30)

local function upright(
	parent: Instance,
	name: string,
	height: number,
	radius: number,
	at: Vector3,
	color: Color3,
	material: Enum.Material
)
	local part = Kit.decor(
		parent,
		name,
		Vector3.new(height, radius * 2, radius * 2),
		CFrame.new(at + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function frontage(parent: Instance)
	for _, x in COLUMN_X do
		for _, side in { 1, -1 } do
			local walk = STREET_Z + side * 19.3
			Kit.decor(
				parent,
				"Boardwalk",
				Vector3.new(26, 0.7, 5),
				Vector3.new(x, 0.45, walk),
				PLANK,
				Enum.Material.WoodPlanks
			)
			-- Hitching rail at the kerb.
			local rail = STREET_Z + side * 15
			for _, dx in { -9, 9 } do
				Kit.decor(
					parent,
					"HitchPost",
					Vector3.new(0.5, 3, 0.5),
					Vector3.new(x + dx, 1.5, rail),
					OLD_WOOD,
					Enum.Material.Wood
				)
			end
			Kit.decor(
				parent,
				"HitchRail",
				Vector3.new(19, 0.4, 0.4),
				Vector3.new(x, 2.6, rail),
				OLD_WOOD,
				Enum.Material.Wood
			)
			-- A barrel at one end of the porch, and a crate at the other.
			upright(
				parent,
				"PorchBarrel",
				2.6,
				1.1,
				Vector3.new(x + 11, 0.4, walk),
				BARREL,
				Enum.Material.Wood
			)
			Kit.decor(
				parent,
				"PorchCrate",
				Vector3.new(2, 2, 2),
				CFrame.new(x - 11, 1.4, walk) * CFrame.Angles(0, math.rad(side * 14), 0),
				OLD_WOOD,
				Enum.Material.WoodPlanks
			)
		end
	end
end

local function well(parent: Instance)
	local at = Vector3.new(-2318, 0, STREET_Z - 13) -- beside the road, not in it
	upright(parent, "WellRing", 1.8, 2.4, at, STONE, Enum.Material.Slate)
	upright(
		parent,
		"WellWater",
		0.2,
		1.9,
		at + Vector3.new(0, 1.1, 0),
		Color3.fromRGB(34, 54, 66),
		Enum.Material.Glass
	)
	for _, dz in { -2.3, 2.3 } do
		Kit.decor(
			parent,
			"WellPost",
			Vector3.new(0.5, 5.4, 0.5),
			at + Vector3.new(0, 2.7, dz),
			OLD_WOOD,
			Enum.Material.Wood
		)
	end
	Kit.decor(
		parent,
		"WellBeam",
		Vector3.new(0.5, 0.5, 5.4),
		at + Vector3.new(0, 5.2, 0),
		OLD_WOOD,
		Enum.Material.Wood
	)
	Kit.decor(
		parent,
		"WellRoof",
		Vector3.new(4.6, 0.4, 6),
		CFrame.new(at + Vector3.new(0, 6, 0)),
		Color3.fromRGB(96, 78, 62),
		Enum.Material.Wood
	)
	Kit.decor(
		parent,
		"WellBucket",
		Vector3.new(0.8, 0.9, 0.8),
		at + Vector3.new(0, 3.4, 0),
		DARK,
		Enum.Material.Metal
	)
end

local function wantedBoard(parent: Instance)
	local x, z = -2236, STREET_Z + 12
	for _, dx in { -2.6, 2.6 } do
		Kit.decor(
			parent,
			"BoardPost",
			Vector3.new(0.5, 6, 0.5),
			Vector3.new(x + dx, 3, z),
			OLD_WOOD,
			Enum.Material.Wood
		)
	end
	Kit.decor(
		parent,
		"BoardBacking",
		Vector3.new(6.4, 4.4, 0.4),
		Vector3.new(x, 4.2, z + 0.1),
		PLANK,
		Enum.Material.WoodPlanks
	)
	Props.sign(
		parent,
		"WantedPoster",
		"WANTED\nDEAD OR ALIVE\n$500",
		Vector3.new(3.4, 3.6, 0.2),
		Vector3.new(x - 1.4, 4.2, z - 0.2),
		Vector3.new(0, 0, -1),
		PAPER,
		INK
	)
	Props.sign(
		parent,
		"NoticePoster",
		"NO GOLD\nLEFT HERE",
		Vector3.new(2.2, 2.6, 0.2),
		Vector3.new(x + 2, 4.2, z - 0.2),
		Vector3.new(0, 0, -1),
		PAPER,
		INK
	)
end

local function brokenWagon(parent: Instance)
	-- Tucked into the gap between two south-side buildings, off the road.
	local base = CFrame.new(-2117.5, 0, STREET_Z - 27)
		* CFrame.Angles(0, math.rad(18), math.rad(-6))
	Kit.decor(
		parent,
		"WagonBed",
		Vector3.new(9, 0.6, 4.4),
		base * CFrame.new(0, 2.3, 0),
		OLD_WOOD,
		Enum.Material.WoodPlanks
	)
	for _, sx in { -1, 1 } do
		Kit.decor(
			parent,
			"WagonSide",
			Vector3.new(9, 1.2, 0.3),
			base * CFrame.new(0, 3.2, sx * 2.1),
			PLANK,
			Enum.Material.WoodPlanks
		)
	end
	-- Three wheels on; the fourth lies flat in the dust beside it.
	for _, w in { { -3, 1 }, { 3, 1 }, { -3, -1 } } do
		local wheel = Kit.decor(
			parent,
			"WagonWheel",
			Vector3.new(0.4, 4.2, 4.2),
			base * CFrame.new(w[1], 2.1, w[2] * 2.7) * CFrame.Angles(0, math.rad(90), 0),
			DARK,
			Enum.Material.Wood
		)
		wheel.Shape = Enum.PartType.Cylinder
	end
	local fallen = Kit.decor(
		parent,
		"WagonWheelFallen",
		Vector3.new(0.4, 4.2, 4.2),
		CFrame.new(-2110, 0.4, STREET_Z - 37) * CFrame.Angles(0, 0, math.rad(90)),
		DARK,
		Enum.Material.Wood
	)
	fallen.Shape = Enum.PartType.Cylinder
	Kit.decor(
		parent,
		"WagonTongue",
		Vector3.new(6, 0.4, 0.4),
		base * CFrame.new(7.4, 1.3, 0) * CFrame.Angles(0, 0, math.rad(14)),
		OLD_WOOD,
		Enum.Material.Wood
	)
end

local function skull(parent: Instance, at: Vector3, random: Random)
	local base = CFrame.new(at.X, 0.5, at.Z)
		* CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	local head = Kit.decor(
		parent,
		"CattleSkull",
		Vector3.new(1.4, 1, 1.8),
		base,
		BONE,
		Enum.Material.Concrete
	)
	head.Shape = Enum.PartType.Ball
	for _, s in { -1, 1 } do
		Kit.decor(
			parent,
			"SkullHorn",
			Vector3.new(0.25, 0.25, 1.9),
			base * CFrame.new(s * 1.0, 0.25, 0.1) * CFrame.Angles(0, math.rad(s * -28), 0),
			BONE,
			Enum.Material.Concrete
		)
	end
end

function DustbowlDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "DustbowlDetail"
	frontage(folder)
	well(folder)
	wantedBoard(folder)
	brokenWagon(folder)
	local town = { { -2420, -2040, 350, 450 } }
	Kit.scatter(16, 7600, -2400, -1700, 60, 760, 16, town, function(p, random)
		skull(folder, p, random)
	end)
	folder.Parent = props
end

return DustbowlDetail
