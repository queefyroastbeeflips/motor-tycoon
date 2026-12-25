--!strict
-- C110: pure row builder for the Skill Ranks screen. The UI passes in the shared SkillRanks module and the
-- counts/ranks it read from the player attributes the server publishes (SkillCount_<id>, SkillRank_<id>).
local Strings = require(script.Parent:WaitForChild("Strings"))
local SkillsHelper = {}

export type Row = {
	id: string,
	title: string,
	rank: number,
	count: number,
	progress: number,
	maxed: boolean,
	nextText: string,
	perkText: string,
}

SkillsHelper.PERK_TEXT = {
	stripHold = Strings.t("SKILLS_PERK_STRIP_HOLD"),
	bedCapacity = Strings.t("SKILLS_PERK_BED_CAPACITY"),
	machineSpeed = Strings.t("SKILLS_PERK_MACHINE_SPEED"),
	offroadSpeed = Strings.t("SKILLS_PERK_OFFROAD_SPEED"),
} :: { [string]: string }

local function comma(n: number): string
	local text = tostring(math.floor(n))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

function SkillsHelper.rows(S: any, counts: { [string]: number }): { Row }
	local out: { Row } = {}
	for _, skill in S.SKILLS do
		local count = counts[skill.id]
		if type(count) ~= "number" or count ~= count or count < 0 then
			count = 0
		end
		local rank: number = S.rank(skill, count)
		local nxt: number? = skill.thresholds[rank + 1]
		local pct = string.format("%.1f", S.perkFraction(rank) * 100)
		table.insert(out, {
			id = skill.id,
			title = S.title(skill, rank),
			rank = rank,
			count = count,
			progress = S.progress(skill, count),
			maxed = nxt == nil,
			nextText = if nxt
				then comma(count) .. " / " .. comma(nxt)
				else Strings.t("SKILLS_MAX_RANK"),
			perkText = "+" .. pct .. "% " .. (SkillsHelper.PERK_TEXT[skill.perk] or skill.perk),
		})
	end
	return out
end

-- C146: one line about the highest-ranked skill (first wins a tie). S is the shared SkillRanks module.
function SkillsHelper.topLine(S: any, rows: { Row }): string
	local best: Row? = nil
	for _, row in rows do
		if row.count > 0 and (best == nil or row.rank > best.rank) then
			best = row
		end
	end
	if best == nil then
		return ""
	end
	local skill = S.get(best.id)
	local nxt: number? = if skill then skill.thresholds[best.rank + 1] else nil
	if best.maxed or nxt == nil then
		return Strings.fmt("SKILLS_TOP_MAX_FMT", best.title)
	end
	local nextTitle = if skill then S.title(skill, best.rank + 1) else ""
	return Strings.fmt("SKILLS_TOP_NEXT_FMT", best.title, comma(nxt - best.count), nextTitle)
end

-- C149: toast text when a skill rank rises. nil for unknown skills, no change, a drop, or no earlier value.
function SkillsHelper.rankUpText(S: any, skillId: string, before: number?, after: number?): string?
	if
		type(before) ~= "number"
		or type(after) ~= "number"
		or before ~= before
		or after ~= after
		or after <= before
		or after == math.huge
	then
		return nil
	end
	local skill = S.get(skillId)
	if not skill then
		return nil
	end
	return Strings.fmt("SKILLS_RANK_UP_FMT", S.title(skill, after))
end

return SkillsHelper
