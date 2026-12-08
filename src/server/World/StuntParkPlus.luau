--!strict
-- StuntParkPlus (map lane overhaul v2, 2026-12-07): the owner's note was that the park should not be signs and
-- markings, it should be a cool spot to find and explore, bigger and better. So this is a junkyard playground
-- grown round the original park: a half pipe, "the Big One" mega ramp with a wrecked-car gap, a whoops track, a
-- container city you drive up, jump across and roll down, a scaffold lookout you climb on foot, kerbed ice,
-- tire walls and paint splashes. No instruction boards, no distance posts. Ramps are the same tilted slabs the
-- original park uses (Q17 physics proved those); the new ones keep angles modest and widths generous.
-- Solid pieces live in small Atomic models under Map.Buildings; everything else is decor under Map.Props.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local StuntPark = require(script.Parent.StuntPark)

local StuntParkPlus = {}

local THICK = 1.2
local DARK = Color3.fromRGB(34, 36, 42)
local STEEL = Color3.fromRGB(120, 126, 134)
local WHITE = Color3.fromRGB(240, 240, 234)
local YELLOW = Color3.fromRGB(240, 200, 60)
local RED = Color3.fromRGB(200, 56, 48)
local ORANGE = Color3.fromRGB(240, 130, 40)
local TEAL = Color3.fromRGB(40, 200, 190)
local CONCRETE = Color3.fromRGB(150, 150, 146)
local DIRT = Color3.fromRGB(122, 96, 66)
local LANE_NEON = { TEAL, YELLOW, RED }
local CONTAINER_COLORS = {
	Color3.fromRGB(176, 66, 48),
	Color3.fromRGB(52, 98, 150),
	Color3.fromRGB(70, 128, 84),
	Color3.fromRGB(214, 150, 50),
	Color3.fromRGB(120, 120, 126),
}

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

-- One tilted slab from `start` (a point on its top surface) along horizontal direction h. Positive angle climbs.
-- Returns the far end of the top surface. Optional legs keep tall slabs from floating.
local function slab(
	model: Model,
	name: string,
	start: Vector3,
	h: Vector3,
	angleDeg: number,
	length: number,
	width: number,
	color: Color3,
	material: Enum.Material?,
	legs: boolean
): Vector3
	local a = math.rad(angleDeg)
	local dir = h * math.cos(a) + Vector3.yAxis * math.sin(a)
	local normal = Vector3.yAxis * math.cos(a) - h * math.sin(a)
	local center = start + dir * (length / 2) - normal * (THICK / 2)
	Kit.solid(
		model,
		name,
		Vector3.new(width, THICK, length),
		CFrame.lookAt(center, center + dir),
		color,
		material or Enum.Material.Metal
	)
	if legs then
		local lateral = h:Cross(Vector3.yAxis)
		for _, t in { 0.4, 0.75, 1 } do
			local topY = start.Y + dir.Y * length * t - THICK
			if topY > 1 then
				local at = start + h * (math.cos(a) * length * t)
				for _, side in { -1, 1 } do
					Kit.solid(
						model,
						name .. "Leg",
						Vector3.new(1.2, topY, 1.2),
						Vector3.new(at.X, topY / 2, at.Z) + lateral * side * (width / 2 - 1),
						DARK,
						Enum.Material.Metal
					)
				end
			end
		end
	end
	return start + dir * length
end

-- A curve of six slabs steepening from 12 to 72 degrees, like the original quarter pipe.
local function curve(
	model: Model,
	name: string,
	start: Vector3,
	h: Vector3,
	width: number,
	color: Color3
): Vector3
	local cursor = start
	for step = 1, 6 do
		cursor = slab(
			model,
			name .. step,
			cursor,
			h,
			step * 12,
			4.5,
			width,
			color,
			Enum.Material.Concrete,
			false
		)
	end
	return cursor
end

local function graffitiColor(rng: Random): Color3
	local palette = {
		TEAL,
		YELLOW,
		RED,
		ORANGE,
		WHITE,
		Color3.fromRGB(190, 90, 200),
		Color3.fromRGB(80, 150, 230),
	}
	return palette[rng:NextInteger(1, #palette)]
end

local function car(parent: Instance, at: Vector3, yaw: number, color: Color3, crushed: boolean)
	local base = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local h = if crushed then 1.1 else 1.8
	box(
		parent,
		"CarBody",
		Vector3.new(5, h, 10),
		base * CFrame.new(0, 1.2 + h / 2, 0),
		color,
		Enum.Material.Metal
	)
	box(
		parent,
		"CarCabin",
		Vector3.new(4.4, if crushed then 0.8 else 1.5, 5),
		base * CFrame.new(0, 1.2 + h + 0.5, -0.4),
		color:Lerp(DARK, 0.3),
		Enum.Material.Metal
	)
	box(
		parent,
		"CarGlass",
		Vector3.new(4.5, 0.9, 4.6),
		base * CFrame.new(0, 1.2 + h + 0.5, -0.4),
		Color3.fromRGB(120, 150, 170),
		Enum.Material.Glass
	)
	for _, sx in { -2.5, 2.5 } do
		for _, sz in { -3, 3 } do
			local w = Kit.decor(
				parent,
				"CarWheel",
				Vector3.new(1, 2.2, 2.2),
				base * CFrame.new(sx, 1.1, sz),
				DARK,
				Enum.Material.Rubber
			)
			w.Shape = Enum.PartType.Cylinder
		end
	end
end

-- The original three lanes keep their ramps; each gets a coloured neon edge and a wreck or two in its gap.
local function lanes(parent: Instance)
	for index, l in StuntPark.LANES do
		local a = math.rad(l.angle)
		local startPt = Vector3.new(l.x, 0.2, StuntPark.START_Z)
		local dir = Vector3.new(0, math.sin(a), -math.cos(a))
		local normal = Vector3.new(0, math.cos(a), math.sin(a))
		for _, side in { -1, 1 } do
			local mid = startPt
				+ dir * (l.length / 2)
				+ normal * 0.7
				+ Vector3.new(side * (StuntPark.RAMP_WIDTH / 2 - 0.2), 0, 0)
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
				LANE_NEON[index]
			)
		end
		local lipZ = StuntPark.lipZ(l)
		local rng = Random.new(900 + index)
		for k = 0, math.floor(l.gap / 11) do
			car(
				parent,
				Vector3.new(l.x + rng:NextNumber(-2, 2), 0, lipZ - 5.5 - k * 11),
				rng:NextNumber(-0.2, 0.2),
				CONTAINER_COLORS[rng:NextInteger(1, #CONTAINER_COLORS)],
				k % 2 == 1
			)
		end
	end
end

local function halfpipe(map: Instance, props: Instance)
	local model = Kit.building(map, "Building_StuntHalfpipe", "StuntPark", "StuntPark")
	local z, width = -446, 26
	local westTop =
		curve(model, "PipeW", Vector3.new(786, 0.2, z), Vector3.new(-1, 0, 0), width, CONCRETE)
	local eastTop =
		curve(model, "PipeE", Vector3.new(816, 0.2, z), Vector3.new(1, 0, 0), width, CONCRETE)
	for _, info in { { top = westTop, dir = -1 }, { top = eastTop, dir = 1 } } do
		local cx = info.top.X + info.dir * 5
		Kit.solid(
			model,
			"PipeDeck",
			Vector3.new(10, info.top.Y - 0.6, width),
			Vector3.new(cx, (info.top.Y - 0.6) / 2, z),
			Color3.fromRGB(110, 112, 118),
			Enum.Material.Concrete
		)
		Kit.solid(
			model,
			"PipeDeckTop",
			Vector3.new(10, 1.2, width),
			Vector3.new(cx, info.top.Y - 0.6, z),
			CONCRETE,
			Enum.Material.Concrete
		)
		neon(
			props,
			"PipeCoping",
			Vector3.new(0.5, 0.3, width),
			Vector3.new(info.top.X, info.top.Y + 0.15, z),
			YELLOW
		)
		for _, dz in { -width / 2 + 0.4, width / 2 - 0.4 } do
			for i = 0, 2 do
				box(
					props,
					"PipePost",
					Vector3.new(0.3, 2.4, 0.3),
					Vector3.new(cx + info.dir * (-3 + i * 3), info.top.Y + 1.2, z + dz),
					STEEL,
					Enum.Material.Metal
				)
			end
			box(
				props,
				"PipeRail",
				Vector3.new(7, 0.25, 0.25),
				Vector3.new(cx, info.top.Y + 2.3, z + dz),
				STEEL,
				Enum.Material.Metal
			)
		end
	end
	-- Paint splashed down the floor, a couple of tires at the foot.
	local rng = Random.new(41)
	for i = 0, 5 do
		local d = Props.cylinder(
			props,
			"PipePaint",
			0.05,
			rng:NextNumber(4, 8),
			Vector3.new(791 + i * 5, 0.22, z + rng:NextNumber(-8, 8)),
			graffitiColor(rng),
			{ collide = false, query = false, shadow = false }
		)
		d.Name = "PipePaint"
	end
end

local function megaRamp(map: Instance, props: Instance)
	local model = Kit.building(map, "Building_StuntBigOne", "StuntPark", "StuntPark")
	local x, startZ = 1040, -275
	local angle, length, gap, landAngle = 20, 64, 26, -16
	-- Dirt runway so the run-up reads as a place.
	box(
		props,
		"Runway",
		Vector3.new(22, 0.1, 78),
		Vector3.new(x, 0.22, startZ + 38),
		DIRT,
		Enum.Material.Ground
	)
	local lip = slab(
		model,
		"BigLaunch",
		Vector3.new(x, 0.2, startZ),
		Vector3.new(0, 0, -1),
		angle,
		length,
		20,
		Color3.fromRGB(214, 80, 52),
		Enum.Material.Metal,
		true
	)
	local landStart = Vector3.new(x, lip.Y * 0.7, lip.Z - gap)
	local landLength = landStart.Y / math.sin(math.rad(-landAngle))
	slab(
		model,
		"BigLanding",
		landStart,
		Vector3.new(0, 0, -1),
		landAngle,
		landLength,
		28,
		Color3.fromRGB(226, 128, 40),
		Enum.Material.Metal,
		true
	)
	local landing = model:FindFirstChild("BigLanding")
	if landing then
		landing:SetAttribute("StuntZone", "Landing")
		landing:SetAttribute("JumpLane", 4)
		landing:SetAttribute("GapStuds", gap)
	end
	local launch = model:FindFirstChild("BigLaunch")
	if launch then
		launch:SetAttribute("StuntZone", "Launch")
		launch:SetAttribute("JumpLane", 4)
	end
	-- Neon edges and rails up the ramp.
	local a = math.rad(angle)
	local dir = Vector3.new(0, math.sin(a), -math.cos(a))
	local normal = Vector3.new(0, math.cos(a), math.sin(a))
	for _, side in { -1, 1 } do
		local mid = Vector3.new(x + side * 9.8, 0.2, startZ) + dir * (length / 2) + normal * 0.7
		box(
			props,
			"BigRail",
			Vector3.new(0.4, 1.4, length),
			CFrame.lookAt(mid, mid + dir),
			DARK,
			Enum.Material.Metal
		)
		local top = mid + normal * 0.8
		neon(props, "BigNeon", Vector3.new(0.3, 0.3, length), CFrame.lookAt(top, top + dir), ORANGE)
	end
	-- Wrecks to clear in the gap (decor only), and a scaffold flag tower at the lip.
	local rng = Random.new(77)
	for k = 0, 2 do
		car(
			props,
			Vector3.new(x + rng:NextNumber(-3, 3), 0, lip.Z - 6 - k * 9),
			rng:NextNumber(-0.15, 0.15),
			CONTAINER_COLORS[rng:NextInteger(1, #CONTAINER_COLORS)],
			k == 1
		)
	end
	for _, side in { -1, 1 } do
		local bx = x + side * 14
		for _, dx in { -2, 2 } do
			for _, dz in { -2, 2 } do
				box(
					props,
					"ScaffoldPost",
					Vector3.new(0.5, 24, 0.5),
					Vector3.new(bx + dx, 12, lip.Z + 6 + dz),
					STEEL,
					Enum.Material.Metal
				)
			end
		end
		for y = 6, 24, 6 do
			box(
				props,
				"ScaffoldBeam",
				Vector3.new(4.5, 0.3, 0.3),
				Vector3.new(bx, y, lip.Z + 4),
				STEEL,
				Enum.Material.Metal
			)
			box(
				props,
				"ScaffoldBeam",
				Vector3.new(4.5, 0.3, 0.3),
				Vector3.new(bx, y, lip.Z + 8),
				STEEL,
				Enum.Material.Metal
			)
		end
		box(
			props,
			"ScaffoldFlag",
			Vector3.new(5, 3, 0.15),
			Vector3.new(bx + side * 2.5, 22.5, lip.Z + 6),
			if side < 0 then RED else YELLOW,
			Enum.Material.Fabric
		)
	end
end

local function whoops(map: Instance)
	local model = Kit.building(map, "Building_StuntWhoops", "StuntPark", "StuntPark")
	local cursor = Vector3.new(1092, 0.2, -285)
	local h = Vector3.new(0, 0, -1)
	for i = 1, 10 do
		local crest = cursor
		cursor = slab(model, "WhoopUp" .. i, crest, h, 11, 7, 14, DIRT, Enum.Material.Ground, false)
		cursor =
			slab(model, "WhoopDown" .. i, cursor, h, -11, 7, 14, DIRT, Enum.Material.Ground, false)
	end
end

local function containerCity(map: Instance, props: Instance)
	local model = Kit.building(map, "Building_StuntContainers", "StuntPark", "StuntPark")
	local x = 722
	local rng = Random.new(2026)
	local function container(cx: number, cy: number, cz: number)
		local color = CONTAINER_COLORS[rng:NextInteger(1, #CONTAINER_COLORS)]
		Kit.solid(
			model,
			"Container",
			Vector3.new(14, 5.05, 12),
			Vector3.new(cx, cy + 2.525, cz),
			color,
			Enum.Material.Metal
		)
		box(
			props,
			"ContainerDoor",
			Vector3.new(14.1, 4.2, 0.2),
			Vector3.new(cx, cy + 2.6, cz - 6.05),
			color:Lerp(DARK, 0.45),
			Enum.Material.Metal
		)
		for k = -1, 1 do
			box(
				props,
				"ContainerRib",
				Vector3.new(0.3, 4.6, 12.1),
				Vector3.new(cx + k * 4.5, cy + 2.5, cz),
				color:Lerp(WHITE, 0.12),
				Enum.Material.Metal
			)
		end
	end
	-- Ramp up to the first roof (about 10 studs), two layers of containers, a 14 stud gap, a second roof, a ramp down.
	local rampEnd = slab(
		model,
		"ContainerRampUp",
		Vector3.new(x, 0.2, -262),
		Vector3.new(0, 0, -1),
		14,
		41,
		14,
		Color3.fromRGB(110, 114, 120),
		Enum.Material.Metal,
		true
	)
	local topY = rampEnd.Y
	local z = rampEnd.Z - 6
	for _, layer in { 0, 5.05 } do
		container(x, layer, z)
		container(x, layer, z - 12)
	end
	local gapEnd = z - 12 - 6 - 14
	local z2 = gapEnd - 6
	for _, layer in { 0, 5.05 } do
		container(x, layer, z2)
		container(x, layer, z2 - 12)
	end
	slab(
		model,
		"ContainerRampDown",
		Vector3.new(x, topY, z2 - 12 - 6),
		Vector3.new(0, 0, -1),
		-14,
		topY / math.sin(math.rad(14)),
		14,
		Color3.fromRGB(110, 114, 120),
		Enum.Material.Metal,
		true
	)
	-- A side shelf of containers beside the route, a few crates on the first roof, a hanging lamp strip (neon, no light).
	for i = 0, 2 do
		container(x + 17, 0, z + 6 - i * 12)
	end
	for i = 0, 3 do
		box(
			props,
			"RoofCrate",
			Vector3.new(2.2, 2.2, 2.2),
			Vector3.new(
				x + (i % 2) * 3 - 5,
				topY + 1.1 + (if i == 3 then 2.2 else 0),
				z - 2 - (i // 2) * 3
			),
			Color3.fromRGB(150, 110, 70),
			Enum.Material.Wood
		)
	end
	neon(props, "RoofStrip", Vector3.new(12, 0.2, 0.2), Vector3.new(x, topY + 4, z - 11), ORANGE)
	-- A crushed car cube stack at the foot of the ramp.
	for i = 0, 2 do
		box(
			props,
			"CarCube",
			Vector3.new(5, 4, 5),
			Vector3.new(x - 14, 2 + (if i == 2 then 4 else 0), -274 - (i % 2) * 5.2),
			Color3.fromRGB(110 + i * 20, 96, 90),
			Enum.Material.Metal
		)
	end
end

local function lookout(map: Instance, props: Instance)
	local model = Kit.building(map, "Building_StuntLookout", "StuntPark", "StuntPark")
	local cx, cz, height = 1000, -462, 26
	for _, dx in { -4, 4 } do
		for _, dz in { -4, 4 } do
			Kit.solid(
				model,
				"TowerLeg",
				Vector3.new(0.8, height, 0.8),
				Vector3.new(cx + dx, height / 2, cz + dz),
				STEEL,
				Enum.Material.Metal
			)
		end
	end
	Kit.solid(
		model,
		"TowerDeck",
		Vector3.new(10.4, 0.8, 10.4),
		Vector3.new(cx, height + 0.4, cz),
		Color3.fromRGB(110, 78, 52),
		Enum.Material.WoodPlanks
	)
	for y = 6, height - 2, 6 do
		for _, d in { -4, 4 } do
			box(
				props,
				"TowerBrace",
				Vector3.new(8.4, 0.3, 0.3),
				Vector3.new(cx, y, cz + d),
				STEEL,
				Enum.Material.Metal
			)
			box(
				props,
				"TowerBrace",
				Vector3.new(0.3, 0.3, 8.4),
				Vector3.new(cx + d, y, cz),
				STEEL,
				Enum.Material.Metal
			)
		end
	end
	-- Rails round the deck, a couch, a lamp, a flag.
	for _, d in { -5, 5 } do
		box(
			props,
			"TowerRail",
			Vector3.new(10.4, 1.4, 0.2),
			Vector3.new(cx, height + 1.5, cz + d),
			STEEL,
			Enum.Material.Metal
		)
		box(
			props,
			"TowerRail",
			Vector3.new(0.2, 1.4, 10.4),
			Vector3.new(cx + d, height + 1.5, cz),
			STEEL,
			Enum.Material.Metal
		)
	end
	box(
		props,
		"Couch",
		Vector3.new(5, 1.4, 2),
		Vector3.new(cx - 1, height + 1.5, cz + 3),
		Color3.fromRGB(150, 60, 56),
		Enum.Material.Fabric
	)
	box(
		props,
		"CouchBack",
		Vector3.new(5, 1.6, 0.6),
		Vector3.new(cx - 1, height + 2.4, cz + 3.9),
		Color3.fromRGB(130, 50, 48),
		Enum.Material.Fabric
	)
	neon(
		props,
		"TowerLamp",
		Vector3.new(0.6, 0.6, 0.6),
		Vector3.new(cx + 3, height + 3.2, cz - 3),
		YELLOW
	)
	box(
		props,
		"TowerPole",
		Vector3.new(0.3, 8, 0.3),
		Vector3.new(cx - 4, height + 4, cz - 4),
		STEEL,
		Enum.Material.Metal
	)
	box(
		props,
		"TowerFlag",
		Vector3.new(4, 2.4, 0.1),
		Vector3.new(cx - 2, height + 7, cz - 4),
		RED,
		Enum.Material.Fabric
	)
	-- A walkable stair slab up the east face, with cleats so it reads as steps.
	slab(
		model,
		"TowerStairs",
		Vector3.new(cx + 38, 0.2, cz),
		Vector3.new(-1, 0, 0),
		38,
		41.9,
		4.2,
		Color3.fromRGB(110, 78, 52),
		Enum.Material.WoodPlanks,
		false
	)
	for i = 1, 14 do
		local t = i / 15
		local p = Vector3.new(cx + 38, 0.2, cz)
			+ (
					Vector3.new(-1, 0, 0) * math.cos(math.rad(38))
					+ Vector3.yAxis * math.sin(math.rad(38))
				)
				* (41.9 * t)
		box(
			props,
			"StairCleat",
			Vector3.new(0.4, 0.3, 4.2),
			p + Vector3.yAxis * 0.2,
			Color3.fromRGB(80, 58, 40),
			Enum.Material.Wood
		)
	end
	-- A stash of crates tucked under the tower, behind a tire wall.
	for i = 0, 3 do
		box(
			props,
			"StashCrate",
			Vector3.new(2.4, 2.4, 2.4),
			Vector3.new(
				cx - 2 + (i % 2) * 2.6,
				1.2 + (if i == 3 then 2.4 else 0),
				cz + 1 + (i // 2) * 2.6
			),
			Color3.fromRGB(140, 104, 66),
			Enum.Material.Wood
		)
	end
	neon(props, "StashGlow", Vector3.new(1, 1, 1), Vector3.new(cx - 0.8, 2.4, cz + 1.2), TEAL)
end

local function tires(props: Instance)
	-- Tire walls along the south and east edges and little clusters here and there.
	local rng = Random.new(31)
	local function stack(x: number, z: number)
		for i = 0, rng:NextInteger(1, 2) do
			Props.cylinder(
				props,
				"WallTire",
				1.3,
				3.4,
				Vector3.new(x, i * 1.3, z),
				Color3.fromRGB(26, 26, 28),
				{ collide = false, query = false, shadow = false, material = Enum.Material.Rubber }
			)
		end
	end
	for x = 740, 1120, 7 do
		stack(x + rng:NextNumber(-1, 1), -478)
	end
	for z = -262, -470, -8 do
		stack(1124, z + rng:NextNumber(-1, 1))
	end
end

local function paint(props: Instance)
	local rng = Random.new(808)
	Kit.scatter(22, 4401, 745, 1120, -470, -262, 4, nil, function(at, r)
		local d = Props.cylinder(
			props,
			"PaintSplash",
			0.05,
			r:NextNumber(3, 9),
			Vector3.new(at.X, 0.24, at.Z),
			graffitiColor(rng),
			{ collide = false, query = false, shadow = false }
		)
		d.Name = "PaintSplash"
	end)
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
	neon(parent, "ArchNeon", Vector3.new(38, 0.3, 0.3), Vector3.new(c.X, 17.9, ez + 1.6), ORANGE)
end

local function bleachers(parent: Instance, c: Vector3)
	local x0, zc = c.X - 30, -308
	for tier = 0, 2 do
		local h = 1.4 + tier * 1.4
		box(
			parent,
			"BleacherTier",
			Vector3.new(3.2, h, 24),
			Vector3.new(x0 + 4.8 - tier * 3.2, h / 2, zc),
			Color3.fromRGB(150, 146, 138),
			Enum.Material.Concrete
		)
		for i = 0, 7 do
			box(
				parent,
				"Seat",
				Vector3.new(2.2, 0.25, 2.2),
				Vector3.new(x0 + 5 - tier * 3.2, h + 0.15, zc - 10.5 + i * 3),
				if (i + tier) % 2 == 0 then RED else WHITE,
				Enum.Material.Plastic
			)
		end
	end
end

local function quarter(parent: Instance)
	local qx = StuntPark.QUARTER_X
	local topY, topZ = StuntPark.quarterTop()
	neon(parent, "Coping", Vector3.new(22, 0.3, 0.5), Vector3.new(qx, topY + 0.15, topZ), YELLOW)
	for _, side in { -1, 1 } do
		for i = 0, 4 do
			box(
				parent,
				"DeckPost",
				Vector3.new(0.3, 2.2, 0.3),
				Vector3.new(qx + side * 10.8, topY + 1.1, topZ - 1 - i * 3.2),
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
end

local function bounce(parent: Instance, c: Vector3)
	for i = 1, 5 do
		local z = -270 - (i - 1) * 20
		Props.cylinder(
			parent,
			"BounceRing",
			0.1,
			19.5,
			Vector3.new(c.X + 100, 0.05, z),
			WHITE,
			{ collide = false, query = false, shadow = false }
		)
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
end

local function ice(parent: Instance, c: Vector3)
	local cx, cz = c.X + 20, -400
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
end

function StuntParkPlus.build(props: Instance)
	local map = props.Parent :: Instance
	local c = StuntPark.CENTER
	local folder = Instance.new("Folder")
	folder.Name = "StuntParkPlus"
	lanes(folder)
	plaza(folder, c)
	bleachers(folder, c)
	quarter(folder)
	bounce(folder, c)
	ice(folder, c)
	tires(folder)
	paint(folder)
	halfpipe(map, folder)
	megaRamp(map, folder)
	whoops(map)
	containerCity(map, folder)
	lookout(map, folder)
	folder.Parent = props
end

return StuntParkPlus
