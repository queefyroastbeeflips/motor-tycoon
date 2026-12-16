-- C101 Dustbowl rules: tier gate, Sun-Baked, dust storm schedule.
local load = newServer({}, nil)
local D = load("Dustbowl")
check(D.canWork(4) and not D.canWork(3), "tier 4 to work the ghost town")
check(D.sunBaked(0.14) and not D.sunBaked(0.15), "15 percent Sun-Baked")
check(D.value(1000, true) == 1300 and D.value(1000, false) == 1000, "value x1.3")
local blowing, total, last, gaps, starts = 0, 0, false, {}, {}
for t = 1000000, 1000000 + 86400 do
	local on, ends = D.storm(t)
	if on then
		blowing += 1
		check(ends > t and ends - t <= D.STORM_SECONDS, "end time ahead")
	else
		check(ends == 0, "no end time when calm")
	end
	if on and not last then
		table.insert(starts, t)
	end
	last = on
end
check(blowing > 0 and blowing < 86400 * 0.15, "storm is rare")
for i = 2, #starts do
	local gap = starts[i] - starts[i - 1]
	check(gap >= 1800 and gap <= 2700, "30 to 45 minutes between storms")
end
check(#starts >= 30, "about 38 storms a day")
check(
	D.regionAllows("Dustbowl", 4) and not D.regionAllows("Dustbowl", 3),
	"gate only the Dustbowl by tier"
)
check(
	D.regionAllows("Westfield", 0) and D.regionAllows("Ironworks", 0),
	"other regions are open to all"
)
