-- C65 part 1: wear rules are bounded, monotonic and never make a truck undriveable.
local load = newServer({}, nil)
local Wear = load("VehicleWear")
check(Wear.addWear(0, 0, false, false, false) == 0, "no load, no wear")
check(Wear.addWear(0, -5, false, false, false) == 0, "negative kg ignored")
check(Wear.addWear(0, 0 / 0, false, false, false) == 0, "NaN ignored")
local base = Wear.addWear(0, 10000, false, false, false)
check(math.abs(base - 0.2) < 1e-9, "10,000 kg = 0.2 wear")
check(Wear.addWear(0, 10000, true, false, false) > base, "mud adds wear")
check(
	Wear.addWear(0, 10000, true, true, true) > Wear.addWear(0, 10000, true, false, false),
	"storm and towing add wear"
)
check(Wear.addWear(0.99, 1e9, true, true, true) == 1, "wear caps at 1")
check(
	Wear.speedFactor(0) == 1 and Wear.speedFactor(0.6) == 1,
	"fresh and lightly worn trucks are full speed"
)
check(math.abs(Wear.speedFactor(1) - 0.85) < 1e-9, "fully worn loses 15% speed, no more")
check(
	Wear.speedFactor(0.8) < 1 and Wear.speedFactor(0.8) > Wear.speedFactor(1),
	"speed loss grows with wear"
)
check(Wear.repairBill(7500, 0) == 0, "no wear, no bill")
check(Wear.repairBill(7500, 1) == 225, "full wear bill is 3% of price")
check(Wear.repairBill(100, 0.1) == 25, "tiny bills are floored at the minimum")
check(Wear.repairBill(22000, 1) <= 22000 * 0.03, "a repair never exceeds the cap")
