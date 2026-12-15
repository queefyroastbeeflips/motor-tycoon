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
check(wage == 3000 and kg == 240 and wait == false, "one period, two crew")
local _, kg2 = Y.tick(3, 2, 10000, 4900, 1)
check(kg2 == 100, "storage cap 5,000 kg")
local w3, k3, wt = Y.tick(3, 2, 2000, 0, 2)
check(w3 == 0 and k3 == 0 and wt == true, "cannot pay: crew wait, no debt")
local w4, k4, wt4 = Y.tick(3, 2, 3500, 0, 2)
check(w4 == 3000 and k4 == 240 and wt4 == true, "pays one period then waits")
check(select(1, Y.tick(3, 0, 1e6, 0, 3)) == 0, "no crew, no wage")
