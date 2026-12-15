--!strict
-- C84: the "Next: Tier 1 at $1,500" line shown with the first-sale celebration. Pure; reads Progression only.
local Progression = require(script.Parent.Progression)

local NextGoal = {}

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

-- Next tier the player has not reached, or nil when all are reached.
function NextGoal.nextTier(totalEarned: number): Progression.Tier?
	for _, t in Progression do
		if totalEarned < t.earned then
			return t
		end
	end
	return nil
end

function NextGoal.line(totalEarned: number): string?
	local t = NextGoal.nextTier(totalEarned)
	if not t then
		return nil
	end
	return string.format("Next: Tier %d at $%s", t.tier, commas(t.earned))
end

return NextGoal
