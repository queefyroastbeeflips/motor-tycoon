--!strict
-- C120: the toast after a finished goal. Says what was earned and previews the next step, so a payout is never a dead end.
local Objectives = require(script.Parent.Objectives)

local ObjectiveLine = {}

function ObjectiveLine.complete(done: { [string]: boolean }, reward: number): string
	local suffix = if reward > 0 then string.format(" (+$%d)", reward) else ""
	for _, o in Objectives do
		if not done[o.id] then
			return "Goal complete!" .. suffix .. " Next: " .. o.text
		end
	end
	return "All starter goals done!" .. suffix .. " Next: save up for upgrades."
end

return ObjectiveLine
