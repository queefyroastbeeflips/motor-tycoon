--!strict
-- InfieldDetail (map lane art pass): the Speedway infield was bare grass round a little hut. This adds what a
-- small track keeps in the middle: a hay-bale chicane, tyre stacks painted red and white, a parked pace car, a
-- scoreboard on legs and a ring of cones. Decor only (no collide, no query, no shadow) under Map.Props, about 120
-- parts, all inside |dx| < 70, |dz| < 34 of the oval centre so it never touches the track.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local InfieldDetail = {}

local CX, CZ = 560, -310
local HAY = Color3.fromRGB(214, 180, 90)
local DARK = Color3.fromRGB(34, 36, 42)
local RED = Color3.fromRGB(200, 56, 48)
local WHITE = Color3.fromRGB(240, 240, 234)
local ORANGE = Color3.fromRGB(236, 120, 36)

local function hay(parent: Instance, x: number, z: number, yaw: number)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	Kit.decor(
		parent,
		"Hay",
		Vector3.new(4.4, 2.4, 2.4),
		base * CFrame.new(0, 1.2, 0),
		HAY,
		Enum.Material.Fabric
	)
	Kit.decor(
		parent,
		"HayBand",
		Vector3.new(0.3, 2.5, 2.5),
		base * CFrame.new(-1, 1.2, 0),
		Color3.fromRGB(150, 110, 50),
		Enum.Material.Fabric
	)
	Kit.decor(
		parent,
		"HayBand",
		Vector3.new(0.3, 2.5, 2.5),
		base * CFrame.new(1, 1.2, 0),
		Color3.fromRGB(150, 110, 50),
		Enum.Material.Fabric
	)
end

local function tyres(parent: Instance, x: number, z: number, high: number)
	for i = 0, high - 1 do
		local color = if i % 2 == 0 then RED else WHITE
		Props.cylinder(
			parent,
			"Tyre",
			1.2,
			3.4,
			Vector3.new(x, i * 1.2, z),
			color,
			{ collide = false, query = false, shadow = false, material = Enum.Material.Rubber }
		)
	end
end

local function paceCar(parent: Instance, x: number, z: number)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(-35), 0)
	Kit.decor(
		parent,
		"PaceBody",
		Vector3.new(5, 1.6, 11),
		base * CFrame.new(0, 1.8, 0),
		Color3.fromRGB(240, 200, 60),
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"PaceCabin",
		Vector3.new(4.4, 1.4, 5),
		base * CFrame.new(0, 3.3, -0.5),
		Color3.fromRGB(30, 30, 34),
		Enum.Material.Glass
	)
	Kit.decor(
		parent,
		"PaceStripe",
		Vector3.new(0.6, 0.1, 11.1),
		base * CFrame.new(0, 2.65, 0),
		DARK,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"LightBar",
		Vector3.new(3, 0.5, 0.8),
		base * CFrame.new(0, 4.2, -0.5),
		Color3.fromRGB(60, 120, 230),
		Enum.Material.Neon
	)
	for _, sx in { -2.5, 2.5 } do
		for _, sz in { -3.4, 3.4 } do
			local w = Kit.decor(
				parent,
				"PaceWheel",
				Vector3.new(0.9, 2.2, 2.2),
				base * CFrame.new(sx, 1.1, sz),
				DARK,
				Enum.Material.Rubber
			)
			w.Shape = Enum.PartType.Cylinder
		end
	end
end

function InfieldDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "InfieldDetail"

	-- A hay-bale S chicane on the infield's west side.
	for i = 0, 5 do
		hay(folder, CX - 52 + i * 3.6, CZ + 12 - i * 2.4, math.rad(-18))
	end
	for i = 0, 5 do
		hay(folder, CX - 34 + i * 3.6, CZ - 10 + i * 2.4, math.rad(18))
	end

	-- Tyre stacks, two clusters.
	for i = 0, 3 do
		tyres(folder, CX + 38 + (i % 2) * 3.6, CZ + 12 + (i // 2) * 3.6, 3 + (i % 2))
	end
	for i = 0, 2 do
		tyres(folder, CX - 20 + i * 3.6, CZ - 26, 2)
	end

	paceCar(folder, CX + 50, CZ - 14)

	-- Scoreboard on legs, facing the start straight (south).
	for _, dx in { -9, 9 } do
		Kit.decor(
			folder,
			"ScoreLeg",
			Vector3.new(0.8, 12, 0.8),
			Vector3.new(CX + dx, 6, CZ + 26),
			DARK,
			Enum.Material.Metal
		)
	end
	Props.sign(
		folder,
		"Scoreboard",
		"SPEEDWAY\nLAP RECORD:\nYOURS TO TAKE",
		Vector3.new(22, 7, 0.6),
		Vector3.new(CX, 14, CZ + 26),
		Vector3.new(0, 0, 1),
		DARK,
		Color3.fromRGB(255, 226, 150)
	)
	local board = folder:FindFirstChild("Scoreboard")
	if board and board:IsA("BasePart") then
		board.CanCollide = false
		board.CanQuery = false
		board.CanTouch = false
	end

	-- Cones in a loose ring round the hut.
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		Kit.decor(
			folder,
			"Cone",
			Vector3.new(1.2, 2, 1.2),
			Vector3.new(CX + math.cos(a) * 10, 1, CZ + math.sin(a) * 10),
			ORANGE,
			Enum.Material.Plastic
		)
		Kit.decor(
			folder,
			"ConeStripe",
			Vector3.new(1.25, 0.4, 1.25),
			Vector3.new(CX + math.cos(a) * 10, 1.2, CZ + math.sin(a) * 10),
			WHITE,
			Enum.Material.Plastic
		)
	end

	folder.Parent = props
end

return InfieldDetail
