--!strict
-- C102 Season 1 pass rules (SEASON1_SPECS S2). Pure; the server grants. The existing Config/Pass is the client mock.
-- Everything has a free path, no coin multipliers. Cosmetic rewards are discovery keys; premium needs a receipt.
local SeasonPass = {}

SeasonPass.MAX_LEVEL = 40
SeasonPass.WEEK = 604800
SeasonPass.WEEKLY_CAP = 3000
SeasonPass.COIN_BASE = 200
SeasonPass.TIER_MULT = { 1, 3, 8, 20, 40 } -- C117: tier 5 was 50 (25.6% of weekly income in docs/ECONOMY_SIM.md), now 40
SeasonPass.XP = {
	strip = 5,
	sale = 10,
	full_load_sale = 20,
	contract = 25,
	daily_job = 60,
	convoy = 15,
	restoration = 150,
	quest_step = 40,
	trial_medal = 50,
	car_show = 50,
	tow = 40, -- C144: winch recovery; decided by Claude, owner may veto
} :: { [string]: number }
SeasonPass.FREE_BOLTS =
	{ [4] = 10, [14] = 10, [24] = 10, [34] = 10, [38] = 10 } :: { [number]: number }
SeasonPass.PREMIUM_BOLTS = {
	[4] = 50,
	[9] = 50,
	[14] = 50,
	[19] = 50,
	[24] = 50,
	[29] = 50,
	[34] = 50,
	[38] = 50,
	[39] = 50,
} :: { [number]: number }

function SeasonPass.xpForLevel(level: number): number
	return 300 + 10 * level
end

-- Total XP needed to finish a level.
function SeasonPass.xpToReach(level: number): number
	local sum = 0
	for l = 1, math.clamp(math.floor(level), 0, SeasonPass.MAX_LEVEL) do
		sum += SeasonPass.xpForLevel(l)
	end
	return sum
end

function SeasonPass.levelFor(totalXp: number): number
	local lvl = 0
	while lvl < SeasonPass.MAX_LEVEL and totalXp >= SeasonPass.xpToReach(lvl + 1) do
		lvl += 1
	end
	return lvl
end

-- Whole weeks since the season began, counting the first week as 1 (never below 1).
function SeasonPass.weeksIn(now: number, seasonStart: number): number
	return math.max(1, math.floor((now - seasonStart) / SeasonPass.WEEK) + 1)
end

-- Catch-up cap: 3,000 x weeks in, minus what was earned. Never negative.
function SeasonPass.room(now: number, seasonStart: number, earned: number): number
	return math.max(0, SeasonPass.WEEKLY_CAP * SeasonPass.weeksIn(now, seasonStart) - earned)
end

-- XP actually granted for an event given the room left. 0 for unknown events.
function SeasonPass.grant(event: string, room: number): number
	local base = SeasonPass.XP[event]
	if not base then
		return 0
	end
	return math.max(0, math.min(base, math.floor(room)))
end

-- Free coin bag on every level that is not a milestone (5, 10, ...); tier scaled.
function SeasonPass.coinReward(level: number, tier: number): number
	if level < 1 or level > SeasonPass.MAX_LEVEL or level % 5 == 0 then
		return 0
	end
	return SeasonPass.COIN_BASE * SeasonPass.TIER_MULT[math.clamp(math.floor(tier), 1, 5)] :: number
end

function SeasonPass.boltReward(level: number, premium: boolean): number
	return (if premium then SeasonPass.PREMIUM_BOLTS[level] else SeasonPass.FREE_BOLTS[level]) or 0
end

function SeasonPass.totalBolts(premium: boolean): number
	local sum = 0
	for l = 1, SeasonPass.MAX_LEVEL do
		sum += SeasonPass.boltReward(l, premium)
	end
	return sum
end

return SeasonPass
