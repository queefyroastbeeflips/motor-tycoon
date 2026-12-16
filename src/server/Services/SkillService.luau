--!strict
-- SkillService (C98, flag skillRanks): lifetime counts to ranks. Counts live in the free stats dict (no schema bump);
-- last rank seen is stored beside them so a rank-up toasts once. Existing saves rank up at once from saved stats.
-- Perks are published as player attributes SkillPerk_<perk> (a fraction, e.g. 0.01); the systems that own
-- strip time, bed capacity, machine speed and off-road speed read them (see AI_LANES request).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local SkillRanks = require(ReplicatedStorage.Shared.Config.SkillRanks)

local SkillService = {}

local function count(skill: SkillRanks.Skill, data: any): number
	if skill.id == "exploring" then
		local n = 0
		for key, v in data.discoveries do
			if v and string.sub(key, 1, 6) == "codex_" then
				n += 1
			end
		end
		return n
	end
	local v = data.stats[skill.stat]
	return if type(v) == "number" then v else 0
end

-- Recomputes every rank, toasts rank-ups, publishes perk attributes. Returns the number of rank-ups.
function SkillService.refresh(player: Player): number
	if not Flags.enabled("skillRanks") then
		return 0
	end
	local data: any = DataService.get(player)
	if not data then
		return 0
	end
	local ups = 0
	for _, skill in SkillRanks.SKILLS do
		local rank = SkillRanks.rank(skill, count(skill, data))
		local key = "skillrank_" .. skill.id
		local seen = data.stats[key]
		if type(seen) ~= "number" or rank > seen then
			data.stats[key] = rank
			DataService.markDirty(player)
			if rank > 0 then
				ups += 1
				NotifyService.send(player, "Skill rank: " .. SkillRanks.title(skill, rank))
			end
		end
		player:SetAttribute("SkillPerk_" .. skill.perk, SkillRanks.perkFraction(rank))
		player:SetAttribute("SkillRank_" .. skill.id, rank)
		player:SetAttribute("SkillCount_" .. skill.id, count(skill, data)) -- C110: the Skills screen reads this
	end
	return ups
end

-- Called from JobService.note for every strip, sale, batch (before the dailyJobs flag check).
function SkillService.note(player: Player, event: string, amount: number?)
	if not Flags.enabled("skillRanks") then
		return
	end
	local data: any = DataService.get(player)
	if not data then
		return
	end
	for _, skill in SkillRanks.SKILLS do
		if skill.event == event then
			local add = if type(amount) == "number" and amount > 0 then amount else 0
			data.stats[skill.stat] = (data.stats[skill.stat] or 0) + add
		end
	end
	SkillService.refresh(player)
end

function SkillService.start()
	game:GetService("Players").PlayerAdded:Connect(function(p: Player)
		task.delay(5, function()
			if p.Parent then
				SkillService.refresh(p)
			end
		end)
	end)
end

return SkillService
