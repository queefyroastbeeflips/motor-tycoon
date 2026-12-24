--!strict
-- C100 Legend Contract: the Ironworks Teardown (SEASON1_SPECS S7). Pure rules; the service holds the live state.
local LegendContract = {}

LegendContract.STEPS = 60
LegendContract.WINDOW_START = 18 * 3600 -- 18:00 UTC, seconds into the day
LegendContract.WINDOW_END = 22 * 3600
LegendContract.ANNOUNCE_BEFORE = 600
LegendContract.LIFETIME = 1800 -- leaves after 30 minutes
LegendContract.POOL_BASE = 20000
LegendContract.MIN_STEPS_PART = 5 -- steps needed for the guaranteed Epic part
LegendContract.MIN_TIER = 3 -- Hydraulic Shear tier; the service checks the tool itself
LegendContract.CREW_TROPHY_MIN = 3
LegendContract.PARTIAL = 0.5
-- C143: most one player can be paid from one contract, by tier. Sized so 7 days a week stays under 25% of income (ECONOMY_SIM).
LegendContract.PLAYER_CAP = { 2500, 9000, 8500, 8000, 6000 }

-- Start second (into the UTC day) for a day number: same on every server, spread over 18:00-22:00.
function LegendContract.startSecond(day: number): number
	local h = (math.floor(day) * 2654435761) % 4294967296
	return LegendContract.WINDOW_START
		+ h % (LegendContract.WINDOW_END - LegendContract.WINDOW_START)
end

-- Pool = base x average tier of helpers (helpers = players with at least one step). 0 with no helpers.
function LegendContract.pool(tiers: { number }): number
	if #tiers == 0 then
		return 0
	end
	local sum = 0
	for _, t in tiers do
		sum += t
	end
	return LegendContract.POOL_BASE * (sum / #tiers)
end

-- Split a pool by steps done. Finished = full pool; timed out = 50%. Returns whole coins by key.
function LegendContract.split(
	pool: number,
	steps: { [string]: number },
	finished: boolean
): { [string]: number }
	local total = 0
	for _, n in steps do
		total += n
	end
	local out: { [string]: number } = {}
	if total <= 0 then
		return out
	end
	local amount = if finished then pool else pool * LegendContract.PARTIAL
	for k, n in steps do
		out[k] = math.floor(amount * n / total)
	end
	return out
end

-- C143: cap each payout at PLAYER_CAP_PER_TIER x that player's tier. Pure; the caps table is by the same keys as pay.
function LegendContract.capPay(
	pay: { [string]: number },
	tierByKey: { [string]: number }
): { [string]: number }
	local out: { [string]: number } = {}
	for k, v in pay do
		local tier = math.clamp(math.floor(tierByKey[k] or 1), 1, #LegendContract.PLAYER_CAP)
		out[k] = math.min(v, LegendContract.PLAYER_CAP[tier])
	end
	return out
end

-- Epic part only when finished and the player did enough steps.
function LegendContract.getsEpic(stepsDone: number, finished: boolean): boolean
	return finished and stepsDone >= LegendContract.MIN_STEPS_PART
end

function LegendContract.crewTrophy(crewMembersTakingPart: number): boolean
	return crewMembersTakingPart >= LegendContract.CREW_TROPHY_MIN
end

return LegendContract
