-- C94 cosmetic track: play-earned unlock rules, and the paints they open exist.
local load = newServer({}, nil)
local C = load("CosmeticTrack")
check(#C.newlyEarned({}, {}) == 0, "nothing earned with no stats")
check(#C.newlyEarned({ totalEarned = 25000 }, {}) == 1, "first rung at 25k")
check(#C.newlyEarned({ totalEarned = 25000 }, { track_slate = true }) == 0, "no repeat unlock")
check(#C.newlyEarned({ totalEarned = 600000, rescues = 10 }, {}) == 3, "all three at once")
check(#C.newlyEarned({ totalEarned = "x" }, {}) == 0, "bad stat ignored")
local P = load("Paint")
local have = {}
for _, c in P.COLORS do
	if c.requiresDiscovery then
		have[c.requiresDiscovery] = true
	end
end
for _, r in C.RUNGS do
	check(have[r.discovery] == true, r.id .. " has a paint")
end
-- C159: display line
check(
	C.nextLine({ totalEarned = 1000 }, {}) == "Next paint: Earn $25,000 in total sales (1000/25000)",
	"first rung line"
)
check(
	C.nextLine({ rescues = 99 }, { track_slate = true }):find("%(10/10%)") ~= nil,
	"second rung capped"
)
check(
	C.nextLine({}, { track_slate = true, track_ember = true, track_royal = true }) == "",
	"all unlocked gives none"
)
