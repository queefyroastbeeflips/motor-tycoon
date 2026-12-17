-- C93 Legend quest: ordered steps from stats.
local load = newServer({}, nil)
local L = load("LegendQuest")
local done = {}
local s1 = L.current(done) :: any
check(s1.id == "legend1", "starts at step 1")
check(
	L.met(s1, { rescues = 4 }) == false and L.met(s1, { rescues = 5 }) == true,
	"rescue threshold"
)
done[L.key(s1)] = true
local s2 = L.current(done) :: any
check(s2.id == "legend2", "then step 2")
check(L.met(s2, { rescues = 99 }) == false, "step 2 needs earnings, not rescues")
check(L.met(s2, { totalEarned = 1000000 }) == true, "earnings threshold")
done[L.key(s2)] = true
done[L.key(L.current(done) :: any)] = true
check(L.current(done) == nil, "all three done leaves nothing")
check(L.met(s1, { rescues = "x" }) == false, "bad stat type is not met")
-- C158: display line
check(L.line(done, {}) == "", "all done gives no line")
check(
	L.line({}, { rescues = 2 }) == "Legend: Rescue 5 stuck vehicles with the winch (2/5)",
	"progress line"
)
check(L.line({}, { rescues = 99 }):find("%(5/5%)") ~= nil, "progress capped at need")
check(L.line({}, {}):find("%(0/5%)") ~= nil, "missing stat is zero")
