--!strict
-- FirstTipService (GAME_BIBLE 22.9): shows each first-time tip (Config/FirstTips) once, as a "Tip:" toast. Once a
-- second it checks the moments for every player: in mud (own truck), bed 80%+ full, near one of their placed
-- machines, night, tier 1+ (contracts); "rare" is reported by CodexService. A shown tip is saved in discoveries so it
-- never comes back. Skipped when the player's "Tips and hints" setting is off. Flag firstTips.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Flags = require(script.Parent.Parent.Flags)
local FirstTips = require(ReplicatedStorage.Shared.Config.FirstTips)
local Headlights = require(ReplicatedStorage.Shared.Config.Headlights)
local Settings = require(ReplicatedStorage.Shared.Config.Settings)
local Terrain = require(ReplicatedStorage.Shared.Config.Terrain)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)

local FirstTipService = {}

local joined: { [Player]: number } = {}
local lastShown: { [Player]: number } = {}
local pending: { [Player]: { [string]: boolean } } = {}

-- Report a moment that happens at one instant (for example "rare"); it shows on the next check.
function FirstTipService.report(player: Player, id: string)
	local p = pending[player]
	if not p then
		p = {}
		pending[player] = p
	end
	p[id] = true
end

local function ownTruck(player: Player): Model?
	for _, child in Workspace:GetChildren() do
		if
			child:IsA("Model")
			and child:GetAttribute("OwnerUserId") == player.UserId
			and child:GetAttribute("VehicleType") ~= nil
			and child:GetAttribute("VehicleType") ~= "UtilityTrailer"
		then
			return child
		end
	end
	return nil
end

local function nearMachine(player: Player, at: Vector3): boolean
	local yard = Workspace:FindFirstChild("Yard_" .. player.UserId)
	if not yard then
		return false
	end
	for _, d in yard:GetDescendants() do
		if
			d:IsA("BasePart")
			and string.sub(d.Name, 1, 7) == "Placed_"
			and (d.Position - at).Magnitude < 14
		then
			return true
		end
	end
	return false
end

local function check(player: Player, now: number)
	local data = DataService.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not data or not root or not root:IsA("BasePart") then
		return
	end
	if Settings.get(player, "hints") ~= true then
		return
	end
	local happening: { [string]: boolean } = {}
	local reported = pending[player]
	if reported then
		for id in reported do
			happening[id] = true
		end
	end
	local truck = ownTruck(player)
	if truck and truck.PrimaryPart then
		local p = truck.PrimaryPart.Position
		local scale = Workspace:GetAttribute("MudScale")
		happening.mud = Terrain.inMud(p.X, p.Z, if typeof(scale) == "number" then scale else nil)
		local weight, capacity =
			truck:GetAttribute("CargoWeight"), truck:GetAttribute("CargoCapacity")
		happening.fullTruck = typeof(weight) == "number"
			and typeof(capacity) == "number"
			and capacity > 0
			and weight / capacity >= 0.8
	end
	happening.machine = nearMachine(player, root.Position)
	happening.night = Headlights.isNight(Lighting.ClockTime)
	happening.contract = Tiers.of(data.unlocks) >= 1
	local tip =
		FirstTips.pick(happening, data.discoveries, now, joined[player] or now, lastShown[player])
	if tip then
		data.discoveries[FirstTips.key(tip.id)] = true
		DataService.markDirty(player)
		lastShown[player] = now
		pending[player] = nil
		NotifyService.send(player, "Tip: " .. tip.text)
	end
end

function FirstTipService.start()
	if not Flags.enabled("firstTips") then
		return
	end
	Players.PlayerAdded:Connect(function(player: Player)
		joined[player] = os.clock()
	end)
	for _, player in Players:GetPlayers() do
		joined[player] = os.clock()
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		joined[player] = nil
		lastShown[player] = nil
		pending[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				check(player, now)
			end
		end
	end)
end

return FirstTipService
