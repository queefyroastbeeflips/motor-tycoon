--!strict
-- C92 time trials (flag timeTrials): one trial per region. The server owns the clock: it stamps the start, then checks the
-- finish against the straight-line distance, a speed cap and a cooldown. Test values; the owner tunes them.
local TrialRuns = {}

export type Trial = {
	id: string,
	name: string,
	startX: number,
	startZ: number,
	endX: number,
	endZ: number,
	par: number,
}

TrialRuns.MAX_SPEED = 120 -- studs per second a finish may not beat (cannot cover the distance faster)
TrialRuns.MAX_SECONDS = 600 -- a run older than this is dropped
TrialRuns.COOLDOWN = 30 -- seconds between starts
TrialRuns.REWARD = 60 -- coins for beating par, once per trial per day (paid by the caller through Ledger)

TrialRuns.LIST = {
	{
		id = "westfield",
		name = "Westfield Dash",
		startX = 0,
		startZ = 0,
		endX = 600,
		endZ = 0,
		par = 40,
	},
	{
		id = "ironworks",
		name = "Ironworks Sprint",
		startX = 0,
		startZ = 800,
		endX = 500,
		endZ = 1100,
		par = 45,
	},
} :: { Trial }

function TrialRuns.get(id: string): Trial?
	for _, t in TrialRuns.LIST do
		if t.id == id then
			return t
		end
	end
	return nil
end

function TrialRuns.distance(t: Trial): number
	return math.sqrt((t.endX - t.startX) ^ 2 + (t.endZ - t.startZ) ^ 2)
end

-- Pure check of a finish. Returns (ok, seconds, beatPar).
function TrialRuns.judge(
	t: Trial,
	startedAt: number,
	now: number,
	px: number,
	pz: number
): (boolean, number, boolean)
	local secs = now - startedAt
	if secs <= 0 or secs > TrialRuns.MAX_SECONDS then
		return false, secs, false
	end
	if math.sqrt((px - t.endX) ^ 2 + (pz - t.endZ) ^ 2) > 40 then
		return false, secs, false
	end
	if TrialRuns.distance(t) / secs > TrialRuns.MAX_SPEED then
		return false, secs, false
	end
	return true, secs, secs <= t.par
end

return TrialRuns
