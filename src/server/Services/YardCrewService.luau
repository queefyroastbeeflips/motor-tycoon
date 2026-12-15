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

local YardCrewService = {}

local function num(v: any): number
	return if type(v) == "number" then v else 0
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
	end
	data.stats.crewStore = num(data.stats.crewStore) + kg
	if waiting then
		NotifyService.send(player, "We'll wait.")
	end
	DataService.markDirty(player)
	return kg
end

function YardCrewService.start()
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
