--!strict
-- HubDetail (map lane art pass): dresses the three build-lane hubs that are not shops, so they read as places
-- rather than gray blocks: the Starter Garage (45, 0, 0) gets a roofed bay, hazard stripe, workbench and jack
-- stands; the Yard Office (-45, 0, 0) gets a pitched roof, porch step, window boxes, a mailbox and a bench;
-- the Contract Board (0, 0, -55) gets a roof, a frame, pinned notices on both faces and a bench.
-- Decor only (no collision, no query, no shadow) under Map.Props, about 90 parts. WorldService still owns the
-- hubs and their prompts; nothing here moves or hides them.

local Kit = require(script.Parent.Kit)

local HubDetail = {}

local DARK = Color3.fromRGB(38, 42, 48)
local WHITE = Color3.fromRGB(245, 245, 240)
local WOOD = Color3.fromRGB(124, 88, 58)
local DARK_WOOD = Color3.fromRGB(86, 62, 44)
local STEEL = Color3.fromRGB(110, 116, 124)

local function box(
	parent: Instance,
	name: string,
	size: Vector3,
	at: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	return Kit.decor(parent, name, size, at, color, material)
end

local function slab(
	parent: Instance,
	name: string,
	cx: number,
	cz: number,
	w: number,
	d: number,
	color: Color3
)
	box(
		parent,
		name,
		Vector3.new(w, 0.2, d),
		Vector3.new(cx, 0.1, cz),
		color,
		Enum.Material.Concrete
	)
end

-- Starter Garage pad: x 40..50, z -3..3, 6 high, doors and trucks use the north side (z +).
local function garage(parent: Instance)
	local cx = 45
	local amber = Color3.fromRGB(170, 120, 40)
	slab(parent, "GarageApron", cx, 0, 18, 14, Color3.fromRGB(128, 126, 120))
	-- Roof over the bay on four corner posts.
	box(
		parent,
		"BayRoof",
		Vector3.new(16, 0.6, 12),
		Vector3.new(cx, 8, 0),
		DARK,
		Enum.Material.Metal
	)
	box(parent, "BayFascia", Vector3.new(16.4, 1.2, 0.5), Vector3.new(cx, 7.4, 6), amber)
	box(parent, "BayFasciaS", Vector3.new(16.4, 1.2, 0.5), Vector3.new(cx, 7.4, -6), amber)
	for _, dx in { -7.4, 7.4 } do
		for _, dz in { -5.4, 5.4 } do
			box(
				parent,
				"BayPost",
				Vector3.new(0.6, 8, 0.6),
				Vector3.new(cx + dx, 4, dz),
				STEEL,
				Enum.Material.Metal
			)
		end
	end
	-- Hazard stripe round the pad foot, a wall of tool boards on the south side.
	box(
		parent,
		"HazardFront",
		Vector3.new(10.2, 0.6, 0.2),
		Vector3.new(cx, 0.8, 3.1),
		Color3.fromRGB(230, 190, 50)
	)
	box(
		parent,
		"ToolWall",
		Vector3.new(8, 5, 0.3),
		Vector3.new(cx, 3.5, -3.3),
		DARK_WOOD,
		Enum.Material.WoodPlanks
	)
	for i = 0, 5 do
		box(
			parent,
			"Tool",
			Vector3.new(0.3, 1.8, 0.2),
			Vector3.new(cx - 3.2 + i * 1.3, 3.7 + (i % 2) * 0.6, -3.5),
			STEEL,
			Enum.Material.Metal
		)
	end
	-- Workbench and a toolbox on the east side, jack stands and a tire rack on the west.
	box(
		parent,
		"BenchTop",
		Vector3.new(5, 0.4, 2),
		Vector3.new(cx + 9.5, 3, -1),
		WOOD,
		Enum.Material.Wood
	)
	for _, dx in { -2.2, 2.2 } do
		box(
			parent,
			"BenchLeg",
			Vector3.new(0.4, 3, 1.6),
			Vector3.new(cx + 9.5 + dx, 1.5, -1),
			DARK_WOOD,
			Enum.Material.Wood
		)
	end
	box(
		parent,
		"Toolbox",
		Vector3.new(1.8, 1.1, 1.1),
		Vector3.new(cx + 9, 3.75, -1),
		Color3.fromRGB(190, 55, 50),
		Enum.Material.Metal
	)
	for _, dz in { -1.5, 2 } do
		box(
			parent,
			"JackStand",
			Vector3.new(0.8, 1.8, 0.8),
			Vector3.new(cx - 9, 0.9, dz),
			Color3.fromRGB(214, 110, 40),
			Enum.Material.Metal
		)
		box(
			parent,
			"JackBase",
			Vector3.new(2, 0.3, 2),
			Vector3.new(cx - 9, 0.15, dz),
			STEEL,
			Enum.Material.Metal
		)
	end
end

-- Yard Office pad: x -49..-41, z -3..3, 6 high.
local function yardOffice(parent: Instance)
	local cx = -45
	local green = Color3.fromRGB(95, 120, 85)
	local roof = Color3.fromRGB(120, 60, 50)
	slab(parent, "OfficeYard", cx, 0, 16, 12, Color3.fromRGB(138, 134, 124))
	-- Pitched roof: two slabs tilted against each other, ridge along X.
	for _, side in { -1, 1 } do
		local slabPart = Kit.decor(
			parent,
			"RoofSlope",
			Vector3.new(10.4, 0.4, 4.6),
			CFrame.new(cx, 7.9, side * 2.1) * CFrame.Angles(math.rad(side * 24), 0, 0),
			roof,
			Enum.Material.Metal
		)
		slabPart.Name = "RoofSlope"
	end
	box(
		parent,
		"RoofRidge",
		Vector3.new(10.6, 0.5, 0.6),
		Vector3.new(cx, 9.3, 0),
		DARK,
		Enum.Material.Metal
	)
	box(
		parent,
		"Chimney",
		Vector3.new(1.4, 3, 1.4),
		Vector3.new(cx + 3, 9, 1.2),
		Color3.fromRGB(140, 90, 74),
		Enum.Material.Brick
	)
	-- Porch step and a welcome mat on the north side (where the prompt is used from), window boxes with flowers.
	box(
		parent,
		"Step",
		Vector3.new(4, 0.4, 1.6),
		Vector3.new(cx, 0.2, 3.8),
		Color3.fromRGB(150, 150, 146),
		Enum.Material.Concrete
	)
	box(
		parent,
		"Mat",
		Vector3.new(2.4, 0.1, 1.1),
		Vector3.new(cx, 0.45, 3.9),
		Color3.fromRGB(140, 60, 50),
		Enum.Material.Fabric
	)
	for _, dx in { -2.6, 2.6 } do
		box(
			parent,
			"WindowBox",
			Vector3.new(2.2, 0.6, 0.8),
			Vector3.new(cx + dx, 3.2, 3.4),
			DARK_WOOD,
			Enum.Material.Wood
		)
		box(
			parent,
			"Flowers",
			Vector3.new(2, 0.5, 0.6),
			Vector3.new(cx + dx, 3.7, 3.4),
			Color3.fromRGB(226, 120, 130)
		)
		box(
			parent,
			"Shutter",
			Vector3.new(0.5, 2.6, 0.2),
			Vector3.new(cx + dx - 1.4 * (if dx < 0 then 1 else -1), 4.6, 3.1),
			green:Lerp(DARK, 0.4)
		)
	end
	-- Mailbox on a post and a bench against the west wall.
	box(
		parent,
		"MailPost",
		Vector3.new(0.3, 2.6, 0.3),
		Vector3.new(cx + 6, 1.3, 4.5),
		DARK_WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"Mailbox",
		Vector3.new(1, 0.9, 0.7),
		Vector3.new(cx + 6, 3, 4.5),
		Color3.fromRGB(60, 90, 140),
		Enum.Material.Metal
	)
	box(
		parent,
		"BenchSeat",
		Vector3.new(0.8, 0.4, 4),
		Vector3.new(cx - 5.2, 1.5, 0),
		WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"BenchBack",
		Vector3.new(0.3, 1.4, 4),
		Vector3.new(cx - 5.7, 2.4, 0),
		WOOD,
		Enum.Material.Wood
	)
	for _, dz in { -1.6, 1.6 } do
		box(
			parent,
			"BenchLeg",
			Vector3.new(0.8, 1.4, 0.3),
			Vector3.new(cx - 5.2, 0.7, dz),
			DARK,
			Enum.Material.Metal
		)
	end
end

-- Contract Board slab: x -5..5, 8 high, 1.5 thick at z -55; the notices read from the south (z -).
local function contractBoard(parent: Instance)
	local z = -55
	slab(parent, "BoardPad", 0, z, 16, 8, Color3.fromRGB(150, 146, 136))
	box(
		parent,
		"BoardRoof",
		Vector3.new(11.6, 0.6, 3.6),
		Vector3.new(0, 8.5, z),
		DARK,
		Enum.Material.Metal
	)
	-- Frame round the notice face.
	box(
		parent,
		"FrameTop",
		Vector3.new(10.4, 0.5, 0.4),
		Vector3.new(0, 7.8, z - 0.9),
		DARK_WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"FrameBottom",
		Vector3.new(10.4, 0.5, 0.4),
		Vector3.new(0, 1.2, z - 0.9),
		DARK_WOOD,
		Enum.Material.Wood
	)
	for _, dx in { -5.1, 5.1 } do
		box(
			parent,
			"FrameSide",
			Vector3.new(0.4, 6.8, 0.4),
			Vector3.new(dx, 4.5, z - 0.9),
			DARK_WOOD,
			Enum.Material.Wood
		)
	end
	-- Pinned notices on both faces: small paper rectangles in a loose grid, a few yellow ones.
	local paper = { WHITE, Color3.fromRGB(240, 226, 150), Color3.fromRGB(226, 214, 190) }
	local rng = Random.new(5512)
	for _, face in { -1, 1 } do
		for i = 0, 8 do
			local col, row = i % 3, i // 3
			local note = Kit.decor(
				parent,
				"Notice",
				Vector3.new(2.2, 2.6, 0.05),
				CFrame.new(
					-3.2 + col * 3.2,
					2.6 + row * 2.0 + rng:NextNumber(-0.2, 0.2),
					z + face * 0.8
				) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-5, 5))),
				paper[rng:NextInteger(1, #paper)] :: Color3
			)
			note.Name = "Notice"
		end
	end
	-- A bench and a stone planter on the south side.
	box(
		parent,
		"BenchSeat",
		Vector3.new(5, 0.4, 1.6),
		Vector3.new(7.5, 1.5, z - 3),
		WOOD,
		Enum.Material.Wood
	)
	box(
		parent,
		"BenchBack",
		Vector3.new(5, 1.4, 0.3),
		Vector3.new(7.5, 2.4, z - 3.8),
		WOOD,
		Enum.Material.Wood
	)
	for _, dx in { -2, 2 } do
		box(
			parent,
			"BenchLeg",
			Vector3.new(0.4, 1.4, 1.4),
			Vector3.new(7.5 + dx, 0.7, z - 3),
			DARK,
			Enum.Material.Metal
		)
	end
	box(
		parent,
		"PlanterWall",
		Vector3.new(3, 1.2, 3),
		Vector3.new(-8, 0.6, z - 2),
		Color3.fromRGB(150, 148, 140),
		Enum.Material.Concrete
	)
	box(
		parent,
		"PlanterShrub",
		Vector3.new(2.4, 1.4, 2.4),
		Vector3.new(-8, 1.9, z - 2),
		Color3.fromRGB(78, 120, 64)
	)
end

function HubDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "HubDetail"
	garage(folder)
	yardOffice(folder)
	contractBoard(folder)
	folder.Parent = props
end

return HubDetail
