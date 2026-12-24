--!strict
-- LegendContractService (C100, flag legendContract): live state for the daily Ironworks Teardown. Counts steps per
-- player, pays the pool through Ledger at the end. Spawning the wreck, the tool check and the Epic part grant are
-- hooks for the world owner (see AI_LANES); nothing here spawns models.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local LC = require(ReplicatedStorage.Shared.Config.LegendContract)

local LegendContractService = {}

local active: { startedAt: number, total: number, steps: { [number]: number }, done: boolean }? =
	nil

function LegendContractService.begin(now: number)
	active = { startedAt = now, total = 0, steps = {}, done = false }
	ReplicatedStorage:SetAttribute("LegendContractActive", true)
	-- C114 display attributes (read only for clients): steps done of STEPS, when it leaves
	ReplicatedStorage:SetAttribute("LegendContractSteps", 0)
	ReplicatedStorage:SetAttribute("LegendContractEnds", now + LC.LIFETIME)
end

function LegendContractService.isActive(): boolean
	return active ~= nil and not active.done
end

-- One strip step by a player (the world owner calls this when a wreck part comes off). Returns true if counted.
function LegendContractService.step(player: Player, now: number): boolean
	local a = active
	if
		not Flags.enabled("legendContract")
		or not a
		or a.done
		or now - a.startedAt > LC.LIFETIME
	then
		return false
	end
	if a.total >= LC.STEPS then
		return false
	end
	a.total += 1
	a.steps[player.UserId] = (a.steps[player.UserId] or 0) + 1
	ReplicatedStorage:SetAttribute("LegendContractSteps", a.total)
	player:SetAttribute("LegendContractMine", a.steps[player.UserId])
	if a.total >= LC.STEPS then
		LegendContractService.finish(true)
	end
	return true
end

-- Pays by steps. Timed out pays 50%. Returns coins paid in total.
function LegendContractService.finish(finished: boolean): number
	local a = active
	if not a or a.done then
		return 0
	end
	a.done = true
	ReplicatedStorage:SetAttribute("LegendContractActive", false)
	local tiers: { number } = {}
	local byKey: { [string]: number } = {}
	local players: { [string]: Player } = {}
	local tierByKey: { [string]: number } = {}
	for _, p in game:GetService("Players"):GetPlayers() do
		local n = a.steps[p.UserId]
		if n and n > 0 then
			local data: any = DataService.get(p)
			local tier = if data then Tiers.of(data.unlocks) else 1
			table.insert(tiers, tier)
			tierByKey[tostring(p.UserId)] = tier
			byKey[tostring(p.UserId)] = n
			players[tostring(p.UserId)] = p
		end
	end
	local pay = LC.capPay(LC.split(LC.pool(tiers), byKey, finished), tierByKey)
	local paid = 0
	-- C114 result for the result screen: "finished|steps|coins" per helper (coins 0 until paid below)
	for key, p in players do
		p:SetAttribute(
			"LegendContractResult",
			(if finished then "1" else "0")
				.. "|"
				.. (byKey[key] or 0)
				.. "|"
				.. math.floor(pay[key] or 0)
		)
	end
	for key, coins in pay do
		local p = players[key]
		if p and coins > 0 and Ledger.source(p, "legend_contract", coins) then
			paid += coins
			NotifyService.send(p, "Ironworks Teardown pays $" .. coins)
		end
	end
	return paid
end

-- Called every few seconds: ends a contract that ran out of time.
function LegendContractService.tick(now: number)
	local a = active
	if a and not a.done and now - a.startedAt > LC.LIFETIME then
		LegendContractService.finish(false)
	end
end

function LegendContractService.start()
	task.spawn(function()
		while true do
			task.wait(5)
			pcall(LegendContractService.tick, os.time())
			if Flags.enabled("legendContract") and not active then
				local t = os.time()
				if t % 86400 >= LC.startSecond(math.floor(t / 86400)) then
					LegendContractService.begin(t)
				end
			end
		end
	end)
end

return LegendContractService
