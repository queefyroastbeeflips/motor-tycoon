--!strict
-- CheckpointService (docs/LAUNCH_SPECS.md L10, bible decision 6d and 6e): the timing core. Ten times a second, for
-- every player driving their own truck, it checks the truck against the timed routes in Config/TimeTrials (at launch
-- only the Speedway lap; the other routes come with Update 2.5) and the Stunt Park jump lanes.
-- Laps: Config/LapRun decides start, checkpoints and finish; the best time per route is saved in
-- discoveries["best_lap_<route>"]. The client shows the clock from the player attributes LapRoute and LapStart
-- (server time). Jumps: the take-off point is the last spot inside a launch box; the landing is the first ground
-- contact at least 0.3 s later; the flat distance is shown and the best saved in discoveries["best_jump"].
-- Never pays money (decision 6). The server measures everything; the client sends nothing. Off unless Flags.timing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Flags = require(script.Parent.Parent.Flags)
local LapRun = require(ReplicatedStorage.Shared.Config.LapRun)
local TimeTrials = require(ReplicatedStorage.Shared.Config.TimeTrials)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local VehicleService = require(script.Parent.VehicleService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)

local CheckpointService = {}

CheckpointService.ACTIVE_ROUTES = { "SpeedwayLap" } -- the others switch on with Update 2.5 (time trials)
CheckpointService.SKY_HIGH = 150 -- studs: the Sky High badge
local STEP = 0.1
local MIN_AIR = 0.3

type JumpState = { lane: number, takeoff: Vector3?, airborneAt: number? }

local runs: { [Player]: { [string]: LapRun.State? } } = {}
local jumps: { [Player]: JumpState? } = {}

local function drivingChassis(player: Player): BasePart?
	local vehicle = VehicleService.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not vehicle or not seat or not seat:IsDescendantOf(vehicle.model) then
		return nil
	end
	return vehicle.model.PrimaryPart
end

local function bestKey(routeId: string): string
	return "best_lap_" .. routeId
end

local function getNum(data: any, key: string): number?
	local v = (data.discoveries :: any)[key]
	return if typeof(v) == "number" then v else nil
end

local function finishLap(player: Player, route: TimeTrials.Route, seconds: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	local key = bestKey(route.id)
	local best = getNum(data, key)
	local rounded = math.floor(seconds * 10 + 0.5) / 10
	if best == nil or rounded < best then
		(data.discoveries :: any)[key] = rounded
		DataService.markDirty(player)
		player:SetAttribute("LapBest", rounded)
		NotifyService.send(
			player,
			string.format("%s: %s  NEW BEST!", route.name, LapRun.format(rounded))
		)
	else
		NotifyService.send(
			player,
			string.format(
				"%s: %s  (best %s)",
				route.name,
				LapRun.format(rounded),
				LapRun.format(best)
			)
		)
	end
end

local function stepLaps(player: Player, position: Vector3, now: number)
	local mine = runs[player]
	if not mine then
		mine = {}
		runs[player] = mine
	end
	for _, routeId in CheckpointService.ACTIVE_ROUTES do
		local route = TimeTrials.routes[routeId]
		if route then
			local boxes = route.boxes
			local state, event = LapRun.step(
				mine[routeId],
				#boxes,
				route.kind == "lap",
				function(i: number)
					local box = boxes[i]
					return box ~= nil and TimeTrials.contains(box, position)
				end,
				now
			)
			mine[routeId] = state
			if event then
				if event.kind == "finish" and event.seconds then
					finishLap(player, route, event.seconds)
				end
				if state then
					player:SetAttribute("LapRoute", route.name)
					player:SetAttribute(
						"LapStart",
						Workspace:GetServerTimeNow() - (now - state.startedAt)
					)
				elseif event.kind ~= "checkpoint" then
					player:SetAttribute("LapRoute", nil)
					player:SetAttribute("LapStart", nil)
				end
			end
		end
	end
end

local function onGround(chassis: BasePart, ignore: Instance): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ignore }
	local hit =
		Workspace:Raycast(chassis.Position, Vector3.new(0, -(chassis.Size.Y / 2 + 3), 0), params)
	return hit ~= nil
end

local function stepJumps(player: Player, chassis: BasePart, now: number)
	local state = jumps[player]
	for _, lane in TimeTrials.jumpLanes do
		if TimeTrials.contains(lane.launch, chassis.Position) then
			jumps[player] = { lane = lane.lane, takeoff = chassis.Position, airborneAt = nil }
			return
		end
	end
	if not state or not state.takeoff then
		return
	end
	if not state.airborneAt then
		state.airborneAt = now
		return
	end
	if now - state.airborneAt < MIN_AIR then
		return
	end
	local model = chassis:FindFirstAncestorOfClass("Model") or chassis
	if not onGround(chassis, model) then
		if now - state.airborneAt > 6 then
			jumps[player] = nil -- drove off somewhere else
		end
		return
	end
	local takeoff = state.takeoff :: Vector3
	local flat =
		Vector3.new(chassis.Position.X - takeoff.X, 0, chassis.Position.Z - takeoff.Z).Magnitude
	jumps[player] = nil
	local distance = math.floor(flat + 0.5)
	if distance < 5 then
		return
	end
	local data = DataService.get(player)
	local best = if data then getNum(data, "best_jump") else nil
	if data and (best == nil or distance > best) then
		(data.discoveries :: any).best_jump = distance
		DataService.markDirty(player)
		NotifyService.send(player, string.format("%d studs! NEW BEST JUMP!", distance))
	else
		NotifyService.send(player, string.format("%d studs!", distance))
	end
	if distance >= CheckpointService.SKY_HIGH then
		BadgeAwardService.award(player, "sky_high")
	end
end

function CheckpointService.start()
	if not Flags.enabled("timing") then
		return
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		runs[player] = nil
		jumps[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(STEP)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local chassis = drivingChassis(player)
				if chassis then
					stepLaps(player, chassis.Position, now)
					stepJumps(player, chassis, now)
				elseif runs[player] and next(runs[player] :: any) ~= nil then
					-- Out of the driver's seat: any run in progress is dropped.
					runs[player] = {}
					jumps[player] = nil
					player:SetAttribute("LapRoute", nil)
					player:SetAttribute("LapStart", nil)
				end
			end
		end
	end)
end

return CheckpointService
