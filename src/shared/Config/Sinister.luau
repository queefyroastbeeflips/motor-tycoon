--!strict
-- Sinister grade payouts (planner Q4 hotfix). First Sinister ever pays FIRST; later ones pay REPEAT; at most
-- DAILY_CAP paid Sinister finds per profile per UTC day (the first counts). Pure, so it can be checked
-- without Studio. Paid finds are saved as discoveries["sinister_paid_<day>_<n>"].

local Sinister = {}

Sinister.CHANCE = 0.01
Sinister.FIRST = 1500
Sinister.REPEAT = 300
Sinister.DAILY_CAP = 3

function Sinister.day(now: number): number
	return math.floor(now / 86400)
end

function Sinister.key(day: number, n: number): string
	return string.format("sinister_paid_%d_%d", day, n)
end

-- How many paid finds this profile already has today.
function Sinister.paidToday(discoveries: { [string]: boolean }, day: number): number
	local n = 0
	for i = 1, Sinister.DAILY_CAP do
		if discoveries[Sinister.key(day, i)] then
			n = i
		end
	end
	return n
end

-- Amount to pay for this find (0 at the daily cap).
function Sinister.payout(firstEver: boolean, paidToday: number): number
	if paidToday >= Sinister.DAILY_CAP then
		return 0
	end
	return if firstEver then Sinister.FIRST else Sinister.REPEAT
end

-- Deterministic Sinister roll for one wreck: server salt (random per server), day and spawn counter.
function Sinister.rolls(serverSalt: number, day: number, counter: number): boolean
	local r = Random.new(serverSalt + day * 131 + counter * 7919):NextNumber()
	return r < Sinister.CHANCE
end

return Sinister
