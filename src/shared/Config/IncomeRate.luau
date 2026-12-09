--!strict
-- IncomeRate (docs/LAUNCH_SPECS.md L7): coins per minute from real earning over the last half hour, for the
-- "about 25 min" estimate on the goal line. Pure, shared: the server keeps the buckets (Ledger) and publishes the rate
-- as the player attribute IncomePerMin; the client turns money left into words with describe().

local IncomeRate = {}

IncomeRate.BUCKET_SECONDS = 60
IncomeRate.BUCKETS = 30 -- a half-hour window
IncomeRate.MIN_SECONDS = 300 -- under five minutes of play, no estimate (one lucky sale is not a rate)
IncomeRate.PUBLISH_SECONDS = 10

-- Earning that counts: what a player makes by playing. Bonuses (daily, codex, objectives, events) do not.
IncomeRate.COUNTED = {
	sell = true,
	partsale = true,
	contract = true,
	restore = true,
	recovery = true,
} :: { [string]: boolean }

export type State = { start: number, buckets: { [number]: number } }

function IncomeRate.new(now: number): State
	return { start = now, buckets = {} }
end

function IncomeRate.add(state: State, kind: string, amount: number, now: number)
	if not IncomeRate.COUNTED[kind] or amount <= 0 then
		return
	end
	local index = math.floor(now / IncomeRate.BUCKET_SECONDS)
	state.buckets[index] = (state.buckets[index] or 0) + amount
	-- Forget buckets older than the window so the table stays small.
	for old in state.buckets do
		if old <= index - IncomeRate.BUCKETS then
			state.buckets[old] = nil
		end
	end
end

-- Coins per minute over the window, or nil while there is too little play to say.
function IncomeRate.perMinute(state: State, now: number): number?
	local played = now - state.start
	if played < IncomeRate.MIN_SECONDS then
		return nil
	end
	local window = math.min(played, IncomeRate.BUCKETS * IncomeRate.BUCKET_SECONDS)
	local index = math.floor(now / IncomeRate.BUCKET_SECONDS)
	local sum = 0
	for bucket, amount in state.buckets do
		if bucket > index - IncomeRate.BUCKETS then
			sum += amount
		end
	end
	return sum / (window / 60)
end

-- Words for how long `remaining` coins take at `perMinute`: "almost there!", "about 25 min", "about 3.5 h".
-- nil when there is no useful estimate (no rate yet, or under 1 coin a minute).
function IncomeRate.describe(remaining: number, perMinute: number?): string?
	if not perMinute or perMinute < 1 then
		return nil
	end
	if remaining <= 0 then
		return nil
	end
	local minutes = remaining / perMinute
	if minutes < 1 then
		return "almost there!"
	elseif minutes < 60 then
		return string.format("about %d min", math.ceil(minutes))
	end
	local hours = math.floor(minutes / 30 + 0.5) / 2
	return if hours == math.floor(hours)
		then string.format("about %d h", hours)
		else string.format("about %.1f h", hours)
end

return IncomeRate
