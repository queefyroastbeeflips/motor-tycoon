--!strict
-- MasteryService (planner U): reads lifetime counts from data.stats, publishes levels for the Mastery panel
-- as player attributes (Mastery_<id>_Level / _Count / _Next / _Percent, MasteryPower) and applies perks on
-- the server: carry bonus (CargoService), machine time (MachineService), dismantle hold (client scales the
-- prompt HoldDuration from the SalvageSpeed attribute; the server limiter allows up to 20 percent faster).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Mastery = require(game.ReplicatedStorage.Shared.Config.Mastery)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)

local MasteryService = {}

local lastLevels: { [Player]: { [string]: number } } = {}

local function perks(player: Player): { [string]: any }?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local out = Mastery.compute(data.stats :: any)
	return out
end

-- Extra on-foot carry weight (Hauling: 5 per level, scaled by the power cap).
function MasteryService.carryBonus(player: Player?): number
	if not player then
		return 0
	end
	local p = perks(player)
	return if p then math.floor(p.Hauling.percent + 0.5) else 0
end

-- Multiplier for machine job time (Processing: -3 percent per level, scaled).
function MasteryService.processMultiplier(player: Player): number
	local p = perks(player)
	return if p then 1 - p.Processing.percent / 100 else 1
end

-- Adds to an optional stats counter (no schema change).
function MasteryService.add(player: Player, stat: string, amount: number)
	local data = DataService.get(player)
	if not data or amount <= 0 then
		return
	end
	local stats = data.stats :: any
	stats[stat] = (if typeof(stats[stat]) == "number" then stats[stat] else 0) + amount
	DataService.markDirty(player)
end

local function publish(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local p, _, power = Mastery.compute(data.stats :: any)
	local prev = lastLevels[player]
	for _, s in Mastery.SKILLS do
		local v = p[s.id]
		player:SetAttribute("Mastery_" .. s.id .. "_Level", v.level)
		player:SetAttribute("Mastery_" .. s.id .. "_Count", v.count)
		player:SetAttribute("Mastery_" .. s.id .. "_Next", v.nextAt or -1)
		player:SetAttribute("Mastery_" .. s.id .. "_Percent", math.floor(v.percent * 10 + 0.5) / 10)
		if prev and prev[s.id] and v.level > prev[s.id] then
			NotifyService.send(player, string.format("%s mastery level %d!", s.title, v.level))
		end
	end
	player:SetAttribute("MasteryPower", power)
	player:SetAttribute("SalvageSpeed", p.Salvage.percent / 100)
	local levels = {}
	for id, v in p do
		levels[id] = v.level
	end
	lastLevels[player] = levels
end

function MasteryService.start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				publish(player)
			end
			task.wait(2)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastLevels[player] = nil
	end)
	if RunService:IsStudio() then
		-- DevMastery(player, skillId, level): set that skill's count to the threshold of `level`; "info" prints.
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevMastery"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(player: Player, skillId: string, level: number?)
			local data = DataService.get(player)
			local s = Mastery.byId(skillId)
			if data and s and level then
				local stats = data.stats :: any
				stats[s.stat] = if level <= 0
					then 0
					else s.thresholds[math.min(level, #s.thresholds)]
			end
			publish(player)
			if data then
				local p, scale, power = Mastery.compute(data.stats :: any)
				print(
					string.format(
						"[DevMastery] salvage L%d %.1f%% | hauling L%d %.1f%% (carry +%d) | processing L%d %.1f%% (x%.3f) | exploring L%d | scale %.2f power %.1f",
						p.Salvage.level,
						p.Salvage.percent,
						p.Hauling.level,
						p.Hauling.percent,
						MasteryService.carryBonus(player),
						p.Processing.level,
						p.Processing.percent,
						MasteryService.processMultiplier(player),
						p.Exploring.level,
						scale,
						power
					)
				)
			end
		end)
	end
end

return MasteryService
