--!strict
-- Mastery (planner U): per-skill levels from lifetime counts, small permanent perks, never resets.
-- Levels come from optional stats fields (no schema bump). Perk power is capped at POWER_CAP percent
-- in total; above it every perk is scaled down by the same factor. Numbers are test values.

local Mastery = {}

export type Skill = {
	id: string,
	title: string,
	stat: string, -- data.stats field (salvageDismantled, kgHauled, batchesDone, landmarksFound)
	unit: string,
	thresholds: { number }, -- count needed for level 1, 2, ...
	perPercent: number, -- perk power per level, in percent
	perkText: string, -- %s gets the current perk value
}

Mastery.POWER_CAP = 25

Mastery.SKILLS = {
	{
		id = "Salvage",
		title = "Salvage",
		stat = "salvageDismantled",
		unit = "objects stripped",
		thresholds = { 15, 50, 150 },
		perPercent = 5, -- dismantle hold time -5 percent per level (max 15, inside the rate limiter's 20)
		perkText = "Dismantle holds %s faster",
	},
	{
		id = "Hauling",
		title = "Hauling",
		stat = "kgHauled",
		unit = "kg sold",
		thresholds = { 200, 600, 1500, 3500, 8000 },
		perPercent = 5, -- +5 carry limit per level (counted as 5 percent power)
		perkText = "Carry limit +%s",
	},
	{
		id = "Processing",
		title = "Processing",
		stat = "batchesDone",
		unit = "batches",
		thresholds = { 5, 20, 50, 120, 250 },
		perPercent = 3, -- machine time -3 percent per level
		perkText = "Machine time %s shorter",
	},
	{
		id = "Exploring",
		title = "Exploring",
		stat = "landmarksFound",
		unit = "landmarks",
		thresholds = { 3, 6, 9 },
		perPercent = 10, -- landmark pay +10 percent per level (landmarks come from the map lane)
		perkText = "Landmark pay +%s",
	},
} :: { Skill }

function Mastery.byId(id: string): Skill?
	for _, s in Mastery.SKILLS do
		if s.id == id then
			return s
		end
	end
	return nil
end

function Mastery.level(skill: Skill, count: number): number
	local lvl = 0
	for i, need in skill.thresholds do
		if count >= need then
			lvl = i
		end
	end
	return lvl
end

-- Perks for a stats table: { [skillId] = { level, count, nextAt, percent } } plus scale and total power.
function Mastery.compute(stats: { [string]: any }): ({ [string]: any }, number, number)
	local out = {}
	local raw = 0
	for _, s in Mastery.SKILLS do
		local count = stats[s.stat]
		count = if typeof(count) == "number" then count else 0
		local lvl = Mastery.level(s, count)
		raw += lvl * s.perPercent
		out[s.id] = {
			level = lvl,
			count = count,
			nextAt = s.thresholds[lvl + 1],
			percent = lvl * s.perPercent,
		}
	end
	local scale = if raw > Mastery.POWER_CAP then Mastery.POWER_CAP / raw else 1
	for _, v in out do
		v.percent *= scale
	end
	return out, scale, math.min(raw, Mastery.POWER_CAP)
end

return Mastery
