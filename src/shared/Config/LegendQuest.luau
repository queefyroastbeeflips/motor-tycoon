--!strict
-- C93 Legend quest (flag legendQuest): three chained goals after tier 3, read from stats the game already keeps.
-- A step only counts once the one before it is done. Rewards are test values for the owner to tune.
local LegendQuest = {}

export type Step = { id: string, text: string, reward: number, stat: string, need: number }

LegendQuest.MIN_TIER = 3
LegendQuest.STEPS = {
	{
		id = "legend1",
		text = "Rescue 5 stuck vehicles with the winch",
		reward = 500,
		stat = "rescues",
		need = 5,
	},
	{
		id = "legend2",
		text = "Earn $1,000,000 in total sales",
		reward = 1500,
		stat = "totalEarned",
		need = 1000000,
	},
	{
		id = "legend3",
		text = "Rescue 25 stuck vehicles with the winch",
		reward = 5000,
		stat = "rescues",
		need = 25,
	},
} :: { Step }

LegendQuest.TITLE = "Legend of the Yard"

function LegendQuest.key(step: Step): string
	return "Legend_" .. step.id
end

-- The step the player is on (first not done), or nil when all three are done.
function LegendQuest.current(done: { [string]: any }): Step?
	for _, s in LegendQuest.STEPS do
		if not done[LegendQuest.key(s)] then
			return s
		end
	end
	return nil
end

-- True when the current step's stat has reached its target.
function LegendQuest.met(step: Step, stats: { [string]: any }): boolean
	local v = stats[step.stat]
	return type(v) == "number" and v >= step.need
end

-- C158: one display line for the current step, "Legend: <text> (2/5)"; "" when all steps are done.
function LegendQuest.line(done: { [string]: any }, stats: { [string]: any }): string
	local step = LegendQuest.current(done)
	if not step then
		return ""
	end
	local v = stats[step.stat]
	local have = if type(v) == "number" then math.min(math.floor(v), step.need) else 0
	return ("Legend: %s (%s/%s)"):format(step.text, tostring(have), tostring(step.need))
end

return LegendQuest
