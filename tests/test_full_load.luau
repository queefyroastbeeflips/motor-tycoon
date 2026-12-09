-- FULL LOAD (LAUNCH_SPECS L2): 5% more on the truck's load when the truck is at least 90% full.
local load = newServer({}, nil)
local Pricing = load("Pricing")

check(Pricing.fullLoadBonus(950, 1000, 2000) == 100, "95% full pays 5%")
check(Pricing.fullLoadBonus(900, 1000, 2000) == 100, "exactly 90% counts")
check(Pricing.fullLoadBonus(850, 1000, 2000) == 0, "85% full pays nothing extra")
check(Pricing.fullLoadBonus(1000, 0, 2000) == 0, "no capacity, no bonus")
check(Pricing.fullLoadBonus(1000, 1000, 0) == 0, "nothing sold from the truck, no bonus")
check(Pricing.fullLoadBonus(600, 600, 19) == 0, "the bonus rounds down")
check(Pricing.price("Machine", 400, 1) == 500, "machine pricing unchanged")
