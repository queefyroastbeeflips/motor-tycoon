--!strict
-- StuntPark (map lane, Session E): the Salvage Speedway's wild cousin, east of it (centre 860, -340). Toys that are
-- fun with no reward (docs/MAP_FUN_PLAN.md, "Toys that are fun with no reward"): three jump ramps of rising size with
-- landing ramps, a quarter pipe, a row of bouncy pads and an ice drift pad. StuntRoad (Config/Roads) brings you in
-- from the loop highway. Everything solid is one Atomic Model under Map.Buildings; thin decor sits under Map.Props.
-- Ramps are tilted slabs (no WedgePart direction guessing) that all run towards -Z, so every jump is driven south.
-- Physics numbers (gaps, bounce, ice) are estimates until a truck has driven them in Studio.

local CollectionService = game:GetService("CollectionService")

local Props = require(script.Parent.Props)

local StuntPark = {}

StuntPark.CENTER = Vector3.new(860, 0, -340)
StuntPark.ENTRY_Z = -246 -- the arch; the road ends 14 studs north of it
StuntPark.START_Z = -266 -- every jump lane starts here and is driven south
StuntPark.RAMP_WIDTH = 16
StuntPark.LAND_WIDTH = 20

-- Jump lanes, small to big. StuntParkPlus reads these to place distance posts, chevrons and neon.
StuntPark.LANES = {
	{ x = StuntPark.CENTER.X - 60, angle = 10, length = 24, gap = 8, landAngle = -10 },
	{ x = StuntPark.CENTER.X, angle = 14, length = 30, gap = 14, landAngle = -12 },
	{ x = StuntPark.CENTER.X + 60, angle = 18, length = 38, gap = 20, landAngle = -14 },
}

-- z of a lane's lip (the far end of the launch ramp).
function StuntPark.lipZ(lane: { angle: number, length: number }): number
	return StuntPark.START_Z - math.cos(math.rad(lane.angle)) * lane.length
end

-- Quarter pipe: x, top height and the z where the curve meets the deck.
StuntPark.QUARTER_X = StuntPark.CENTER.X - 100
StuntPark.QUARTER_START_Z = -352
function StuntPark.quarterTop(): (number, number)
	local z, y = StuntPark.QUARTER_START_Z, 0.2
	for step = 1, 6 do
		local a = math.rad(step * 12)
		z -= math.cos(a) * 4.5
		y += math.sin(a) * 4.5
	end
	return y, z
end

local THICK = 1.2
local DARK = Color3.fromRGB(44, 46, 52)
local CONCRETE = Color3.fromRGB(150, 150, 146)
local ORANGE = Color3.fromRGB(226, 128, 40)
local YELLOW = Color3.fromRGB(232, 196, 50)
local RED = Color3.fromRGB(176, 52, 44)
local WHITE = Color3.fromRGB(236, 234, 226)
local TEAL = Color3.fromRGB(40, 170, 160)
local ICE = Color3.fromRGB(176, 214, 232)

local function solid(
	model: Model,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	return Props.part(
		model,
		name,
		size,
		CFrame.new(position),
		color,
		{ collide = true, query = true, material = material }
	)
end

local function decor(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	return Props.part(
		parent,
		name,
		size,
		CFrame.new(position),
		color,
		{ collide = false, query = false, shadow = false, material = material }
	)
end

-- One tilted slab running towards -Z from `start` (a point on its top surface). Positive angle climbs, negative
-- descends. Returns the far end of the top surface. Pillars under the slab keep it from floating.
local function ramp(
	model: Model,
	name: string,
	start: Vector3,
	angleDeg: number,
	length: number,
	width: number,
	color: Color3,
	pillars: boolean
): Vector3
	local a = math.rad(angleDeg)
	local dir = Vector3.new(0, math.sin(a), -math.cos(a))
	local normal = Vector3.new(0, math.cos(a), math.sin(a))
	local mid = start + dir * (length / 2)
	local center = mid - normal * (THICK / 2)
	Props.part(
		model,
		name,
		Vector3.new(width, THICK, length),
		CFrame.lookAt(center, center + dir),
		color,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	if pillars then
		for _, t in { 0.55, 1 } do
			local topY = start.Y + dir.Y * length * t - THICK
			if topY > 1 then
				for _, side in { -1, 1 } do
					solid(
						model,
						name .. "Leg",
						Vector3.new(1.2, topY, 1.2),
						Vector3.new(
							start.X + side * (width / 2 - 1),
							topY / 2,
							start.Z + dir.Z * length * t
						),
						DARK,
						Enum.Material.Metal
					)
				end
			end
		end
	end
	return start + dir * length
end

local function tireStack(parent: Instance, position: Vector3, count: number)
	for i = 1, count do
		Props.cylinder(
			parent,
			"Tire",
			1.4,
			3.4,
			position + Vector3.new(0, (i - 1) * 1.4, 0),
			Color3.fromRGB(26, 26, 28),
			{ collide = false }
		)
	end
end

function StuntPark.build(map: Instance)
	local buildings = map:FindFirstChild("Buildings") :: Instance
	local props = map:FindFirstChild("Props") :: Instance
	local c = StuntPark.CENTER

	local model = Instance.new("Model")
	model.Name = "Building_StuntPark"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Place", "StuntPark")
	CollectionService:AddTag(model, "StuntPark")
	model.Parent = buildings

	-- The pad: a flat dark slab so the park reads as a place (decor only; trucks drive on the ground beneath).
	decor(
		props,
		"StuntPad",
		Vector3.new(230, 0.2, 200),
		Vector3.new(c.X, 0.1, c.Z - 10),
		Color3.fromRGB(88, 88, 84),
		Enum.Material.Concrete
	)

	-- Entrance arch over the road end: two pillars, a beam and the sign facing the road (north).
	local ez = StuntPark.ENTRY_Z
	for _, dx in { -18, 18 } do
		solid(
			model,
			"ArchPillar",
			Vector3.new(3, 18, 3),
			Vector3.new(c.X + dx, 9, ez),
			ORANGE,
			Enum.Material.Metal
		)
	end
	solid(
		model,
		"ArchBeam",
		Vector3.new(40, 3, 3),
		Vector3.new(c.X, 19.5, ez),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		model,
		"ArchSign",
		"STUNT PARK",
		Vector3.new(30, 5, 0.4),
		Vector3.new(c.X, 19.5, ez + 1.7),
		Vector3.new(0, 0, 1),
		ORANGE,
		WHITE
	)
	Props.sign(
		props,
		"ArchSubSign",
		"HOW HIGH? HOW FAR?",
		Vector3.new(26, 3, 0.3),
		Vector3.new(c.X, 15.5, ez + 1.7),
		Vector3.new(0, 0, 1),
		DARK,
		YELLOW
	)

	-- Ticket booth beside the entrance (free, the sign says so).
	solid(
		model,
		"BoothBody",
		Vector3.new(7, 7, 6),
		Vector3.new(c.X + 30, 3.5, ez - 6),
		RED,
		Enum.Material.Wood
	)
	solid(
		model,
		"BoothRoof",
		Vector3.new(8.4, 0.8, 7.4),
		Vector3.new(c.X + 30, 7.4, ez - 6),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		props,
		"BoothSign",
		"FREE ENTRY",
		Vector3.new(6, 1.6, 0.3),
		Vector3.new(c.X + 30, 5.2, ez - 2.9),
		Vector3.new(0, 0, 1),
		WHITE,
		RED
	)

	-- Three jump lanes, small to big, all driven south from z = -262. Gaps are what a pickup at about 50 studs/s
	-- can plausibly clear (estimates).
	local lanes = StuntPark.LANES
	local startZ = StuntPark.START_Z
	for index, lane in lanes do
		local launchStart = Vector3.new(lane.x, 0.2, startZ)
		local launchEnd = ramp(
			model,
			"LaunchRamp" .. index,
			launchStart,
			lane.angle,
			lane.length,
			16,
			YELLOW,
			true
		)
		local landStart = Vector3.new(lane.x, launchEnd.Y * 0.7, launchEnd.Z - lane.gap)
		local landLength = landStart.Y / math.sin(math.rad(-lane.landAngle))
		ramp(model, "LandingRamp" .. index, landStart, lane.landAngle, landLength, 20, ORANGE, true)
		-- Hooks for a future jump score (build lane reads these; nothing here pays or tracks).
		local landing = model:FindFirstChild("LandingRamp" .. index)
		if landing then
			landing:SetAttribute("StuntZone", "Landing")
			landing:SetAttribute("JumpLane", index)
			landing:SetAttribute("GapStuds", lane.gap)
		end
		local launch = model:FindFirstChild("LaunchRamp" .. index)
		if launch then
			launch:SetAttribute("StuntZone", "Launch")
			launch:SetAttribute("JumpLane", index)
		end
		Props.sign(
			props,
			"LaneSign" .. index,
			string.format("JUMP %d\n%d STUDS", index, lane.gap),
			Vector3.new(7, 3.4, 0.3),
			Vector3.new(lane.x - 12, 5, startZ + 12),
			Vector3.new(0, 0, 1),
			DARK,
			WHITE
		)
		tireStack(props, Vector3.new(lane.x - 10, 0, launchEnd.Z - lane.gap / 2), 2)
		tireStack(props, Vector3.new(lane.x + 10, 0, launchEnd.Z - lane.gap / 2), 2)
	end

	-- Quarter pipe: six short slabs whose angle steepens from 12 to 72 degrees make a curve, then a flat deck.
	local qx = c.X - 100
	local cursor = Vector3.new(qx, 0.2, -352)
	for step = 1, 6 do
		cursor = ramp(model, "QuarterPipe" .. step, cursor, step * 12, 4.5, 22, CONCRETE, false)
	end
	solid(
		model,
		"QuarterDeck",
		Vector3.new(22, THICK, 14),
		Vector3.new(qx, cursor.Y - THICK / 2, cursor.Z - 7),
		CONCRETE,
		Enum.Material.Concrete
	)
	solid(
		model,
		"QuarterBack",
		Vector3.new(22, cursor.Y, 1.2),
		Vector3.new(qx, cursor.Y / 2, cursor.Z - 14),
		DARK,
		Enum.Material.Metal
	)

	-- Trampoline pads: elasticity 0.8 with a heavy elasticity weight so they win the contact average. Flat (0.3 high) and
	-- wide (16) so a truck rolls onto them instead of tripping on the edge. Q17: five straight runs, all upright.
	for i = 1, 5 do
		local pad = Props.cylinder(
			model,
			"TrampolinePad",
			0.3,
			16,
			Vector3.new(c.X + 100, 0, -270 - (i - 1) * 20),
			TEAL,
			{ collide = true, query = true, material = Enum.Material.SmoothPlastic }
		)
		pad.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.4, 0.8, 1, 100)
		pad:SetAttribute("Trampoline", true)
	end

	-- Ice drift pad: low friction (0.1), friction weight high, top flush with the ground (top at 0.05). At 0.02 and 0.5
	-- high a truck entering at 10 studs/s stopped at the edge and sat there spinning (Q17 truck run).
	local ice = solid(
		model,
		"IcePad",
		Vector3.new(64, 0.5, 64),
		Vector3.new(c.X + 20, -0.2, -400),
		ICE,
		Enum.Material.Ice
	)
	ice.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.1, 0, 100, 1)
	ice:SetAttribute("IcePad", true)
	Props.sign(
		props,
		"IceSign",
		"ICE DRIFT",
		Vector3.new(10, 3, 0.3),
		Vector3.new(c.X + 20, 5, -366),
		Vector3.new(0, 0, 1),
		ICE,
		DARK
	)

	-- Pennant flags along the east edge and lamps at the corners.
	for i = 0, 11 do
		local z = -270 - i * 14
		decor(
			props,
			"FlagPole",
			Vector3.new(0.4, 9, 0.4),
			Vector3.new(c.X + 122, 4.5, z),
			DARK,
			nil
		)
		decor(
			props,
			"Flag",
			Vector3.new(0.2, 2.2, 3.4),
			Vector3.new(c.X + 122, 8, z - 1.8),
			if i % 2 == 0 then RED else YELLOW,
			nil
		)
	end
	for _, spot in
		{
			Vector3.new(c.X - 118, 0, -252),
			Vector3.new(c.X + 118, 0, -252),
			Vector3.new(c.X - 118, 0, -420),
			Vector3.new(c.X + 118, 0, -420),
		}
	do
		Props.lamp(props, spot)
	end
end

return StuntPark
