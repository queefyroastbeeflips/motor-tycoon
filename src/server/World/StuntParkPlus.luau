--!strict
-- StuntParkPlus (map lane overhaul, 2026-12-07): turns the Stunt Park from bare slabs into a venue, using the
-- lane numbers StuntPark exports (so the physics Q17 proved are untouched). Decor only (no collision, no query).
-- What it adds: distance posts every 5 studs from each lip (so every jump reads as a number), chevrons, neon rails
-- and a checkered lip on the launch ramps, stripe bands on the landings, a paved entry plaza and a how-to board,
-- a one-way return lane with arrows, bleachers between lanes 1 and 2, quarter pipe coping and rails, rings round
-- the bounce pads, a kerbed ice pad with slalom cones and a neon outline round the whole pad.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local StuntPark = require(script.Parent.StuntPark)

local StuntParkPlus = {}

local DARK = Color3.fromRGB(34, 36, 42)
local WHITE = Color3.fromRGB(240, 240, 234)
local YELLOW = Color3.fromRGB(240, 200, 60)
local RED = Color3.fromRGB(200, 56, 48)
local ORANGE = Color3.fromRGB(240, 130, 40)
local TEAL = Color3.fromRGB(40, 200, 190)
local STEEL = Color3.fromRGB(120, 126, 134)
local LANE_NEON = { TEAL, YELLOW, RED }

local function neon(
	parent: Instance,
	name: string,
	size: Vector3,
	at: CFrame | Vector3,
	color: Color3
)
	return Kit.decor(parent, name, size, at, color, Enum.Material.Neon)
end

local function box(
	parent: Instance,
	name: string,
	size: Vector3,
	at: CFrame | Vector3,
	color: Color3,
	material: Enum.Material?
)
	return Kit.decor(parent, name, size, at, color, material)
end

local function lane(parent: Instance, index: number, l: typeof(StuntPark.LANES[1]))
	local a = math.rad(l.angle)
	local startPt = Vector3.new(l.x, 0.2, StuntPark.START_Z)
	local dir = Vector3.new(0, math.sin(a), -math.cos(a))
	local normal = Vector3.new(0, math.cos(a), math.sin(a))
	local color = LANE_NEON[index]
	local half = StuntPark.RAMP_WIDTH / 2

	-- Rails with a neon strip on both sides of the launch ramp.
	for _, side in { -1, 1 } do
		local mid = startPt
			+ dir * (l.length / 2)
			+ normal * 0.7
			+ Vector3.new(side * (half - 0.2), 0, 0)
		box(
			parent,
			"RampRail",
			Vector3.new(0.4, 1.4, l.length),
			CFrame.lookAt(mid, mid + dir),
			DARK,
			Enum.Material.Metal
		)
		local top = mid + normal * 0.8
		neon(
			parent,
			"RampNeon",
			Vector3.new(0.25, 0.25, l.length),
			CFrame.lookAt(top, top + dir),
			color
		)
	end

	-- Chevrons pointing up the ramp.
	local s = 3
	while s < l.length - 3 do
		local p = startPt + dir * s + normal * 0.09
		local base = CFrame.lookAt(p, p + dir)
		for _, side in { -1, 1 } do
			box(
				parent,
				"Chevron",
				Vector3.new(4.4, 0.06, 0.8),
				base * CFrame.new(side * 1.9, 0, 0) * CFrame.Angles(0, math.rad(-side * 38), 0),
				WHITE
			)
		end
		s += 5
	end

	-- Checkered lip across the end of the launch ramp.
	local lipPoint = startPt + dir * (l.length - 0.6) + normal * 0.09
	local lipBase = CFrame.lookAt(lipPoint, lipPoint + dir)
	for i = 0, 7 do
		box(
			parent,
			"LipCheck",
			Vector3.new(2, 0.06, 1.2),
			lipBase * CFrame.new(-7 + i * 2 + 1, 0, 0),
			if i % 2 == 0 then WHITE else DARK
		)
	end

	-- Distance posts every 5 studs beyond the lip, both sides, yellow plates on the tens.
	local lipZ = StuntPark.lipZ(l)
	for d = 5, l.gap + 36, 5 do
		for _, side in { -1, 1 } do
			local x = l.x + side * 13.5
			local z = lipZ - d
			local ten = d % 10 == 0
			box(
				parent,
				"DistPost",
				Vector3.new(0.3, 3.2, 0.3),
				Vector3.new(x, 1.6, z),
				STEEL,
				Enum.Material.Metal
			)
			Props.sign(
				parent,
				"DistPlate",
				tostring(d),
				Vector3.new(3.2, 1.7, 0.2),
				Vector3.new(x, 3.6, z),
				Vector3.new(-side, 0, 0),
				if ten then YELLOW else WHITE,
				DARK
			)
		end
	end

	-- Landing ramp stripe bands (red and white) so the landing reads from the air.
	local lipY = 0.2 + math.sin(a) * l.length
	local landStart = Vector3.new(l.x, lipY * 0.7, lipZ - l.gap)
	local la = math.rad(l.landAngle)
	local ldir = Vector3.new(0, math.sin(la), -math.cos(la))
	local lnormal = Vector3.new(0, math.cos(la), math.sin(la))
	local landLength = landStart.Y / math.sin(-la)
	for k = 1, 4 do
		local p = landStart + ldir * (landLength * k / 5) + lnormal * 0.09
		box(
			parent,
			"LandBand",
			Vector3.new(StuntPark.LAND_WIDTH, 0.06, 1.4),
			CFrame.lookAt(p, p + ldir),
			if k % 2 == 0 then WHITE else RED
		)
	end

	-- Lane number overhead is already on the lane sign; add a bright pennant on a pole at the lip.
	local poleBase = Vector3.new(l.x + half + 2.2, 0, lipZ + 1)
	box(
		parent,
		"LipPole",
		Vector3.new(0.3, 8, 0.3),
		poleBase + Vector3.new(0, 4, 0),
		STEEL,
		Enum.Material.Metal
	)
	box(
		parent,
		"LipFlag",
		Vector3.new(3.4, 2, 0.1),
		poleBase + Vector3.new(1.7, 7, 0),
		color,
		Enum.Material.Fabric
	)
end

local function plaza(parent: Instance, c: Vector3)
	local ez = StuntPark.ENTRY_Z
	box(
		parent,
		"Plaza",
		Vector3.new(96, 0.14, 24),
		Vector3.new(c.X, 0.2, ez - 8),
		Color3.fromRGB(176, 172, 162),
		Enum.Material.Concrete
	)
	for _, dx in { -44, -22, 0, 22, 44 } do
		box(
			parent,
			"PlazaStripe",
			Vector3.new(0.8, 0.06, 24),
			Vector3.new(c.X + dx, 0.3, ez - 8),
			WHITE
		)
	end
	-- Neon under the arch beam.
	neon(parent, "ArchNeon", Vector3.new(38, 0.3, 0.3), Vector3.new(c.X, 17.9, ez + 1.6), ORANGE)
	-- How-to board, on two posts, facing the road.
	for _, dx in { -7, 7 } do
		box(
			parent,
			"BoardPost",
			Vector3.new(0.5, 9, 0.5),
			Vector3.new(c.X - 30 + dx, 4.5, ez + 7),
			DARK,
			Enum.Material.Metal
		)
	end
	Props.sign(
		parent,
		"HowTo",
		"HOW TO JUMP\n1  AIM AT A RAMP\n2  FLY\n3  READ THE POSTS\nBIGGER LANE = BIGGER AIR",
		Vector3.new(16, 8, 0.4),
		Vector3.new(c.X - 30, 8.4, ez + 7),
		Vector3.new(0, 0, 1),
		DARK,
		YELLOW
	)
end

local function returnLane(parent: Instance, c: Vector3)
	local x = c.X + 30
	local z0, z1 = -262, -346
	local mid = (z0 + z1) / 2
	box(
		parent,
		"ReturnStrip",
		Vector3.new(14, 0.1, math.abs(z1 - z0)),
		Vector3.new(x, 0.22, mid),
		Color3.fromRGB(62, 64, 70),
		Enum.Material.Asphalt
	)
	for _, side in { -1, 1 } do
		box(
			parent,
			"ReturnEdge",
			Vector3.new(0.4, 0.06, math.abs(z1 - z0)),
			Vector3.new(x + side * 6.8, 0.3, mid),
			WHITE
		)
	end
	local z = z1 + 4
	while z < z0 - 2 do
		box(parent, "ReturnDash", Vector3.new(0.4, 0.06, 4), Vector3.new(x, 0.3, z), YELLOW)
		z += 12
	end
	z = z1 + 10
	while z < z0 - 4 do
		for _, side in { -1, 1 } do
			-- Arrow chevrons pointing north (+Z), back towards the plaza.
			box(
				parent,
				"ReturnArrow",
				Vector3.new(3.2, 0.06, 0.7),
				CFrame.new(x + side * 1.4, 0.31, z) * CFrame.Angles(0, math.rad(side * 40), 0),
				WHITE
			)
		end
		z += 12
	end
	Props.sign(
		parent,
		"ReturnSign",
		"RETURN LANE",
		Vector3.new(9, 2.4, 0.3),
		Vector3.new(x, 6, z1 - 3),
		Vector3.new(0, 0, 1),
		DARK,
		WHITE
	)
	box(
		parent,
		"ReturnSignPost",
		Vector3.new(0.4, 6, 0.4),
		Vector3.new(x, 3, z1 - 3.4),
		STEEL,
		Enum.Material.Metal
	)
end

local function bleachers(parent: Instance, c: Vector3)
	-- Between lane 1 and lane 2, facing east towards lane 2's landing.
	local x0, zc = c.X - 30, -308
	for tier = 0, 2 do
		local h = 1.4 + tier * 1.4
		box(
			parent,
			"BleacherTier",
			Vector3.new(3.2, h, 24),
			Vector3.new(x0 + 4.8 - tier * 3.2 - 0.0, h / 2, zc),
			Color3.fromRGB(150, 146, 138),
			Enum.Material.Concrete
		)
		for i = 0, 7 do
			box(
				parent,
				"Seat",
				Vector3.new(2.2, 0.25, 2.2),
				Vector3.new(x0 + 4.8 - tier * 3.2 + 0.2, h + 0.15, zc - 10.5 + i * 3),
				if (i + tier) % 2 == 0 then RED else WHITE,
				Enum.Material.Plastic
			)
		end
	end
	box(
		parent,
		"BleacherRail",
		Vector3.new(0.3, 1.4, 24),
		Vector3.new(x0 + 6.6, 2.1, zc),
		STEEL,
		Enum.Material.Metal
	)
	Props.sign(
		parent,
		"BleacherSign",
		"BEST SEATS",
		Vector3.new(8, 2, 0.3),
		Vector3.new(x0 - 4, 7, zc),
		Vector3.new(1, 0, 0),
		RED,
		WHITE
	)
	box(
		parent,
		"BleacherSignPost",
		Vector3.new(0.4, 7, 0.4),
		Vector3.new(x0 - 4.2, 3.5, zc),
		STEEL,
		Enum.Material.Metal
	)
end

local function quarter(parent: Instance)
	local qx = StuntPark.QUARTER_X
	local topY, topZ = StuntPark.quarterTop()
	neon(parent, "Coping", Vector3.new(22, 0.3, 0.5), Vector3.new(qx, topY + 0.15, topZ), YELLOW)
	for _, side in { -1, 1 } do
		for i = 0, 4 do
			local z = topZ - 1 - i * 3.2
			box(
				parent,
				"DeckPost",
				Vector3.new(0.3, 2.2, 0.3),
				Vector3.new(qx + side * 10.8, topY + 1.1, z),
				STEEL,
				Enum.Material.Metal
			)
		end
		box(
			parent,
			"DeckRail",
			Vector3.new(0.25, 0.25, 14),
			Vector3.new(qx + side * 10.8, topY + 2.1, topZ - 7),
			STEEL,
			Enum.Material.Metal
		)
	end
	for _, dx in { -9, 9 } do
		box(
			parent,
			"AirPost",
			Vector3.new(0.5, 9, 0.5),
			Vector3.new(qx + dx, topY + 4.5, topZ - 13.4),
			DARK,
			Enum.Material.Metal
		)
	end
	Props.sign(
		parent,
		"AirSign",
		"GET AIR",
		Vector3.new(14, 4, 0.4),
		Vector3.new(qx, topY + 8.6, topZ - 13.4),
		Vector3.new(0, 0, 1),
		ORANGE,
		WHITE
	)
	Props.sign(
		parent,
		"PipeSign",
		"QUARTER PIPE",
		Vector3.new(11, 2.4, 0.3),
		Vector3.new(qx, 6, StuntPark.QUARTER_START_Z + 8),
		Vector3.new(0, 0, 1),
		DARK,
		WHITE
	)
	box(
		parent,
		"PipeSignPost",
		Vector3.new(0.4, 6, 0.4),
		Vector3.new(qx, 3, StuntPark.QUARTER_START_Z + 8.4),
		STEEL,
		Enum.Material.Metal
	)
end

local function bounce(parent: Instance, c: Vector3)
	for i = 1, 5 do
		local z = -270 - (i - 1) * 20
		local ring = Props.cylinder(
			parent,
			"BounceRing",
			0.1,
			19.5,
			Vector3.new(c.X + 100, 0.05, z),
			WHITE,
			{ collide = false, query = false, shadow = false }
		)
		ring.Name = "BounceRing"
		Props.cylinder(
			parent,
			"BounceDot",
			0.1,
			5,
			Vector3.new(c.X + 100, 0.36, z),
			if i % 2 == 0 then YELLOW else ORANGE,
			{ collide = false, query = false, shadow = false }
		)
	end
	Props.sign(
		parent,
		"BounceSign",
		"BOUNCE ZONE",
		Vector3.new(12, 3, 0.3),
		Vector3.new(c.X + 100, 6.5, -256),
		Vector3.new(0, 0, 1),
		TEAL,
		DARK
	)
	for _, dx in { -5, 5 } do
		box(
			parent,
			"BounceSignPost",
			Vector3.new(0.4, 6.5, 0.4),
			Vector3.new(c.X + 100 + dx, 3.25, -256.2),
			STEEL,
			Enum.Material.Metal
		)
	end
end

local function ice(parent: Instance, c: Vector3)
	local cx, cz = c.X + 20, -400
	-- Kerb round the pad, red and white in short runs.
	for i = 0, 7 do
		local col = if i % 2 == 0 then RED else WHITE
		box(
			parent,
			"KerbN",
			Vector3.new(8, 0.5, 1.6),
			Vector3.new(cx - 28 + i * 8, 0.25, cz + 32.8),
			col,
			Enum.Material.Concrete
		)
		box(
			parent,
			"KerbS",
			Vector3.new(8, 0.5, 1.6),
			Vector3.new(cx - 28 + i * 8, 0.25, cz - 32.8),
			col,
			Enum.Material.Concrete
		)
		box(
			parent,
			"KerbW",
			Vector3.new(1.6, 0.5, 8),
			Vector3.new(cx - 32.8, 0.25, cz - 28 + i * 8),
			col,
			Enum.Material.Concrete
		)
		box(
			parent,
			"KerbE",
			Vector3.new(1.6, 0.5, 8),
			Vector3.new(cx + 32.8, 0.25, cz - 28 + i * 8),
			col,
			Enum.Material.Concrete
		)
	end
	-- Slalom cones zig-zagging across the ice.
	for i = 0, 6 do
		local x = cx + (if i % 2 == 0 then -9 else 9)
		local z = cz + 24 - i * 8
		box(
			parent,
			"SlalomCone",
			Vector3.new(1.4, 2.2, 1.4),
			Vector3.new(x, 1.4, z),
			ORANGE,
			Enum.Material.Plastic
		)
		box(
			parent,
			"SlalomStripe",
			Vector3.new(1.45, 0.5, 1.45),
			Vector3.new(x, 1.5, z),
			WHITE,
			Enum.Material.Plastic
		)
	end
	-- Checkered flag poles at the corners.
	for _, dx in { -34, 34 } do
		for _, dz in { -34, 34 } do
			box(
				parent,
				"IcePole",
				Vector3.new(0.3, 9, 0.3),
				Vector3.new(cx + dx, 4.5, cz + dz),
				STEEL,
				Enum.Material.Metal
			)
			box(
				parent,
				"IceFlag",
				Vector3.new(3, 2, 0.1),
				Vector3.new(cx + dx + 1.5, 8, cz + dz),
				YELLOW,
				Enum.Material.Fabric
			)
		end
	end
end

local function outline(parent: Instance, c: Vector3)
	local zc = c.Z - 10
	neon(parent, "PadNeonN", Vector3.new(230, 0.12, 0.5), Vector3.new(c.X, 0.28, zc + 100), TEAL)
	neon(parent, "PadNeonS", Vector3.new(230, 0.12, 0.5), Vector3.new(c.X, 0.28, zc - 100), TEAL)
	neon(parent, "PadNeonW", Vector3.new(0.5, 0.12, 200), Vector3.new(c.X - 115, 0.28, zc), TEAL)
	neon(parent, "PadNeonE", Vector3.new(0.5, 0.12, 200), Vector3.new(c.X + 115, 0.28, zc), TEAL)
end

function StuntParkPlus.build(props: Instance)
	local c = StuntPark.CENTER
	local folder = Instance.new("Folder")
	folder.Name = "StuntParkPlus"
	for index, l in StuntPark.LANES do
		lane(folder, index, l)
	end
	plaza(folder, c)
	returnLane(folder, c)
	bleachers(folder, c)
	quarter(folder)
	bounce(folder, c)
	ice(folder, c)
	outline(folder, c)
	folder.Parent = props
end

return StuntParkPlus
