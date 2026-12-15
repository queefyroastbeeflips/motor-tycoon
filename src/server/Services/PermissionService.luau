--!strict
-- PermissionService (V2-8): each player says who is trusted or blocked on their yard. Visitors (the default) can
-- walk anywhere but every yard action is already owner only. Trusted players may also drive the owner's truck
-- (VehicleService asks Config/Permissions). Blocked players are moved out of the yard. Off unless Flags.plotAccess.
-- NOT built yet: trusted players using machines, the Dismantle Bay, items or the tow hook; adding offline players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Permissions = require(ReplicatedStorage.Shared.Config.Permissions)
local Yard = require(ReplicatedStorage.Shared.Config.Yard)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)
local VehicleService = require(script.Parent.VehicleService)

local PermissionService = {}

local TICK = 0.25
local MARGIN = 3 -- yards are 6 studs apart side to side, so a walker lands between them
local TRUCK_MARGIN = 8
local HEIGHT = 60 -- studs above the pad that still count as "in the yard"
local WARN_GAP = 3

local names: { [number]: string } = {}
local warned: { [Player]: number } = {}

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, found = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		names[userId] = if ok then found else "Player " .. userId
	end
	return names[userId]
end

-- Everyone in the server plus everyone already listed.
function PermissionService.state(
	player: Player
): { { userId: number, name: string, role: string } }?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local lists = data.permissions
	local rows: { { userId: number, name: string, role: string } } = {}
	local seen = { [player.UserId] = true }
	local function add(userId: number, name: string?)
		if not seen[userId] then
			seen[userId] = true
			table.insert(rows, {
				userId = userId,
				name = name or nameOf(userId),
				role = Permissions.role(lists, player.UserId, userId) :: string,
			})
		end
	end
	for _, other in Players:GetPlayers() do
		names[other.UserId] = other.DisplayName
		add(other.UserId, other.DisplayName)
	end
	for _, list in { table.clone(lists.allow), table.clone(lists.deny) } do
		for _, userId in list do
			add(userId)
		end
	end
	return rows
end

local function push(player: Player, open: boolean)
	local rows = PermissionService.state(player)
	if rows and player.Parent then
		Remotes.get("PlotAccessState"):FireClient(player, { rows = rows, open = open })
	end
end

-- Only people in the server can be added; anyone already listed can be changed or removed.
function PermissionService.set(player: Player, userId: unknown, role: unknown): boolean
	local data = DataService.get(player)
	if
		not Flags.enabled("plotAccess")
		or not data
		or typeof(userId) ~= "number"
		or typeof(role) ~= "string"
	then
		return false
	end
	local lists = data.permissions
	local listed = table.find(lists.allow, userId) or table.find(lists.deny, userId)
	local online = false
	for _, other in Players:GetPlayers() do
		if other.UserId == userId then
			online = true
		end
	end
	if not listed and not online then
		return false
	end
	local ok, reason = Permissions.set(lists, player.UserId, userId, role)
	if ok then
		DataService.markDirty(player)
	elseif reason == "full" then
		NotifyService.send(player, "That list is full (" .. Permissions.MAX .. ").")
	end
	return ok
end

function PermissionService.clear(player: Player): boolean
	local data = DataService.get(player)
	if not Flags.enabled("plotAccess") or not data then
		return false
	end
	table.clear(data.permissions.allow)
	table.clear(data.permissions.deny)
	DataService.markDirty(player)
	return true
end

-- Moves one blocked player (and the truck they are driving) out of one yard.
local function eject(owner: Player, guest: Player, origin: Vector3, size: number)
	local character = guest.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	local position = root.Position
	if position.Y < origin.Y - 10 or position.Y > origin.Y + HEIGHT then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local vehicle = VehicleService.get(guest)
	-- The weld is what ties them to the truck. SeatPart alone was seen to linger after a forced unseat (QA 77).
	local driving = seat ~= nil
		and vehicle ~= nil
		and seat == vehicle.seat
		and seat:FindFirstChild("SeatWeld") ~= nil
	local x, z = Permissions.pushOut(position.X, position.Z, origin.X, origin.Z, size, MARGIN)
	if not x or not z then
		return
	end
	-- Side by side yards leave no room for a truck, so a truck always goes out the front (+Z).
	if driving then
		x, z = position.X, origin.Z + size + TRUCK_MARGIN
	end
	local target = Vector3.new(x, position.Y + 1, z)
	if driving and vehicle and seat then
		VehicleService.teleport(guest, vehicle.model:GetPivot() + (target - position))
	else
		if seat and humanoid then
			humanoid.Sit = false
			local weld = seat:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
		end
		pcall(function() -- C78: tell the move guard this is a server move
			require(script.Parent.MoveGuardService).graceChar(character)
		end)
		character:PivotTo(CFrame.new(target))
	end
	if os.clock() - (warned[guest] or -WARN_GAP) >= WARN_GAP then
		warned[guest] = os.clock()
		NotifyService.send(guest, string.format("No entry: %s's yard.", owner.DisplayName))
	end
end

-- One pass: ejections, and anyone no longer trusted is put out of the owner's truck.
function PermissionService.step()
	if not Flags.enabled("plotAccess") then
		return
	end
	for _, owner in Players:GetPlayers() do
		local data = DataService.get(owner)
		if not data then
			continue
		end
		local plot = PlotService.get(owner)
		local vehicle = VehicleService.get(owner)
		local sitter = vehicle and vehicle.seat.Occupant
		if sitter then
			local who = Players:GetPlayerFromCharacter(sitter.Parent :: Model)
			if who and not Permissions.canUse(data.permissions, owner.UserId, who.UserId) then
				sitter.Sit = false
			end
		end
		if plot then
			for _, guest in Players:GetPlayers() do
				local role = Permissions.role(data.permissions, owner.UserId, guest.UserId)
				if role == "blocked" then
					eject(owner, guest, plot.origin, plot.cells * Yard.CELL)
				end
			end
		end
	end
end

local function addPrompt(office: BasePart)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "AccessPrompt"
	prompt.ActionText = "Who can visit"
	prompt.ObjectText = "Yard Office"
	prompt.KeyboardKeyCode = Enum.KeyCode.G
	prompt.UIOffset = Vector2.new(0, -70) -- under the stack: a side column runs off phone screens (QA 78)
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = office
	RateLimit.connectPrompt(prompt, "PermissionService.open", function(player: Player)
		push(player, true)
	end)
end

function PermissionService.start()
	Remotes.get("PlotAccess").OnServerEvent
		:Connect(function(player: Player, kind: unknown, userId: unknown, role: unknown)
			if not RateLimit.allow(player, "PlotAccess") then
				return
			end
			if kind == "set" then
				PermissionService.set(player, userId, role)
			elseif kind == "clear" then
				PermissionService.clear(player)
			else
				return
			end
			push(player, false)
		end)
	Players.PlayerRemoving:Connect(function(player: Player)
		warned[player] = nil
	end)
	task.spawn(function()
		local office: BasePart? = nil
		while true do
			task.wait(TICK)
			if not Flags.enabled("plotAccess") then
				if office then
					local prompt = office:FindFirstChild("AccessPrompt")
					if prompt then
						prompt:Destroy()
					end
					office = nil
				end
				continue
			end
			if not office then
				local found = Workspace:FindFirstChild("YardOffice", true)
				if found and found:IsA("BasePart") then
					office = found
					addPrompt(found)
				end
			end
			PermissionService.step()
		end
	end)
end

return PermissionService
