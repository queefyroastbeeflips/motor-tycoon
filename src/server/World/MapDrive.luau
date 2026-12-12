--!strict
-- MapDrive: Studio-only driving test for the map lane (docs/MAP_LANE.md, M1 acceptance).
-- A bot drives the starter pickup around the whole loop (Westfield east gate -> Ironworks -> Pine Ridge ->
-- Westfield west gate -> back along Main Street) with a pure pursuit steering rule and prints the elapsed
-- time at each checkpoint. It reports FELL (below the ground) and STUCK (no progress for several seconds).
--
--   game.ServerStorage.DevMapDrive:Fire(game.Players:GetPlayers()[1])           -- the loop
--   game.ServerStorage.DevMapDrive:Fire(player, 300)                            -- with a 300 s timeout
--   game.ServerStorage.DevMapDrive:Fire(player, 120, "GateFeeder,IronworksAvenue") -- a chain of roads by id
-- A road list starts at the first road's start (the truck spawns there); each road is turned around when needed so it
-- starts where the previous one ended, and a gap over 25 studs between roads is reported.
-- The result is also written to Workspace attribute MapDriveResult. An assisted finish does not
-- qualify as a pass because the bot had to disable collisions to get through.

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
local TOP_SPEED = 55 -- studs/s, the pickup's MAX_SPEED (the bot lifts off the throttle above the corner speed)

local running = false

local function densify(sparse: { Vector3 }): { Vector3 }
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
	return densify(sparse)
end

local function reversed(line: { Vector3 }): { Vector3 }
	local out: { Vector3 } = {}
	for i = #line, 1, -1 do
		table.insert(out, line[i])
	end
	return out
end

-- A route from a comma separated list of road ids. Returns the points and, when something is wrong, a problem text.
local function roadsRoute(spec: string): ({ Vector3 }, string?)
	local lines: { { Vector3 } } = {}
	for id in string.gmatch(spec, "[^,%s]+") do
		local road = RoadsConfig.get(id)
		if not road then
			return {}, "unknown road " .. id
		end
		table.insert(lines, RoadsConfig.polyline(road))
	end
	if #lines == 0 then
		return {}, "empty road list"
	end
	local sparse: { Vector3 } = {}
	local problem: string? = nil
	for i, line in lines do
		local oriented = line
		if i == 1 and #lines > 1 then
			-- Start at the end of road 1 that is farther from road 2.
			local nextLine = lines[2]
			local best = math.huge
			for _, point in { line[1], line[#line] } do
				for _, other in { nextLine[1], nextLine[#nextLine] } do
					best = math.min(best, (point - other).Magnitude)
				end
			end
			if
				(line[#line] - nextLine[1]).Magnitude > best + 0.5
				and (line[#line] - nextLine[#nextLine]).Magnitude > best + 0.5
			then
				oriented = reversed(line)
			end
		elseif i > 1 then
			local previousEnd = sparse[#sparse]
			if (line[#line] - previousEnd).Magnitude < (line[1] - previousEnd).Magnitude then
				oriented = reversed(line)
			end
			local gap = (oriented[1] - previousEnd).Magnitude
			if gap > 25 and not problem then
				problem =
					string.format("gap of %.0f studs between road %d and road %d", gap, i - 1, i)
			end
		end
		for j, point in oriented do
			if not (i > 1 and j == 1) then
				table.insert(sparse, point)
			end
		end
	end
	return densify(sparse), problem
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- A live world event (Cargo Spill, Highway Pileup) puts crates and wrecks on the road on purpose. When the truck
-- stalls next to one, make that event's parts non-colliding so the test can go on, and remember them so they can
-- be restored. Returns true when something new was ghosted. Only parts within 40 studs are touched.
local function ghostEventDebris(position: Vector3, ghosted: { [BasePart]: boolean }): boolean
	local found = false
	for _, child in Workspace:GetChildren() do
		if string.sub(child.Name, 1, 6) ~= "Event_" then
			continue
		end
		local parts = child:GetDescendants()
		table.insert(parts, child)
		for _, part in parts do
			if
				part:IsA("BasePart")
				and part.CanCollide
				and not ghosted[part]
				and flatDistance(part.Position, position) <= 40
			then
				ghosted[part] = true
				part.CanCollide = false
				found = true
			end
		end
	end
	return found
end

function MapDrive.run(player: Player, timeoutSeconds: number?, roadList: string?)
	if running then
		warn("[MapDrive] a drive is already running")
		return
	end
	local routeName = "loop"
	local route: { Vector3 }
	if roadList == nil or roadList == "" or roadList == "loop" then
		route = loopRoute()
	else
		routeName = roadList
		local problem: string?
		route, problem = roadsRoute(roadList)
		if problem then
			warn("[MapDrive] " .. problem)
		end
	end
	if #route < 3 then
		warn("[MapDrive] no route")
		return
	end
	running = true
	Workspace:SetAttribute("MapDriveResult", "RUNNING: " .. routeName)
	local timeout = timeoutSeconds or (MapBudget.MAX_LOOP_SECONDS + 60)

	-- Put a fresh starter pickup at the start, facing along the road.
	local start = route[1]
	local heading = (route[2] - route[1]).Unit
	VehicleService.spawnPickup(player, CFrame.lookAt(start, start + heading))
	task.wait(1.0)
	local vehicle = VehicleService.get(player)
	if not vehicle then
		warn("[MapDrive] vehicle did not spawn")
		Workspace:SetAttribute("MapDriveResult", "FAIL: vehicle did not spawn")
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
	local ghosted: { [BasePart]: boolean } = {}
	local finalIndex = #route

	print(
		string.format(
			"[MapDrive] start (%s): %d points, %.0f studs",
			routeName,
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

		if pos.Y < math.min(-20, route[index].Y - 20) then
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
			if ghostEventDebris(pos, ghosted) then
				-- Event wreckage on the road, not a map fault: drive through it and keep going.
				lastProgressTime = os.clock()
			else
				local motor = v.motors[1]
				local root = v.seat.AssemblyRootPart
				warn(
					string.format(
						"[MapDrive] stall: speed %.1f studs/s, commanded wheel speed %.1f rad/s, motor active %s, root anchored %s, driver seated %s",
						v.seat.AssemblyLinearVelocity.Magnitude,
						if motor then motor.AngularVelocity else 0,
						tostring(if motor then motor.Active else false),
						tostring(if root then root.Anchored else false),
						tostring(v.seat.Occupant ~= nil)
					)
				)
				outcome = string.format(
					"STUCK at (%.0f, %.0f) route point %d of %d",
					pos.X,
					pos.Z,
					index,
					finalIndex
				)
				break
			end
		end

		-- Pure pursuit: positive angle means the target is to the right, and positive steer is right.
		local target = route[math.min(finalIndex, index + LOOKAHEAD_POINTS)]
		local forward = v.model:GetPivot().LookVector
		local fx, fz = forward.X, forward.Z
		local tx, tz = target.X - pos.X, target.Z - pos.Z
		local tLen = math.sqrt(tx * tx + tz * tz)
		local steer = 0
		local throttle = 1
		if tLen > 0.5 then
			tx, tz = tx / tLen, tz / tLen
			local fLen = math.sqrt(fx * fx + fz * fz)
			fx, fz = fx / fLen, fz / fLen
			local angle = math.atan2(fx * tz - fz * tx, fx * tx + fz * tz)
			steer = math.clamp(angle / FULL_LOCK_ANGLE, -1, 1)
			-- Slow down for sharp turns the way a person would: about 16 studs/s for a 70 degree corner, full
			-- speed for the gentle curves of the highway.
			local wanted = TOP_SPEED * math.clamp(1.2 - math.abs(angle) * 5, 0.3, 1)
			if v.seat.AssemblyLinearVelocity.Magnitude > wanted then
				throttle = 0
			end
		end
		VehicleService.devDrive(player, throttle, steer, TICK * 3)
		task.wait(TICK)
	end

	VehicleService.devDrive(player, 0, 0, 1)
	local ghostedCount = 0
	for part in ghosted do
		ghostedCount += 1
		if part.Parent then
			part.CanCollide = true
		end
	end
	local elapsed = os.clock() - t0
	local verdict = "FAIL"
	if outcome == "FINISHED" then
		if ghostedCount > 0 then
			verdict = "ASSISTED"
		elseif elapsed <= MapBudget.MAX_LOOP_SECONDS then
			verdict = "PASS"
		else
			verdict = "FAIL (too slow)"
		end
	end
	local message = string.format(
		"[%s] %s: %s in %.1f s, %.0f studs travelled (target under %d s)",
		routeName,
		verdict,
		outcome,
		elapsed,
		travelled,
		MapBudget.MAX_LOOP_SECONDS
	)
	if ghostedCount > 0 then
		message ..= string.format(" [drove through %d parts of a live world event]", ghostedCount)
	end
	print("[MapDrive] " .. message)
	Workspace:SetAttribute("MapDriveResult", message)
	running = false
end

-- Studio only: game.ServerStorage.DevMapDrive:Fire(player, timeoutSeconds?)
function MapDrive.installHook()
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevMapDrive"
	hook.Parent = ServerStorage
	hook.Event:Connect(function(player: Player, timeoutSeconds: number?, roadList: string?)
		task.spawn(MapDrive.run, player, timeoutSeconds, roadList)
	end)
end

return MapDrive
