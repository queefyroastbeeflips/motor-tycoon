--!strict
-- StuntTest (map lane, Q17): Studio-only check of the Stunt Park pads with the production truck.
-- ServerStorage.DevStuntTest:Fire(player, "pads" | "ice") drives a fresh starter pickup down StuntRoad, through the
-- arch and over the five trampoline pads (five runs), or onto the ice pad slowly and back off. Results go to Output.
-- It lives here, not in the command bar, because a command-bar require gets its own copy of VehicleService whose
-- update loop never runs, so a truck spawned that way does not drive.

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local VehicleService = require(script.Parent.Parent.Services.VehicleService)

local StuntTest = {}

local START = Vector3.new(740, 3, 60)
local APPROACH = { Vector3.new(800, 0, -110), Vector3.new(860, 0, -232), Vector3.new(870, 0, -258) }
local TOP_SPEED = 55
local FULL_LOCK_ANGLE = 0.6

-- Drive the player's truck through waypoints the way MapDrive does (pure pursuit). onStep runs every 0.1 s.
-- Returns true when every waypoint was reached before the timeout.
local function drive(
	player: Player,
	waypoints: { Vector3 },
	speedCap: number?,
	timeout: number,
	onStep: ((seat: BasePart) -> ())?
): boolean
	local t0 = os.clock()
	local index = 1
	while index <= #waypoints and os.clock() - t0 < timeout do
		local v = VehicleService.get(player)
		if not v then
			return false
		end
		local seat = v.seat
		local pos = seat.Position
		local target = waypoints[index]
		local tx, tz = target.X - pos.X, target.Z - pos.Z
		local tLen = math.sqrt(tx * tx + tz * tz)
		if tLen < 14 then
			index += 1
		else
			local forward = v.model:GetPivot().LookVector
			local fLen = math.sqrt(forward.X * forward.X + forward.Z * forward.Z)
			local fx, fz = forward.X / fLen, forward.Z / fLen
			tx, tz = tx / tLen, tz / tLen
			local angle = math.atan2(fx * tz - fz * tx, fx * tx + fz * tz)
			local wanted = TOP_SPEED * math.clamp(1.2 - math.abs(angle) * 5, 0.3, 1)
			if speedCap then
				wanted = math.min(wanted, speedCap)
			end
			local throttle = if seat.AssemblyLinearVelocity.Magnitude > wanted then 0 else 1
			VehicleService.devDrive(
				player,
				throttle,
				math.clamp(angle / FULL_LOCK_ANGLE, -1, 1),
				0.3
			)
		end
		if onStep then
			onStep(seat)
		end
		task.wait(0.1)
	end
	return index > #waypoints
end

local function spawnAt(player: Player, from: Vector3, to: Vector3)
	VehicleService.spawnPickup(player, CFrame.lookAt(from, to))
	task.wait(1.5)
end

local function spawnAtStart(player: Player)
	spawnAt(player, START, Vector3.new(800, 3, -110))
end

local function runPads(player: Player)
	-- Straight at the pad column from 45 studs out, so the corner after the arch does not decide the result.
	local path = { Vector3.new(960, 0, -420) }
	for run = 1, 5 do
		spawnAt(player, Vector3.new(960, 3, -212), Vector3.new(960, 3, -420))
		local maxY, maxSpeed, flung, minUp = 0, 0, false, 1
		local reached = drive(player, path, nil, 40, function(seat)
			local pos = seat.Position
			if pos.Z < -262 and pos.Z > -362 then
				maxY = math.max(maxY, pos.Y)
				maxSpeed = math.max(maxSpeed, seat.AssemblyLinearVelocity.Magnitude)
				minUp = math.min(minUp, seat.CFrame.UpVector.Y)
			end
			if math.abs(pos.X - 860) > 150 or pos.Z < -470 then
				flung = true
			end
		end)
		task.wait(2)
		local v = VehicleService.get(player)
		local up = if v then v.seat.CFrame.UpVector.Y else 0
		print(
			string.format(
				"[StuntTest] pads run %d: reached=%s peakY=%.0f maxSpeed=%.0f minUpOnPads=%.2f finalUp=%.2f flung=%s",
				run,
				tostring(reached),
				maxY,
				maxSpeed,
				minUp,
				up,
				tostring(flung)
			)
		)
	end
	print("[StuntTest] pads done")
end

local function runIce(player: Player)
	local path = {}
	for _, p in APPROACH do
		table.insert(path, p)
	end
	table.insert(path, Vector3.new(890, 0, -262))
	table.insert(path, Vector3.new(890, 0, -330))
	spawnAtStart(player)
	local gotThere = drive(player, path, 12, 60, nil)
	-- Slowly onto the pad (about 10 studs/s), then straight on through and off the far side.
	local onPad = drive(player, { Vector3.new(890, 0, -385) }, 10, 20, nil)
	local t0 = os.clock()
	local off = drive(player, { Vector3.new(890, 0, -470) }, nil, 10, nil)
	local v = VehicleService.get(player)
	local z = if v then v.seat.Position.Z else 0
	print(
		string.format(
			"[StuntTest] ice: approach=%s onPad=%s exited=%s in %.1f s (z=%.0f, pad ends at -432)",
			tostring(gotThere),
			tostring(onPad),
			tostring(off),
			os.clock() - t0,
			z
		)
	)
end

function StuntTest.build()
	if not RunService:IsStudio() then
		return
	end
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevStuntTest"
	hook.Event:Connect(function(player: Player, which: string?)
		task.spawn(function()
			if which == "ice" then
				runIce(player)
			else
				runPads(player)
			end
		end)
	end)
	hook.Parent = ServerStorage
end

return StuntTest
