--!strict
-- YardCrewService (C99, flag yardCrew): hire crew, wages as a Ledger sink, passive scrap into yard storage.
-- State lives in the free stats dict: crew (number hired), crewStore (kg in storage), crewAt (os.time of last tick).
-- Crew work only while the owner is in the server; they never sell. No remote yet (see AI_LANES).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local YardCrew = require(ReplicatedStorage.Shared.Config.YardCrew)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local YardCrewService = {}

local function num(v: any): number
	return if type(v) == "number" then v else 0
end

-- C111: the screen reads these player attributes (display only).
function YardCrewService.publish(player: Player)
	local data: any = DataService.get(player)
	if not data or not Flags.enabled("yardCrew") then
		return
	end
	local tier = Tiers.of(data.unlocks)
	local row = YardCrew.row(tier)
	local crew = num(data.stats.crew)
	player:SetAttribute("CrewOn", true)
	player:SetAttribute("CrewCount", crew)
	player:SetAttribute("CrewSlots", if row then row.slots else 0)
	player:SetAttribute("CrewFee", if row then row.fee else 0)
	player:SetAttribute("CrewWage", if row then row.wage * crew else 0)
	player:SetAttribute("CrewStore", num(data.stats.crewStore))
	player:SetAttribute("CrewStoreCap", if row then row.storeKg else 0)
	player:SetAttribute("CrewTier", tier)
	local at = num(data.stats.crewAt)
	player:SetAttribute("CrewNextAt", if at > 0 and crew > 0 then at + YardCrew.PERIOD else 0) -- C145, display only
end

function YardCrewService.hire(player: Player): (boolean, string)
	if not Flags.enabled("yardCrew") then
		return false, "off"
	end
	local data: any = DataService.get(player)
	if not data then
		return false, "data"
	end
	local crew = num(data.stats.crew)
	local ok, why = YardCrew.canHire(Tiers.of(data.unlocks), crew, data.money)
	if not ok then
		return false, why
	end
	local row = YardCrew.row(Tiers.of(data.unlocks)) :: YardCrew.TierRow
	if not Ledger.sink(player, "crew_hire", row.fee) then
		return false, "money"
	end
	data.stats.crew = crew + 1
	data.stats.crewAt = os.time()
	DataService.markDirty(player)
	YardCrewService.publish(player)
	pcall(function() -- log-only telemetry, never blocks a hire
		require(script.Parent.TelemetryService).report(player, "crewHire", { crew = crew + 1 })
	end)
	NotifyService.send(
		player,
		YardCrew.NAMES[(crew % #YardCrew.NAMES) + 1] .. " joins your yard crew"
	)
	return true, "ok"
end

function YardCrewService.tick(player: Player, now: number?): number
	if not Flags.enabled("yardCrew") then
		return 0
	end
	local data: any = DataService.get(player)
	local crew = if data then num(data.stats.crew) else 0
	if not data or crew <= 0 then
		return 0
	end
	local t = now or os.time()
	local last = num(data.stats.crewAt)
	if last == 0 then
		data.stats.crewAt = t
		return 0
	end
	local periods = YardCrew.periods(t - last)
	if periods == 0 then
		return 0
	end
	data.stats.crewAt = last + periods * YardCrew.PERIOD
	local wage, kg, waiting =
		YardCrew.tick(Tiers.of(data.unlocks), crew, data.money, num(data.stats.crewStore), periods)
	if wage > 0 then
		Ledger.sink(player, "crew_wage", wage)
		-- C150 (manager), display only: the client toasts when the sequence number rises
		player:SetAttribute("CrewPaid", wage)
		player:SetAttribute("CrewPaidSeq", num(player:GetAttribute("CrewPaidSeq")) + 1)
	end
	data.stats.crewStore = num(data.stats.crewStore) + kg
	if waiting then
		NotifyService.send(player, "We'll wait.")
	end
	DataService.markDirty(player)
	YardCrewService.publish(player)
	player:SetAttribute("CrewWaiting", waiting) -- C145, display only; cleared by the next paid tick
	return kg
end

function YardCrewService.start()
	pcall(function()
		Remotes.get("CrewAction").OnServerEvent:Connect(function(player: Player, action: unknown)
			if not RateLimit.allow(player, "CrewAction") then
				return
			end
			if action == "hire" then
				YardCrewService.hire(player)
			end
			YardCrewService.publish(player)
		end)
	end)
	game:GetService("Players").PlayerAdded:Connect(function(p: Player)
		task.spawn(function()
			while p.Parent and not DataService.get(p) do
				task.wait(1)
			end
			pcall(YardCrewService.tick, p)
			pcall(YardCrewService.publish, p)
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			for _, p in game:GetService("Players"):GetPlayers() do
				pcall(YardCrewService.tick, p)
			end
		end
	end)
end

return YardCrewService
