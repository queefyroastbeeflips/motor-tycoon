--!strict
-- MapDrive: Studio-only driving test for the map lane (docs/MAP_LANE.md, M1 acceptance).
-- A bot drives the starter pickup around the whole loop (Westfield east gate -> Ironworks -> Pine Ridge ->
-- Westfield west gate -> back along Main Street) with a pure pursuit steering rule and prints the elapsed
-- time at each checkpoint. It reports FELL (below the ground) and STUCK (no progress for several seconds).
--
--   game.ServerStorage.DevMapDrive:Fire(game.Players:GetPlayers()[1])           -- the loop
--   game.ServerStorage.DevMapDrive:Fire(player, 300)                            -- with a 300 s timeout
-- The result is also written to Workspace attribute MapDriveResult.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local MapBudget = require(ReplicatedStorage.Shared.Config.MapBudget)
local RoadsConfig = require(ReplicatedStorage.Shared.Config.Roads)
local VehicleService = require(script.Parent.Parent.Services.VehicleService)

local MapDrive = {}

local TICK = 0.1
local POINT_SPACING = 20 -- the route is densified to this spacing
local LOOKAHEAD_POINTS = 2 -- steer toward the point this many steps ahead (about 40 studs)
local SEARCH_WINDOW = 12 -- how far ahead of the last progress the nearest point may be
local STUCK_SECONDS = 5
local STUCK_STUDS = 20
local FINISH_RADIUS = 30
local FULL_LOCK_ANGLE = math.rad(25)

local running = false

-- The loop as one ordered list of points: LoopHighway from the east gate around to the west gate, then
-- Main Street west to east back to the start. Densified so pure pursuit has points to chase.
local function loopRoute(): { Vector3 }
	local sparse: { Vector3 } = {}
	local loop = RoadsConfig.get("LoopHighway")
	local main = RoadsConfig.get("MainStreet")
	if not loop or not main then
		return sparse
	end
	for _, point in RoadsConfig.polyline(loop) do
		table.insert(sparse, point)
	end
	for i, point in RoadsConfig.polyline(main) do
		if i > 1 then
			table.insert(sparse, point)
		end
	end
	local dense: { Vector3 } = { sparse[1] }
	for i = 2, #sparse do
		local a, b = sparse[i - 1], sparse[i]
		local steps = math.max(1, math.ceil((b - a).Magnitude / POINT_SPACING))
		for s = 1, steps do
			table.insert(dense, a:Lerp(b, s / steps))
		end
	end
	return dense
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function MapDrive.run(player: Player, timeoutSeconds: number?)
	if running then
		warn("[MapDrive] a drive is already running")
		return
	end
	local route = loopRoute()
	if #route < 3 then
		warn("[MapDrive] no route")
		return
	end
	running = true
	local timeout = timeoutSeconds or (MapBudget.MAX_LOOP_SECONDS + 60)

	-- Put a fresh starter pickup at the start, facing along the road.
	local start = route[1]
	local heading = (route[2] - route[1]).Unit
	VehicleService.spawnPickup(player, CFrame.lookAt(start, start + heading))
	task.wait(1.0)
	local vehicle = VehicleService.get(player)
	if not vehicle then
		warn("[MapDrive] vehicle did not spawn")
		running = false
		return
	end

	local t0 = os.clock()
	local index = 1
	local travelled = 0
	local lastPos = vehicle.seat.Position
	local lastProgressIndex = 1
	local lastProgressTime = t0
	local checkpointDone: { [string]: boolean } = {}
	local outcome = "TIMEOUT"
	local finalIndex = #route

	print(
		string.format(
			"[MapDrive] start: %d points, %.0f studs",
			#route,
			(#route - 1) * POINT_SPACING
		)
	)

	while os.clock() - t0 < timeout do
		local v = VehicleService.get(player)
		if not v then
			outcome = "VEHICLE LOST"
			break
		end
		local pos = v.seat.Position
		travelled += flatDistance(pos, lastPos)
		lastPos = pos

		if pos.Y < -20 then
			outcome = string.format("FELL at (%.0f, %.0f, %.0f)", pos.X, pos.Y, pos.Z)
			break
		end

		-- Nearest route point in a window ahead of the last progress.
		local best, bestDist = index, math.huge
		for i = index, math.min(finalIndex, index + SEARCH_WINDOW) do
			local d = flatDistance(route[i], pos)
			if d < bestDist then
				best, bestDist = i, d
			end
		end
		index = best

		for _, checkpoint in RoadsConfig.CHECKPOINTS do
			if
				not checkpointDone[checkpoint.name]
				and flatDistance(pos, checkpoint.position) <= checkpoint.radius
			then
				checkpointDone[checkpoint.name] = true
				print(
					string.format(
						"[MapDrive] checkpoint %s at %.1f s (%.0f studs travelled)",
						checkpoint.name,
						os.clock() - t0,
						travelled
					)
				)
			end
		end

		if index >= finalIndex - 1 and flatDistance(pos, route[finalIndex]) <= FINISH_RADIUS then
			outcome = "FINISHED"
			break
		end

		if index - lastProgressIndex >= STUCK_STUDS / POINT_SPACING then
			lastProgressIndex = index
			lastProgressTime = os.clock()
		elseif os.clock() - lastProgressTime >= STUCK_SECONDS then
			outcome = string.format(
				"STUCK at (%.0f, %.0f) route point %d of %d",
				pos.X,
				pos.Z,
				index,
				finalIndex
			)
			break
		end

		-- Pure pursuit: positive angle means the target is to the right, and positive steer is right.
		local target = route[math.min(finalIndex, index + LOOKAHEAD_POINTS)]
		local forward = v.model:GetPivot().LookVector
		local fx, fz = forward.X, forward.Z
		local tx, tz = target.X - pos.X, target.Z - pos.Z
		local tLen = math.sqrt(tx * tx + tz * tz)
		local steer = 0
		if tLen > 0.5 then
			tx, tz = tx / tLen, tz / tLen
			local fLen = math.sqrt(fx * fx + fz * fz)
			fx, fz = fx / fLen, fz / fLen
			local angle = math.atan2(fx * tz - fz * tx, fx * tx + fz * tz)
			steer = math.clamp(angle / FULL_LOCK_ANGLE, -1, 1)
		end
		VehicleService.devDrive(player, 1, steer, TICK * 3)
		task.wait(TICK)
	end

	VehicleService.devDrive(player, 0, 0, 1)
	local elapsed = os.clock() - t0
	local verdict = if outcome == "FINISHED"
		then (if elapsed <= MapBudget.MAX_LOOP_SECONDS then "PASS" else "FAIL (too slow)")
		else "FAIL"
	local message = string.format(
		"%s: %s in %.1f s, %.0f studs travelled (target under %d s)",
		verdict,
		outcome,
		elapsed,
		travelled,
		MapBudget.MAX_LOOP_SECONDS
	)
	print("[MapDrive] " .. message)
	Workspace:SetAttribute("MapDriveResult", message)
	running = false
end

-- Studio only: game.ServerStorage.DevMapDrive:Fire(player, timeoutSeconds?)
function MapDrive.installHook()
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevMapDrive"
	hook.Parent = ServerStorage
	hook.Event:Connect(function(player: Player, timeoutSeconds: number?)
		task.spawn(MapDrive.run, player, timeoutSeconds)
	end)
end

return MapDrive
