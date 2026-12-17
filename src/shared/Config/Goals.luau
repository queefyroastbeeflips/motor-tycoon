--!strict
-- C187: the Daily and Weekly goals board. Three goals each, one per counter the server already keeps
-- (wrecks dismantled, cash earned, contracts done). The tier of each goal rotates with the period number,
-- so every player sees the same board on the same day. Pure data and helpers, no Roblox services.
local Goals = {}

export type Goal = { stat: string, label: string, target: number, reward: number }

-- Each slot has three tiers; the period number picks one.
Goals.DAILY = {
	{
		stat = "salvageDismantled",
		label = "Dismantle %d wrecks",
		tiers = { 5, 8, 12 },
		rewards = { 60, 90, 130 },
	},
	{
		stat = "totalEarned",
		label = "Earn $%d",
		tiers = { 400, 800, 1200 },
		rewards = { 50, 90, 130 },
	},
	{
		stat = "contractsDone",
		label = "Finish %d contracts",
		tiers = { 1, 2, 3 },
		rewards = { 80, 140, 200 },
	},
}
Goals.WEEKLY = {
	{
		stat = "salvageDismantled",
		label = "Dismantle %d wrecks",
		tiers = { 40, 60, 80 },
		rewards = { 400, 600, 800 },
	},
	{
		stat = "totalEarned",
		label = "Earn $%d",
		tiers = { 4000, 6000, 8000 },
		rewards = { 400, 600, 800 },
	},
	{
		stat = "contractsDone",
		label = "Finish %d contracts",
		tiers = { 6, 9, 12 },
		rewards = { 500, 750, 1000 },
	},
}

Goals.STREAK_STEP = 25 -- extra cash per streak day when all three dailies are done
Goals.STREAK_CAP = 7

local function build(slots: any, period: number): { Goal }
	local out = {}
	for i, slot in slots do
		local tier = ((period + i) % #slot.tiers) + 1
		table.insert(out, {
			stat = slot.stat,
			label = string.format(slot.label, slot.tiers[tier]),
			target = slot.tiers[tier],
			reward = slot.rewards[tier],
		})
	end
	return out
end

-- kind "daily" (period = UTC day number) or "weekly" (period = UTC week number).
function Goals.pick(kind: string, period: number): { Goal }
	return build(if kind == "weekly" then Goals.WEEKLY else Goals.DAILY, math.floor(period))
end

function Goals.progress(goal: Goal, now: number, base: number): number
	return math.clamp(math.floor(now - base), 0, goal.target)
end

function Goals.done(goal: Goal, now: number, base: number): boolean
	return Goals.progress(goal, now, base) >= goal.target
end

function Goals.streakBonus(streak: number): number
	return math.clamp(streak, 1, Goals.STREAK_CAP) * Goals.STREAK_STEP
end

-- One board line, e.g. "[x] Earn $800  800/800" or "[ ] Dismantle 5 wrecks  2/5".
function Goals.line(goal: Goal, progress: number, claimed: boolean): string
	return string.format(
		"%s %s  %d/%d  (+$%d)",
		if claimed then "[x]" else "[ ]",
		goal.label,
		progress,
		goal.target,
		goal.reward
	)
end

return Goals
