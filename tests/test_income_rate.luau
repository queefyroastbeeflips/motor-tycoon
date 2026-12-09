-- Goal line time estimate (LAUNCH_SPECS L7): coins per minute over the last half hour, and the words for it.
local load = newServer({}, nil)
local IncomeRate = load("IncomeRate")

local s = IncomeRate.new(0)
IncomeRate.add(s, "sell", 600, 60)
check(IncomeRate.perMinute(s, 120) == nil, "under five minutes: no rate")
IncomeRate.add(s, "sell", 600, 240)
IncomeRate.add(s, "daily", 5000, 250) -- bonuses do not count
IncomeRate.add(s, "contract", 300, 290)
local r = IncomeRate.perMinute(s, 300)
check(r ~= nil and math.abs((r :: number) - 300) < 1e-6, "1,500 over 5 minutes is 300 a minute")
-- Old buckets drop out of the half-hour window.
IncomeRate.add(s, "sell", 100, 60 * 40)
local later = IncomeRate.perMinute(s, 60 * 40)
check(
	later ~= nil and math.abs((later :: number) - 100 / 30) < 1e-6,
	"only the last half hour counts"
)

check(IncomeRate.describe(1000, nil) == nil, "no rate, no estimate")
check(IncomeRate.describe(1000, 0.5) == nil, "under a coin a minute, no estimate")
check(IncomeRate.describe(50, 100) == "almost there!", "under a minute")
check(IncomeRate.describe(2500, 100) == "about 25 min", "minutes")
check(IncomeRate.describe(100 * 60 * 3.4, 100) == "about 3.5 h", "half hours")
check(IncomeRate.describe(100 * 60 * 2, 100) == "about 2 h", "whole hours")
check(IncomeRate.describe(0, 100) == nil, "nothing left")
