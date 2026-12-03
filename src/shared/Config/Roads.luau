--!strict
-- Roads: pure data and math for the road network (map lane, docs/MAP_LANE.md). No Instances are made here;
-- World/Roads.luau builds the Parts and World/MapAudit.luau uses clearance() to prove nothing sits on a road.
--
-- A road is a list of control points on y = 0. Curved roads are smoothed with a centripetal Catmull-Rom
-- spline and cut into straights about SAMPLE_STEP long (turns of about 20 degrees or less, trailer safe).
-- Each straight is ONE flat Part. Straight roads (straight = true) use their points as they are.

export type Road = {
	id: string,
	kind: string, -- "Highway" | "Dirt"
	surface: string, -- Part attribute Surface: "Asphalt" | "Dirt" (future grip hook)
	width: number,
	straight: boolean?,
	color: Color3?, -- road look overrides (boardwalks, snow)
	material: Enum.Material?,
	secret: boolean?, -- left off the map screen
	points: { Vector3 },
}

export type Segment = {
	roadId: string,
	kind: string,
	surface: string,
	width: number,
	a: Vector3,
	b: Vector3,
	color: Color3?,
	material: Enum.Material?,
}

local Roads = {}

Roads.HIGHWAY_WIDTH = 20 -- two lanes
Roads.DIRT_WIDTH = 14

-- Salvage Speedway oval (Session B): centre (560, -310), road centreline radii. Thirty points 12 degrees apart keep
-- the sharpest turn at the ends under the 25 degree audit limit.
Roads.SPEEDWAY_RX = 110
Roads.SPEEDWAY_RZ = 60
local function speedwayOval(): { Vector3 }
	local points = {}
	for step = 0, 30 do
		local angle = math.rad(90 + step * 12)
		table.insert(
			points,
			Vector3.new(
				560 + Roads.SPEEDWAY_RX * math.cos(angle),
				0,
				-310 + Roads.SPEEDWAY_RZ * math.sin(angle)
			)
		)
	end
	return points
end
Roads.SAMPLE_STEP = 60
Roads.ROAD_TOP = 0.2 -- road Parts are 0.4 thick, centered on y = 0
Roads.THICKNESS = 0.4

local function p(x: number, z: number): Vector3
	return Vector3.new(x, 0, z)
end

-- Heights (Session E). A control point may now carry a y. These build the frontier roads:
--   fillet(corners, radius, stepDeg): rounds every corner of a flat polyline with an arc (hairpins, pit rings).
--   profile(points, stops): sets y along a polyline; stops = { { fraction of flat length, y }, ... } ascending.
Roads.GRADE_LIMIT = 0.22 -- steepest allowed road segment (rise over flat run); Widowmaker Pass is about 0.19

local function flatLen(a: Vector3, b: Vector3): number
	return math.sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)
end

local function flatUnit(from: Vector3, to: Vector3): Vector3
	return Vector3.new(to.X - from.X, 0, to.Z - from.Z).Unit
end

local function fillet(corners: { Vector3 }, radius: number, stepDeg: number): { Vector3 }
	local out: { Vector3 } = { corners[1] }
	for i = 2, #corners - 1 do
		local corner = corners[i]
		local u1 = flatUnit(corner, corners[i - 1])
		local u2 = flatUnit(corner, corners[i + 1])
		local phi = math.acos(math.clamp(u1:Dot(u2), -1, 1))
		if phi > math.rad(172) then
			table.insert(out, corner)
			continue
		end
		local room = math.min(flatLen(corner, corners[i - 1]), flatLen(corner, corners[i + 1]))
			* 0.5
		local t = math.min(radius / math.tan(phi / 2), room)
		local r = t * math.tan(phi / 2)
		local centre = corner + (u1 + u2).Unit * (r / math.sin(phi / 2))
		local v0 = corner + u1 * t - centre
		local v1 = corner + u2 * t - centre
		local a0 = math.atan2(v0.Z, v0.X)
		local delta = math.atan2(v1.Z, v1.X) - a0
		while delta > math.pi do
			delta -= 2 * math.pi
		end
		while delta < -math.pi do
			delta += 2 * math.pi
		end
		local n = math.max(2, math.ceil(math.abs(delta) / math.rad(stepDeg)))
		for k = 0, n do
			local angle = a0 + delta * k / n
			table.insert(
				out,
				Vector3.new(centre.X + r * math.cos(angle), 0, centre.Z + r * math.sin(angle))
			)
		end
	end
	table.insert(out, corners[#corners])
	return out
end

local function profile(points: { Vector3 }, stops: { { number } }): { Vector3 }
	local cumulative: { number } = { 0 }
	for i = 2, #points do
		cumulative[i] = cumulative[i - 1] + flatLen(points[i - 1], points[i])
	end
	local total = cumulative[#points]
	local out: { Vector3 } = {}
	for i, point in points do
		local f = if total > 0 then cumulative[i] / total else 0
		local y = stops[#stops][2]
		for s = 2, #stops do
			if f <= stops[s][1] then
				local a, b = stops[s - 1], stops[s]
				y = a[2] + (b[2] - a[2]) * (f - a[1]) / math.max(1e-6, b[1] - a[1])
				break
			end
		end
		table.insert(out, Vector3.new(point.X, y, point.Z))
	end
	return out
end

-- Old Smokey: a stepped cone, 40 tiers of 5 studs; the road spirals up it 1.6 laps (about 9 percent).
Roads.VOLCANO = { x = 2000, z = 600, baseR = 300, height = 200, tier = 5 }
local function smokeySpiral(): { Vector3 }
	local v = Roads.VOLCANO
	local points: { Vector3 } = {}
	local startDeg, sweep = 250, 576
	for step = 0, sweep / 12 do
		local deg = startDeg + step * 12
		local y = v.height * (step * 12) / sweep
		local rho = v.baseR + 28 - y
		local a = math.rad(deg)
		table.insert(points, Vector3.new(v.x + rho * math.cos(a), y, v.z + rho * math.sin(a)))
	end
	return points
end

local function smokeyRoad(): { Vector3 }
	local out: { Vector3 } = { p(1560, 400), p(1640, 388) }
	for _, point in smokeySpiral() do
		table.insert(out, point)
	end
	return out
end

local WOOD_COLOR = Color3.fromRGB(110, 80, 52)
local SNOW_ROAD = Color3.fromRGB(205, 210, 218)

-- Main Street runs east-west at z = -84: north of the player yards (pads end at z -96), south of the hubs.
-- It passes 14 studs from the Cargo Spill and Highway Pileup anchors at (+-110, -70).
Roads.list = {
	{
		id = "MainStreet",
		kind = "Highway",
		surface = "Asphalt",
		width = Roads.HIGHWAY_WIDTH,
		straight = true,
		points = { p(-320, -84), p(320, -84) },
	},
	-- The loop: Westfield east gate -> Ironworks -> forest highway -> Pine Ridge -> Westfield west gate.
	{
		id = "LoopHighway",
		kind = "Highway",
		surface = "Asphalt",
		width = Roads.HIGHWAY_WIDTH,
		points = {
			p(320, -84),
			p(480, -84),
			p(620, -50),
			p(740, 60),
			p(820, 260),
			p(850, 520),
			p(830, 800),
			p(780, 1020), -- Ironworks south gate
			p(700, 1170),
			p(570, 1290),
			p(400, 1345),
			p(200, 1360),
			p(0, 1345),
			p(-200, 1355),
			p(-400, 1335), -- forest highway enters Pine Ridge
			p(-580, 1270),
			p(-720, 1150),
			p(-800, 960),
			p(-800, 720),
			p(-740, 480),
			p(-670, 260),
			p(-590, 90),
			p(-500, -30),
			p(-420, -78),
			p(-340, -84),
			p(-320, -84),
		},
	},
	-- Dirt shortcuts cut across the inside of the loop. Lower grip later (Surface = "Dirt").
	{
		id = "GateCutoff",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH,
		points = { p(340, -84), p(400, 200), p(520, 560), p(650, 860), p(780, 1020) },
	},
	{
		id = "LoggersTrail",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH,
		points = { p(-340, -84), p(-430, 300), p(-560, 720), p(-640, 1000), p(-720, 1150) },
	},
	-- Westfield town streets (M2). Straight roads with square corners; 12 wide streets, 10 wide yard roads.
	-- HubStreet runs between the Contract and Convoy boards (z -55) and the shop row (z -30), joined to Main Street at x +-70.
	{
		id = "HubStreet",
		kind = "Street",
		surface = "Asphalt",
		width = 12,
		straight = true,
		points = { p(-70, -84), p(-70, -44), p(70, -44), p(70, -84) },
	},
	-- Between the dealer (x 0) and County Trailer Sales (x 25); ends before the storm-size mud (z 30).
	{
		id = "TownSpine",
		kind = "Street",
		surface = "Asphalt",
		width = 10,
		straight = true,
		points = { p(12, -44), p(12, 20) },
	},
	-- Past the Yard Office, Starter Garage, Sorting Station and pickup delivery, out to the fuel station.
	{
		id = "GarageRoad",
		kind = "Street",
		surface = "Asphalt",
		width = 9,
		straight = true,
		points = { p(-62, 12), p(138, 12) },
	},
	-- Town Square approach (Session B): off the east end of GarageRoad, 38 studs north to the square's south edge.
	{
		id = "SquareRoad",
		kind = "Street",
		surface = "Asphalt",
		width = 9,
		straight = true,
		points = { p(138, 12), p(170, 12), p(170, 52) },
	},
	-- Speedway: a short road off the loop highway south of Westfield's east gate, and the oval itself.
	{
		id = "SpeedwayRoad",
		kind = "Street",
		surface = "Asphalt",
		width = 14,
		straight = true,
		points = { p(540, -72), p(560, -250) },
	},
	{
		id = "SpeedwayOval",
		kind = "Street",
		surface = "Asphalt",
		width = Roads.HIGHWAY_WIDTH,
		straight = true, -- 31 points 12 degrees apart are already round; smoothing a closed ring kinks the join
		points = speedwayOval(),
	},
	-- Stunt Park (Session E): a dirt road off the loop highway at (740, 60) south-east to the park's arch.
	{
		id = "StuntRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH,
		straight = true,
		points = { p(740, 60), p(800, -110), p(860, -232) },
	},
	-- Lake Rust (Session C): a dirt road off LoggersTrail down to the shore, ending at Reed's shack and pier.
	{
		id = "LakeRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH,
		straight = true,
		points = { p(-560, 720), p(-362, 775) },
	},
	-- Yard ring: every player yard slot touches a road within 7 studs (pads end at z -96, -176, x -130, 144).
	{
		id = "YardRing",
		kind = "Street",
		surface = "Asphalt",
		width = 10,
		straight = true,
		points = { p(-142, -84), p(-142, -252), p(156, -252), p(156, -84) },
	},
	{
		id = "YardMiddle",
		kind = "Street",
		surface = "Asphalt",
		width = 10,
		straight = true,
		points = { p(-142, -168), p(156, -168) },
	},
	-- Ironworks district (M3). Wide straight streets so the flatbed and trailers fit. The gate feeder leaves the
	-- loop highway at the gate checkpoint, the avenue runs north past both scrapyards to the dock road, and the
	-- dock connector ties the dock road back into the highway so the district is not a dead end. The connector
	-- bends in three gentle steps (about 25 to 38 degrees each) where it meets the dock road; a plain 90 degree corner
	-- threw the test truck wide into the loading docks.
	{
		id = "GateFeeder",
		kind = "Street",
		surface = "Asphalt",
		width = 14,
		straight = true,
		points = { p(780, 1020), p(880, 1050) },
	},
	{
		id = "IronworksAvenue",
		kind = "Street",
		surface = "Asphalt",
		width = 16,
		straight = true,
		points = { p(880, 1050), p(880, 1420) },
	},
	-- Runs between the two scrapyards (4 studs clear of each fence) out to the foundry.
	{
		id = "FoundryRoad",
		kind = "Street",
		surface = "Asphalt",
		width = 12,
		straight = true,
		points = { p(880, 1180), p(1130, 1180) },
	},
	-- The warehouse row faces this road; loading docks sit 1 stud off its north edge.
	{
		id = "DockRoad",
		kind = "Street",
		surface = "Asphalt",
		width = 14,
		straight = true,
		points = { p(640, 1420), p(1300, 1420) },
	},
	{
		id = "DockConnector",
		kind = "Street",
		surface = "Asphalt",
		width = 14,
		straight = true,
		points = { p(568, 1292), p(564, 1370), p(578, 1404), p(606, 1420), p(640, 1420) },
	},
	-- Pine Ridge (M4): narrow dirt trails. RidgeTrail continues LoggersTrail past the Pine Ridge checkpoint
	-- (-720,1150) into the forest: lumber camp, then the barn clearing at its end. OldGarageRoad leaves the
	-- forest highway for the abandoned garages. HiddenPath is a faint 6 wide track to the merchant clearing.
	{
		id = "RidgeTrail",
		kind = "Dirt",
		surface = "Dirt",
		width = 9,
		points = {
			p(-720, 1150),
			p(-808, 1252),
			p(-896, 1372),
			p(-958, 1500),
			p(-1040, 1612),
			p(-1118, 1716),
		},
	},
	{
		id = "OldGarageRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = 9,
		straight = true,
		points = { p(-452, 1320), p(-470, 1500) },
	},
	{
		id = "HiddenPath",
		kind = "Dirt",
		surface = "Dirt",
		width = 6,
		straight = true,
		points = { p(-958, 1500), p(-1110, 1412), p(-1150, 1345) },
	},
	-- Trails to the hidden barn spots in Config/Barn: every spot is within 40 studs of a road (MapAudit
	-- "Barn trail reach"). The south spot (49,-276) is already 9 studs from the yard ring.
	{
		id = "BarnTrailEast",
		kind = "Dirt",
		surface = "Dirt",
		width = 9,
		straight = true,
		points = { p(214, -84), p(214, 160) },
	},
	{
		id = "BarnTrailWest",
		kind = "Dirt",
		surface = "Dirt",
		width = 9,
		straight = true,
		points = { p(-263, -84), p(-263, 76) },
	},
	-- Frontier roads (Session E). Heights come from fillet() and profile() above.
	-- Crusher Quarry: off the loop at (850, 520), west to the rim, then down inside the pit walls (48 deep, about 6 percent).
	{
		id = "QuarryRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH * 1.6,
		straight = true,
		points = profile(
			fillet(
				{ p(850, 520), p(470, 548), p(140, 548), p(140, 852), p(360, 852), p(360, 700) },
				60,
				15
			),
			{ { 0, 0 }, { 0.27, 0 }, { 0.74, -48 }, { 1, -48 } }
		),
	},
	-- Slag Gorge: off the loop at (820, 260), east to the Rusty Mile Toll Bridge, then up Old Smokey.
	{
		id = "FlatsRoad",
		kind = "Highway",
		surface = "Asphalt",
		width = Roads.HIGHWAY_WIDTH,
		points = { p(820, 260), p(1020, 320), p(1240, 385), p(1440, 400) },
	},
	{
		id = "TollBridge",
		kind = "Highway",
		surface = "Asphalt",
		width = Roads.HIGHWAY_WIDTH,
		straight = true,
		points = { p(1440, 400), p(1560, 400) },
	},
	{
		id = "SmokeyRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH * 1.9,
		straight = true,
		points = smokeyRoad(),
	},
	-- The Dustbowl: SaltRoad west from the loop, Widowmaker Pass (about 17 percent, two hairpins) over the ridge,
	-- then down into the ghost town.
	{
		id = "SaltRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH,
		points = { p(-670, 260), p(-850, 256), p(-1000, 246), p(-1100, 240) },
	},
	{
		id = "WidowmakerPass",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH * 1.6,
		straight = true,
		points = profile(
			fillet(
				{
					p(-1100, 240),
					p(-1290, 240),
					p(-1290, 440),
					p(-1100, 440),
					p(-1100, 640),
					p(-1290, 640),
					p(-1420, 560),
					p(-1520, 450),
					p(-1640, 400),
					p(-1800, 380),
					p(-2000, 400),
				},
				70,
				15
			),
			{ { 0, 0 }, { 0.72, 60 }, { 1, 0 } }
		),
	},
	{
		id = "DustMain",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH,
		straight = true,
		points = { p(-2000, 400), p(-2320, 400) },
	},
	-- Bogwater: a boardwalk from the loop at (400, 1345) up the west side of the Ironworks, then planks across the bog.
	{
		id = "BogRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = 10,
		color = WOOD_COLOR,
		material = Enum.Material.WoodPlanks,
		points = {
			p(400, 1345),
			p(330, 1520),
			p(310, 1720),
			p(390, 1960),
			p(580, 2180),
			p(820, 2350),
			p(1060, 2450),
		},
	},
	{
		id = "BogEast",
		kind = "Dirt",
		surface = "Dirt",
		width = 8,
		color = WOOD_COLOR,
		material = Enum.Material.WoodPlanks,
		straight = true,
		points = { p(1060, 2450), p(1400, 2470) },
	},
	{
		id = "BogNorth",
		kind = "Dirt",
		surface = "Dirt",
		width = 8,
		color = WOOD_COLOR,
		material = Enum.Material.WoodPlanks,
		straight = true,
		points = { p(1180, 2460), p(1170, 2790) },
	},
	{
		id = "BogPier",
		kind = "Dirt",
		surface = "Dirt",
		width = 8,
		color = WOOD_COLOR,
		material = Enum.Material.WoodPlanks,
		straight = true,
		points = { p(1400, 2470), p(1400, 2680) },
	},
	-- Whiteout Valley (secret: left off every map): the Cold Road north from the loop at (200, 1360) to the Frost
	-- Gate at (0, 2640), then FrostRoad to the lodge.
	{
		id = "ColdRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH,
		color = SNOW_ROAD,
		material = Enum.Material.Snow,
		secret = true,
		points = {
			p(200, 1360),
			p(190, 1560),
			p(150, 1800),
			p(100, 2050),
			p(50, 2300),
			p(10, 2520),
			p(0, 2640),
		},
	},
	{
		id = "FrostRoad",
		kind = "Dirt",
		surface = "Dirt",
		width = Roads.DIRT_WIDTH,
		color = SNOW_ROAD,
		material = Enum.Material.Snow,
		secret = true,
		points = {
			p(0, 2640),
			p(5, 2760),
			p(30, 2880),
			p(70, 2990),
			p(110, 3090),
			p(120, 3180),
		},
	},
} :: { Road }

-- Places the driving test must pass, in loop order (DevMapDrive).
Roads.CHECKPOINTS = {
	{ name = "Ironworks gate", position = p(780, 1020), radius = 40 },
	{ name = "Pine Ridge", position = p(-720, 1150), radius = 40 },
}

-- Centripetal Catmull-Rom (Barry-Goldman form) through p1..p2 with p0 and p3 as neighbours.
local function splineSpan(
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	n: number
): { Vector3 }
	local function knot(t: number, a: Vector3, b: Vector3): number
		return t + math.max(1e-6, (b - a).Magnitude) ^ 0.5
	end
	local t0 = 0
	local t1 = knot(t0, p0, p1)
	local t2 = knot(t1, p1, p2)
	local t3 = knot(t2, p2, p3)
	local out = {}
	for i = 0, n - 1 do
		local t = t1 + (t2 - t1) * i / n
		local a1 = p0:Lerp(p1, (t - t0) / (t1 - t0))
		local a2 = p1:Lerp(p2, (t - t1) / (t2 - t1))
		local a3 = p2:Lerp(p3, (t - t2) / (t3 - t2))
		local b1 = a1:Lerp(a2, (t - t0) / (t2 - t0))
		local b2 = a2:Lerp(a3, (t - t1) / (t3 - t1))
		table.insert(out, b1:Lerp(b2, (t - t1) / (t2 - t1)))
	end
	return out
end

local function smooth(points: { Vector3 }): { Vector3 }
	local padded = { points[1] }
	for _, point in points do
		table.insert(padded, point)
	end
	table.insert(padded, points[#points])
	local out: { Vector3 } = {}
	for i = 2, #padded - 2 do
		local n = math.max(2, math.floor((padded[i + 1] - padded[i]).Magnitude / 15))
		for _, point in splineSpan(padded[i - 1], padded[i], padded[i + 1], padded[i + 2], n) do
			table.insert(out, point)
		end
	end
	table.insert(out, points[#points])
	return out
end

local function resample(poly: { Vector3 }, step: number): { Vector3 }
	local result = { poly[1] }
	local acc = 0
	local last = poly[1]
	for i = 2, #poly do
		local target = poly[i]
		local d = (target - last).Magnitude
		while acc + d >= step do
			last = last + (target - last) * ((step - acc) / d)
			table.insert(result, last)
			d = (target - last).Magnitude
			acc = 0
		end
		acc += d
		last = target
	end
	if (result[#result] - poly[#poly]).Magnitude > 1 then
		table.insert(result, poly[#poly])
	end
	return result
end

-- The ordered vertices of one road (a straight road returns its own control points).
function Roads.polyline(road: Road): { Vector3 }
	if road.straight then
		return road.points
	end
	return resample(smooth(road.points), Roads.SAMPLE_STEP)
end

local cached: { Segment }? = nil

-- Every straight of every road. Computed once.
function Roads.segments(): { Segment }
	if cached then
		return cached
	end
	local out: { Segment } = {}
	for _, road in Roads.list do
		local line = Roads.polyline(road)
		for i = 1, #line - 1 do
			table.insert(out, {
				roadId = road.id,
				kind = road.kind,
				surface = road.surface,
				width = road.width,
				a = line[i],
				b = line[i + 1],
				color = road.color,
				material = road.material,
			})
		end
	end
	cached = out
	return out
end

function Roads.get(id: string): Road?
	for _, road in Roads.list do
		if road.id == id then
			return road
		end
	end
	return nil
end

function Roads.length(road: Road): number
	local line = Roads.polyline(road)
	local total = 0
	for i = 1, #line - 1 do
		total += (line[i + 1] - line[i]).Magnitude
	end
	return total
end

local function flatDistanceToSegment(point: Vector3, a: Vector3, b: Vector3): number
	local abx, abz = b.X - a.X, b.Z - a.Z
	local lengthSq = abx * abx + abz * abz
	local t = 0
	if lengthSq > 0 then
		t = math.clamp(((point.X - a.X) * abx + (point.Z - a.Z) * abz) / lengthSq, 0, 1)
	end
	local dx = point.X - (a.X + abx * t)
	local dz = point.Z - (a.Z + abz * t)
	return math.sqrt(dx * dx + dz * dz)
end

-- Studs from a point to the nearest road edge (flat, ignores y). Negative means the point is on a road.
-- Returns the road id too.
function Roads.clearance(point: Vector3): (number, string?)
	local best = math.huge
	local bestId: string? = nil
	for _, seg in Roads.segments() do
		local c = flatDistanceToSegment(point, seg.a, seg.b) - seg.width / 2
		if c < best then
			best, bestId = c, seg.roadId
		end
	end
	return best, bestId
end

-- For spawners: true when a point is on a road or within `margin` studs of its edge (default 14, the Q13
-- corridor). Salvage and crates should reject any position where this is true.
function Roads.inCorridor(point: Vector3, margin: number?): boolean
	local c = Roads.clearance(point)
	return c < (margin or 14)
end

return Roads
