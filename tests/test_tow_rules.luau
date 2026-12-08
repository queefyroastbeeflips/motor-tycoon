-- Tow ratings: under-rated vehicles are refused, at-rating is slow, below-rating is full speed.
local load = newServer({})
local Rules = load("TowRules")
local ok, f = Rules.check("TowTruck", "Bus")
check(ok and f == 0.65, "tow truck pulls a bus slowly")
ok, f = Rules.check("TowTruck", "Sedan")
check(ok and f == 1, "tow truck pulls a sedan at full speed")
ok = Rules.check("StarterPickup", "SUV")
check(not ok, "starter pickup cannot pull an SUV")
ok, f = Rules.check("StarterPickup", nil)
check(ok and f == 0.65, "plain wreck counts as class 2, at the pickup's rating")
ok = Rules.check("UtilityTrailer", "Compact")
check(not ok, "trailers pull nothing")
ok = Rules.check("Mystery", "Compact")
check(not ok, "unknown vehicle has rating 0")
check(Rules.loadClass("Nonsense") == 2, "unknown class falls back")
check(Rules.loadFor(0.3, 1) == 0.3, "no change below rating")
check(
	math.abs((1 - 0.45 * Rules.loadFor(0.3, 0.65)) - 0.65) < 0.01,
	"at rating the truck runs at 65 percent"
)
check(Rules.loadFor(0.95, 0.65) == 0.95, "a heavier wreck keeps its own load")
