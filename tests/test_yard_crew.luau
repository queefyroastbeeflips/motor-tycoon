-- C99 yard crew rules: hiring, wages, storage cap, "We'll wait", catch-up cap.
local load = newServer({}, nil)
local Y = load("YardCrew")
check(Y.canHire(2, 0, 1e9) == false, "needs tier 3")
check(select(2, Y.canHire(3, 2, 1e9)) == "full", "tier 3 has 2 slots")
check(select(2, Y.canHire(3, 0, 24999)) == "money", "fee 25,000")
check(Y.canHire(3, 1, 25000) == true, "can hire at the fee")
check(
	Y.periods(599) == 0 and Y.periods(600) == 1 and Y.periods(99999) == 3,
	"catch-up capped at 3 periods"
)
local wage, kg, wait = Y.tick(3, 2, 10000, 0, 1)
check(wage == 1000 and kg == 240 and wait == false, "one period, two crew")
local _, kg2 = Y.tick(3, 2, 10000, 4900, 1)
check(kg2 == 100, "storage cap 5,000 kg")
local w3, k3, wt = Y.tick(3, 2, 900, 0, 2)
check(w3 == 0 and k3 == 0 and wt == true, "cannot pay: crew wait, no debt")
local w4, k4, wt4 = Y.tick(3, 2, 1500, 0, 2)
check(w4 == 1000 and k4 == 240 and wt4 == true, "pays one period then waits")
check(select(1, Y.tick(3, 0, 1e6, 0, 3)) == 0, "no crew, no wage")

-- C141: unpaid wages mean the crew wait, on every tier. No debt, no scrap.
for tier = 3, 5 do
	local r = Y.TIERS[tier]
	for crew = 1, r.slots do
		local cost = crew * r.wage
		local w, k, wt = Y.tick(tier, crew, cost - 1, 0, 1)
		check(
			w == 0 and k == 0 and wt == true,
			"tier " .. tier .. " crew " .. crew .. " short by 1: wait"
		)
		w, k, wt = Y.tick(tier, crew, 0, 0, 3)
		check(
			w == 0 and k == 0 and wt == true,
			"tier " .. tier .. " crew " .. crew .. " broke: wait"
		)
		w, k, wt = Y.tick(tier, crew, cost * 2 - 1, 0, 3)
		check(
			w == cost and k == crew * r.kgPerPeriod and wt == true,
			"tier " .. tier .. " crew " .. crew .. " pays one period then waits"
		)
		w, k, wt = Y.tick(tier, crew, cost * 3, 0, 3)
		check(w == cost * 3 and wt == false, "tier " .. tier .. " crew " .. crew .. " paid in full")
		check(
			w <= cost * 3 and select(1, Y.tick(tier, crew, cost * 2 - 1, 0, 3)) <= cost * 2 - 1,
			"wage never exceeds cash"
		)
		local _, full = Y.tick(tier, crew, 1e9, r.storeKg, 3)
		check(full == 0, "tier " .. tier .. " full store adds no scrap")
	end
end
