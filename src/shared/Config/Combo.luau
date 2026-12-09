--!strict
-- Combo (docs/LAUNCH_SPECS.md L1): every strip step within WINDOW seconds of the last one adds 1. The client draws
-- the counter (Combo.client); the server keeps the same count only to award the Combo King badge at CAP. Pure.
local Combo = {}

Combo.WINDOW = 8
Combo.CAP = 10

-- The count after a strip step at `now`, given the previous count and the time of the previous step.
function Combo.nextCount(count: number, lastStep: number?, now: number): number
	if lastStep ~= nil and now - lastStep <= Combo.WINDOW then
		return count + 1
	end
	return 1
end

return Combo
