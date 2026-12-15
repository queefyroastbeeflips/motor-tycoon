--!strict
-- C99 Yard Crew and storage (docs/DETAILS_BOOK.md 8, SEASON1_SPECS S5). Tier 3+. Numbers for slots, fees and wages
-- are from the book; kg per period and the catch-up cap are TEST VALUES to be tuned with the economy sim.
local YardCrew = {}

export type TierRow = {
	slots: number,
	fee: number,
	wage: number,
	storeKg: number,
	kgPerPeriod: number,
}

YardCrew.PERIOD = 600 -- seconds between wages and passive scrap
YardCrew.MAX_CATCHUP = 3 -- most periods credited at once (lag only; crew never work while the owner is away)
YardCrew.NAMES = { "Big Lou", "Tess", "Moose", "Dot", "Ricky", "Nell" }
YardCrew.TIERS = {
	[3] = { slots = 2, fee = 25000, wage = 1500, storeKg = 5000, kgPerPeriod = 120 },
	[4] = { slots = 4, fee = 80000, wage = 4000, storeKg = 15000, kgPerPeriod = 300 },
	[5] = { slots = 6, fee = 250000, wage = 10000, storeKg = 40000, kgPerPeriod = 700 },
} :: { [number]: TierRow }

function YardCrew.row(tier: number): TierRow?
	return YardCrew.TIERS[math.clamp(math.floor(tier), 0, 5)]
end

-- (ok, reason). Hire needs tier 3+, a free slot and the fee.
function YardCrew.canHire(tier: number, crew: number, money: number): (boolean, string)
	local r = YardCrew.row(tier)
	if not r then
		return false, "tier"
	end
	if crew >= r.slots then
		return false, "full"
	end
	if money < r.fee then
		return false, "money"
	end
	return true, "ok"
end

-- Periods to credit from the seconds since the last tick, capped.
function YardCrew.periods(elapsed: number): number
	if elapsed ~= elapsed or elapsed < YardCrew.PERIOD then
		return 0
	end
	return math.min(YardCrew.MAX_CATCHUP, math.floor(elapsed / YardCrew.PERIOD))
end

-- One tick result: (wagePaid, kgAdded, waiting). If the wage cannot be paid the crew wait (no debt, no scrap).
function YardCrew.tick(
	tier: number,
	crew: number,
	money: number,
	stored: number,
	periods: number
): (number, number, boolean)
	local r = YardCrew.row(tier)
	if not r or crew <= 0 or periods <= 0 then
		return 0, 0, false
	end
	local n = math.min(crew, r.slots)
	local wage, kg = 0, 0
	for _ = 1, periods do
		local cost = n * r.wage
		if money - wage < cost then
			return wage, kg, true
		end
		wage += cost
		kg = math.min(r.storeKg - stored, kg + n * r.kgPerPeriod)
	end
	return wage, math.max(0, kg), false
end

return YardCrew
