-- C84 next-goal line for the first-sale banner.
local load = newServer({}, nil)
local N = load("NextGoal")
check(N.line(0) == "Next: Tier 1 at $1,500", "fresh player sees tier 1 at 1,500")
check(N.line(1499) == "Next: Tier 1 at $1,500", "just below the line")
check(N.line(1500) == "Next: Tier 2 at $60,000", "at 1,500 the next goal is tier 2")
check(N.line(2500000000) == nil, "nothing after the last tier")
check(N.nextTier(0) ~= nil and N.nextTier(0).tier == 1, "nextTier returns the table")
