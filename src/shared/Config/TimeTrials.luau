--!strict
-- TimeTrials (map lane, LAUNCH_SPECS L10 and UPDATE25_AND_3_SPECS A4): where the timing core looks. Data and pure
-- maths only. A route is an ordered list of boxes; the server (build lane's CheckpointService) checks the vehicle's
-- position against the NEXT box each Heartbeat. The first box starts the timer; for a lap the last box is the first
-- box again (the finish line), so a lap that skips a checkpoint never reaches the finish box and does not count.
--
-- A box is { name, center, yaw, size }: `yaw` is the angle (radians, about Y) of the box's long axis, which for the
-- Speedway is the direction of travel. size = (along, height, across). MapAudit checks that every Speedway box sits
-- on the oval road and that the Stunt Park zones match StuntPark.LANES.

local Roads = require(script.Parent.Roads)

export type Box = {
	name: string,
	center: Vector3,
	yaw: number,
	size: Vector3, -- X along the box's long axis, Y height, Z across
}

export type Route = {
	id: string,
	name: string,
	kind: string, -- "lap" (last box = first box) or "point" (separate start and finish)
	offRoad: boolean?, -- true for a route across open ground (MapAudit skips the on-road check)
	boxes: { Box },
}

local TimeTrials = {}

-- Speedway: centre and radii are the SpeedwayOval road in Config/Roads (centre line, 31 points, travelled in the
-- direction the points are listed: from the start line at the top, towards the west).
TimeTrials.SPEEDWAY_CENTER = Vector3.new(560, 0, -310)

local function speedwayBox(name: string, degrees: number): Box
	local a = math.rad(degrees)
	local rx, rz = Roads.SPEEDWAY_RX, Roads.SPEEDWAY_RZ
	local c = TimeTrials.SPEEDWAY_CENTER
	local tangentX = -rx * math.sin(a)
	local tangentZ = rz * math.cos(a)
	return {
		name = name,
		center = Vector3.new(c.X + rx * math.cos(a), 8, c.Z + rz * math.sin(a)),
		yaw = math.atan2(tangentZ, tangentX),
		-- 16 long, 16 high, 34 across: the road is 20 wide, so a truck two lanes off the line still counts.
		size = Vector3.new(16, 16, 34),
	}
end

-- Start/finish line at 90 degrees (top of the oval), then west, south and east checkpoints.
local START = speedwayBox("Start", 90)
local FINISH = speedwayBox("Finish", 90)

-- A checkpoint box at (x, z) facing the direction of travel towards (toX, toZ). 16 long, 16 high, 34 across.
local function legBox(name: string, x: number, z: number, toX: number, toZ: number): Box
	return {
		name = name,
		center = Vector3.new(x, 8, z),
		yaw = math.atan2(toZ - z, toX - x),
		size = Vector3.new(16, 16, 34),
	}
end

-- Lake Rust Shore: an off-road lap round the lake at radius 135 (the lake is radius 90 and its shore props stop at
-- 112), counter-clockwise from the west shore, where LakeRoad arrives.
TimeTrials.LAKE_CENTER = Vector3.new(-260, 0, 780)
TimeTrials.LAKE_RING = 135
local function shoreBox(name: string, degrees: number): Box
	local a = math.rad(degrees)
	local c = TimeTrials.LAKE_CENTER
	return {
		name = name,
		center = Vector3.new(
			c.X + TimeTrials.LAKE_RING * math.cos(a),
			8,
			c.Z + TimeTrials.LAKE_RING * math.sin(a)
		),
		yaw = math.atan2(math.cos(a), -math.sin(a)),
		size = Vector3.new(16, 16, 34),
	}
end

TimeTrials.routes = {
	PineRidgeTrail = {
		id = "PineRidgeTrail",
		name = "Pine Ridge Trail",
		kind = "point",
		boxes = {
			legBox("Start", -720, 1150, -808, 1252),
			legBox("Lumber camp", -896, 1372, -958, 1500),
			legBox("Ridge bend", -1040, 1612, -1118, 1716),
			legBox("Finish", -1118, 1716, -1160, 1770),
		},
	},
	IronworksLoop = {
		id = "IronworksLoop",
		name = "Ironworks Loop",
		kind = "lap",
		boxes = {
			legBox("Start", 880, 1120, 880, 1420),
			legBox("Dock corner", 880, 1420, 760, 1420),
			legBox("Dock Road", 760, 1420, 640, 1420),
			legBox("Connector", 564, 1370, 568, 1292),
			legBox("Low bend", 570, 1290, 700, 1170),
			legBox("Highway", 700, 1170, 780, 1020),
			legBox("South gate", 780, 1020, 880, 1050),
			legBox("Finish", 880, 1120, 880, 1420),
		},
	},
	LakeRustShore = {
		id = "LakeRustShore",
		name = "Lake Rust Shore",
		kind = "lap",
		offRoad = true,
		boxes = {
			shoreBox("Start", 180),
			shoreBox("South shore", 225),
			shoreBox("South turn", 270),
			shoreBox("East shore", 315),
			shoreBox("East turn", 360),
			shoreBox("North shore", 45),
			shoreBox("North turn", 90),
			shoreBox("North-west shore", 135),
			shoreBox("Finish", 180),
		},
	},
	SpeedwayLap = {
		id = "SpeedwayLap",
		name = "Salvage Speedway lap",
		kind = "lap",
		boxes = {
			START,
			speedwayBox("West turn", 180),
			speedwayBox("Back straight", 270),
			speedwayBox("East turn", 360),
			FINISH,
		},
	},
} :: { [string]: Route }

-- Is a world position inside a box? Pure maths, no Instances.
function TimeTrials.contains(box: Box, position: Vector3): boolean
	local dx = position.X - box.center.X
	local dz = position.Z - box.center.Z
	local dy = position.Y - box.center.Y
	local c, s = math.cos(box.yaw), math.sin(box.yaw)
	local along = dx * c + dz * s
	local across = -dx * s + dz * c
	return math.abs(along) <= box.size.X / 2
		and math.abs(across) <= box.size.Z / 2
		and math.abs(dy) <= box.size.Y / 2
end

-- Total centre-line length of a lap, studs (sum of straight legs between box centres is a floor; the oval is
-- measured around the ellipse by sampling).
function TimeTrials.speedwayLapLength(): number
	local rx, rz = Roads.SPEEDWAY_RX, Roads.SPEEDWAY_RZ
	local total = 0
	local previous = Vector3.new(rx, 0, 0)
	for step = 1, 360 do
		local a = math.rad(step)
		local point = Vector3.new(rx * math.cos(a), 0, rz * math.sin(a))
		total += (point - previous).Magnitude
		previous = point
	end
	return total
end

-- Stunt Park: take-off and landing zones for each jump lane (build lane records the distance from the last ramp
-- contact to the first ground contact). Lane numbers match StuntPark.LANES; MapAudit compares them.
TimeTrials.STUNT_CENTER_X = 860
TimeTrials.STUNT_START_Z = -266

export type JumpLane = {
	lane: number,
	launch: Box, -- the launch ramp
	landing: Box, -- the landing ramp
	gap: number, -- studs between the lip and the landing ramp
}

local LANE_DATA = {
	{ dx = -60, angle = 10, length = 24, gap = 8, landAngle = -10 },
	{ dx = 0, angle = 14, length = 30, gap = 14, landAngle = -12 },
	{ dx = 60, angle = 18, length = 38, gap = 20, landAngle = -14 },
}

TimeTrials.laneData = LANE_DATA -- MapAudit compares these with StuntPark.LANES

local function jumpLane(index: number, data: { [string]: number }): JumpLane
	local x = TimeTrials.STUNT_CENTER_X + data.dx
	local startZ = TimeTrials.STUNT_START_Z
	local lipZ = startZ - math.cos(math.rad(data.angle)) * data.length
	local lipY = 0.2 + math.sin(math.rad(data.angle)) * data.length
	local landY = lipY * 0.7
	local landLength = landY / math.sin(math.rad(-data.landAngle))
	local landZ0 = lipZ - data.gap
	local landZ1 = landZ0 - math.cos(math.rad(data.landAngle)) * landLength
	return {
		lane = index,
		launch = {
			name = "Launch " .. index,
			center = Vector3.new(x, 6, (startZ + lipZ) / 2),
			yaw = math.rad(-90), -- long axis runs along -Z, the way every jump is driven
			size = Vector3.new(math.abs(startZ - lipZ), 12, 16),
		},
		landing = {
			name = "Landing " .. index,
			center = Vector3.new(x, 6, (landZ0 + landZ1) / 2),
			yaw = math.rad(-90),
			size = Vector3.new(math.abs(landZ0 - landZ1), 12, 20),
		},
		gap = data.gap,
	}
end

TimeTrials.jumpLanes = {
	jumpLane(1, LANE_DATA[1]),
	jumpLane(2, LANE_DATA[2]),
	jumpLane(3, LANE_DATA[3]),
} :: { JumpLane }

return TimeTrials
