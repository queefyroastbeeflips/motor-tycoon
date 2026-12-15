--!strict
-- C98 Skill Ranks (docs/SEASON1_SPECS.md S4). Four skills, 5 ranks each, from lifetime counts.
-- Each rank gives +0.5% of one thing (max 2.5%); all four at max is 10% spread over four things.
local SkillRanks = {}

export type Skill = {
	id: string,
	name: string,
	stat: string,
	event: string?,
	thresholds: { number },
	perk: string,
}

SkillRanks.PER_RANK = 0.005
SkillRanks.SKILLS = {
	{
		id = "salvage",
		name = "Salvager",
		stat = "salvageDismantled",
		event = nil,
		thresholds = { 50, 250, 1000, 4000, 12000 },
		perk = "stripHold",
	},
	{
		id = "hauling",
		name = "Hauler",
		stat = "skillKg",
		event = "sell_kg",
		thresholds = { 5000, 50000, 250000, 1000000, 4000000 },
		perk = "bedCapacity",
	},
	{
		id = "processing",
		name = "Processor",
		stat = "skillBatches",
		event = "process",
		thresholds = { 50, 300, 1500, 6000, 20000 },
		perk = "machineSpeed",
	},
	{
		id = "exploring",
		name = "Explorer",
		stat = "skillFinds",
		event = nil,
		thresholds = { 5, 15, 30, 50, 80 },
		perk = "offroadSpeed",
	},
} :: { Skill }

SkillRanks.ROMAN = { "I", "II", "III", "IV", "V" }

function SkillRanks.get(id: string): Skill?
	for _, s in SkillRanks.SKILLS do
		if s.id == id then
			return s
		end
	end
	return nil
end

-- Rank 0 to 5 for a count.
function SkillRanks.rank(skill: Skill, count: number): number
	local r = 0
	for i, need in skill.thresholds do
		if count >= need then
			r = i
		end
	end
	return r
end

-- Fraction gained at a rank (0.005 per rank), for the system that owns the perk to apply.
function SkillRanks.perkFraction(rank: number): number
	return math.clamp(math.floor(rank), 0, 5) * SkillRanks.PER_RANK
end

-- "Salvager III", or the bare name at rank 0.
function SkillRanks.title(skill: Skill, rank: number): string
	local r = SkillRanks.ROMAN[rank]
	return if r then skill.name .. " " .. r else skill.name
end

-- 0..1 progress to the next rank (1 at max).
function SkillRanks.progress(skill: Skill, count: number): number
	local r = SkillRanks.rank(skill, count)
	local nxt = skill.thresholds[r + 1]
	if not nxt then
		return 1
	end
	local base = if r == 0 then 0 else skill.thresholds[r]
	return math.clamp((count - base) / (nxt - base), 0, 1)
end

return SkillRanks
