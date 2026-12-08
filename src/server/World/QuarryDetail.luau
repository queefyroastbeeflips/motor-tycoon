--!strict
-- QuarryDetail (map lane art pass): the Crusher Pit floor was a big flat plain with a plant on it. This scatters the
-- stuff a working quarry leaves lying about: boulder clusters, striped aggregate piles, barrels and cones, tyre
-- tracks and puddles, a light tower, a drill rig and a tipped dump truck you can drive around. Decor only (no collide,
-- no query, no shadow) under Map.Props. Floor top is y = -48; roads and the plant are avoided.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local QuarryDetail = {}

local FLOOR = -48
local ROCK =
	{ Color3.fromRGB(128, 118, 106), Color3.fromRGB(104, 98, 92), Color3.fromRGB(150, 138, 118) }
local DARK = Color3.fromRGB(34, 36, 40)
local STEEL = Color3.fromRGB(150, 154, 160)
local ORANGE = Color3.fromRGB(236, 120, 36)
local YELLOW = Color3.fromRGB(226, 178, 40)
local AGG =
	{ Color3.fromRGB(160, 150, 130), Color3.fromRGB(120, 112, 104), Color3.fromRGB(176, 140, 96) }

-- Keep clear of the plant, the conveyor and the footbridge deck.
local AVOID = { { 120, 310, 650, 760 }, { 236, 264, 500, 900 } }

local function boulder(parent: Instance, at: Vector3, size: number, rng: Random)
	local part = Kit.decor(
		parent,
		"Boulder",
		Vector3.new(size, size * rng:NextNumber(0.6, 0.9), size * rng:NextNumber(0.8, 1.1)),
		CFrame.new(at.X, FLOOR + size * 0.3, at.Z)
			* CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 6), rng:NextNumber(0, 1)),
		ROCK[rng:NextInteger(1, #ROCK)],
		Enum.Material.Slate
	)
	part.Shape = Enum.PartType.Ball
end

local function pile(parent: Instance, x: number, z: number, radius: number, color: Color3)
	-- Stacked discs make a stepped cone, same trick the plant stockpile uses.
	local layers = 5
	for i = 0, layers - 1 do
		Props.cylinder(
			parent,
			"Aggregate",
			1.6,
			radius * 2 * (1 - i / layers),
			Vector3.new(x, FLOOR + i * 1.6, z),
			color,
			{ collide = false, query = false, shadow = false, material = Enum.Material.Pebble }
		)
	end
end

local function lightTower(parent: Instance, x: number, z: number)
	Kit.decor(
		parent,
		"TowerMast",
		Vector3.new(0.8, 16, 0.8),
		Vector3.new(x, FLOOR + 8, z),
		STEEL,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"TowerBar",
		Vector3.new(7, 0.8, 0.8),
		Vector3.new(x, FLOOR + 16.4, z),
		STEEL,
		Enum.Material.Metal
	)
	for i = -1, 1 do
		Kit.decor(
			parent,
			"TowerLamp",
			Vector3.new(1.6, 0.8, 0.8),
			Vector3.new(x + i * 2.4, FLOOR + 15.6, z),
			Color3.fromRGB(255, 244, 200),
			Enum.Material.Neon
		)
	end
	Kit.decor(
		parent,
		"TowerBase",
		Vector3.new(6, 1.4, 4),
		Vector3.new(x, FLOOR + 0.7, z),
		YELLOW,
		Enum.Material.Metal
	)
	for _, sx in { -2.2, 2.2 } do
		local w = Kit.decor(
			parent,
			"TowerWheel",
			Vector3.new(0.8, 2, 2),
			Vector3.new(x + sx, FLOOR + 1, z + 2.4),
			DARK,
			Enum.Material.Rubber
		)
		w.Shape = Enum.PartType.Cylinder
	end
end

local function drillRig(parent: Instance, x: number, z: number)
	Kit.decor(
		parent,
		"RigBody",
		Vector3.new(8, 4, 12),
		Vector3.new(x, FLOOR + 3, z),
		YELLOW,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"RigCab",
		Vector3.new(4, 3.4, 4),
		Vector3.new(x - 1.5, FLOOR + 6.6, z + 4),
		DARK,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"RigMast",
		Vector3.new(1.2, 22, 1.2),
		CFrame.new(x + 2, FLOOR + 14, z - 3) * CFrame.Angles(math.rad(8), 0, 0),
		STEEL,
		Enum.Material.Metal
	)
	for _, sx in { -3.2, 3.2 } do
		Kit.decor(
			parent,
			"RigTrack",
			Vector3.new(2, 2, 13),
			Vector3.new(x + sx, FLOOR + 1, z),
			DARK,
			Enum.Material.Rubber
		)
	end
end

local function tippedTruck(parent: Instance, x: number, z: number)
	local base = CFrame.new(x, FLOOR, z) * CFrame.Angles(0, math.rad(35), 0)
	Kit.decor(
		parent,
		"TruckFrame",
		Vector3.new(7, 1.4, 16),
		base * CFrame.new(0, 3.2, 0),
		DARK,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"TruckCab",
		Vector3.new(7, 5, 5),
		base * CFrame.new(0, 6, -6),
		YELLOW,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"TruckGlass",
		Vector3.new(7.1, 2, 0.4),
		base * CFrame.new(0, 7, -8.6),
		Color3.fromRGB(120, 150, 170),
		Enum.Material.Glass
	)
	-- The tipped bed leans up at the back and spills a little load.
	Kit.decor(
		parent,
		"TruckBed",
		Vector3.new(8, 1, 12),
		base * CFrame.new(0, 7, 5) * CFrame.Angles(math.rad(-32), 0, 0),
		Color3.fromRGB(200, 160, 40),
		Enum.Material.Metal
	)
	pile(parent, x - math.sin(math.rad(35)) * 12, z - math.cos(math.rad(35)) * 12, 5, AGG[1])
	for _, sx in { -3.8, 3.8 } do
		for _, sz in { -5, 1, 5.5 } do
			local w = Kit.decor(
				parent,
				"TruckWheel",
				Vector3.new(1.8, 4, 4),
				base * CFrame.new(sx, 2, sz),
				DARK,
				Enum.Material.Rubber
			)
			w.Shape = Enum.PartType.Cylinder
		end
	end
end

function QuarryDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "QuarryDetail"
	local floor = { 100, 400, 550, 850 }

	-- Boulder clusters and loose rocks.
	Kit.scatter(18, 6101, floor[1], floor[2], floor[3], floor[4], 10, AVOID, function(at, rng)
		for _ = 1, rng:NextInteger(2, 5) do
			boulder(
				folder,
				at + Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5)),
				rng:NextNumber(2, 6),
				rng
			)
		end
	end)
	-- Aggregate piles in three colours.
	Kit.scatter(9, 6102, floor[1], floor[2], floor[3], floor[4], 12, AVOID, function(at, rng)
		pile(folder, at.X, at.Z, rng:NextNumber(5, 9), AGG[rng:NextInteger(1, #AGG)])
	end)
	-- Barrels, cones and a tyre stack here and there.
	Kit.scatter(16, 6103, floor[1], floor[2], floor[3], floor[4], 8, AVOID, function(at, rng)
		for i = 0, rng:NextInteger(1, 3) do
			Props.cylinder(
				folder,
				"Barrel",
				3.2,
				2.2,
				Vector3.new(at.X + i * 2.6, FLOOR, at.Z),
				if i % 2 == 0 then ORANGE else Color3.fromRGB(60, 90, 120),
				{
					collide = false,
					query = false,
					shadow = false,
					material = Enum.Material.CorrodedMetal,
				}
			)
		end
		for i = 0, 2 do
			Props.cylinder(
				folder,
				"Tyre",
				1.4,
				4.4,
				Vector3.new(at.X - 6, FLOOR + i * 1.4, at.Z + 2),
				DARK,
				{ collide = false, query = false, shadow = false, material = Enum.Material.Rubber }
			)
		end
		for i = 0, 3 do
			Kit.decor(
				folder,
				"Cone",
				Vector3.new(1.2, 2, 1.2),
				Vector3.new(at.X + 4 + i * 2.5, FLOOR + 1, at.Z - 5),
				ORANGE,
				Enum.Material.Plastic
			)
		end
	end)
	-- Puddles and long dark tyre tracks.
	Kit.scatter(14, 6104, floor[1], floor[2], floor[3], floor[4], 6, AVOID, function(at, rng)
		local p = Props.cylinder(
			folder,
			"Puddle",
			0.05,
			rng:NextNumber(5, 12),
			Vector3.new(at.X, FLOOR + 0.06, at.Z),
			Color3.fromRGB(70, 82, 92),
			{ collide = false, query = false, shadow = false, material = Enum.Material.Glass }
		)
		p.Transparency = 0.35
	end)
	Kit.scatter(
		10,
		6105,
		floor[1] + 20,
		floor[2] - 20,
		floor[3] + 20,
		floor[4] - 20,
		6,
		AVOID,
		function(at, rng)
			local yaw = rng:NextNumber(0, math.pi)
			for _, off in { -1.6, 1.6 } do
				Kit.decor(
					folder,
					"TyreTrack",
					Vector3.new(1.2, 0.05, 40),
					CFrame.new(at.X, FLOOR + 0.05, at.Z)
						* CFrame.Angles(0, yaw, 0)
						* CFrame.new(off, 0, 0),
					Color3.fromRGB(70, 66, 62),
					Enum.Material.Ground
				)
			end
		end
	)

	lightTower(folder, 330, 600)
	lightTower(folder, 120, 820)
	lightTower(folder, 380, 800)
	drillRig(folder, 340, 560)
	tippedTruck(folder, 140, 590)
	tippedTruck(folder, 330, 770)

	folder.Parent = props
end

return QuarryDetail
