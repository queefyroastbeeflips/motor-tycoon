--!strict
-- VisitService: visit a friend's yard. Two extra prompts on the Yard Office:
--   V "Visit a yard"  - each use goes to the NEXT other player's yard (cycling), at a guest spot outside their pad.
--   T "Yard visits on/off" - the owner closes or opens their yard (unlocks["visits_off"]).
-- No client input at all: the server builds the list of online players with yards and picks. Visitors can look, but
-- every yard action (place, pickup, start job, decor) works on the CALLER's own plot, so they cannot touch a
-- friend's machines. Guests are told when a yard is closed.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Permissions = require(game.ReplicatedStorage.Shared.Config.Permissions)
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local VisitService = {}

local lastIndex: { [Player]: number } = {}
local lastVisit: { [Player]: number } = {}
local COOLDOWN = 3

local function open(player: Player, visitor: Player?): boolean
	local data = DataService.get(player)
	if not data or data.unlocks["visits_off"] then
		return false
	end
	return not (
		visitor
		and Flags.enabled("plotAccess")
		and Permissions.role(data.permissions, player.UserId, visitor.UserId) == "blocked"
	)
end

-- Other players with a built yard, in a stable order.
local function candidates(visitor: Player): { Player }
	local list = {}
	for _, other in Players:GetPlayers() do
		if other ~= visitor and PlotService.get(other) then
			table.insert(list, other)
		end
	end
	table.sort(list, function(a: Player, b: Player)
		return a.UserId < b.UserId
	end)
	return list
end

function VisitService.visit(visitor: Player): (boolean, string)
	local now = os.clock()
	if now - (lastVisit[visitor] or -COOLDOWN) < COOLDOWN then
		return false, "Slow down."
	end
	local character = visitor.Character
	if not character then
		return false, "Not ready yet."
	end
	-- Moving a seated character moves the whole truck with it, load and tow included.
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then
		return false, "Get out of your seat first."
	end
	local list = candidates(visitor)
	if #list == 0 then
		return false, "No other yards online."
	end
	-- Start after the last yard visited so repeated use walks through everybody.
	local startAt = lastIndex[visitor] or 0
	for step = 1, #list do
		local index = ((startAt + step - 1) % #list) + 1
		local host = list[index]
		local state = PlotService.get(host)
		if state and open(host, visitor) then
			lastIndex[visitor] = index
			lastVisit[visitor] = now
			local size = state.cells * 4
			-- Guest spot: on the front (+Z) side, to the right of the owner's spawn, outside the pad.
			pcall(function() -- C78: tell the move guard this is a server move
				require(script.Parent.MoveGuardService).graceChar(character)
			end)
			character:PivotTo(CFrame.new(state.origin + Vector3.new(size / 2 + 10, 5, size + 12)))
			NotifyService.send(
				visitor,
				string.format("Visiting %s's yard. Look, don't touch!", host.DisplayName)
			)
			NotifyService.send(
				host,
				string.format("%s is visiting your yard.", visitor.DisplayName)
			)
			return true, host.Name
		end
	end
	return false, "Every yard is closed to visitors right now."
end

function VisitService.toggle(player: Player): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	data.unlocks["visits_off"] = if data.unlocks["visits_off"] then nil else true
	DataService.markDirty(player)
	NotifyService.send(
		player,
		if open(player)
			then "Your yard is open to visitors."
			else "Your yard is closed to visitors."
	)
	return open(player)
end

local function build(office: BasePart)
	local visit = Instance.new("ProximityPrompt")
	visit.Name = "VisitPrompt"
	visit.ActionText = "Visit a yard"
	visit.ObjectText = "Yard Office"
	visit.KeyboardKeyCode = Enum.KeyCode.V
	visit.UIOffset = Vector2.new(0, 140)
	visit.HoldDuration = 0.4
	visit.MaxActivationDistance = 12
	visit.RequiresLineOfSight = false
	visit.Parent = office
	RateLimit.connectPrompt(visit, "VisitService.visit", function(player: Player)
		local ok, message = VisitService.visit(player)
		if not ok then
			NotifyService.send(player, message)
		end
	end)

	local toggle = Instance.new("ProximityPrompt")
	toggle.Name = "VisitToggle"
	toggle.ActionText = "Yard visits on/off"
	toggle.ObjectText = "Yard Office"
	toggle.KeyboardKeyCode = Enum.KeyCode.T
	toggle.UIOffset = Vector2.new(0, 210)
	toggle.HoldDuration = 0.4
	toggle.MaxActivationDistance = 12
	toggle.RequiresLineOfSight = false
	toggle.Parent = office
	RateLimit.connectPrompt(toggle, "VisitService.toggle", function(player: Player)
		VisitService.toggle(player)
	end)
end

function VisitService.start()
	if game:GetService("RunService"):IsStudio() then
		-- Command-bar hook: DevVisit:Fire(visitor, "visit"|"toggle"|"toggleHost", hostPlayer?).
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevVisit"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, what: string)
			if what == "visit" then
				print("[DevVisit] visit", VisitService.visit(player))
			elseif what == "toggle" then
				print("[DevVisit] open now", VisitService.toggle(player))
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		lastIndex[player] = nil
		lastVisit[player] = nil
	end)
	task.spawn(function()
		for _ = 1, 60 do
			local office = Workspace:FindFirstChild("YardOffice", true)
			if office and office:IsA("BasePart") then
				build(office)
				break
			end
			task.wait(1)
		end
	end)
end

return VisitService
