-- C91 Good Samaritan: pure rules and the title threshold.
local load = newServer({}, nil)
local G = load("GoodSamaritan")
local T = load("Titles")
local b1, t1 = G.rewardFor(1)
check(b1 == G.BONUS and t1 == false, "first rescue pays the bonus, no title")
local b9, t9 = G.rewardFor(9)
check(t9 == false and b9 > 0, "ninth rescue has no title")
local b10, t10 = G.rewardFor(10)
check(t10 == true and b10 > 0, "tenth rescue earns the title once")
local _, t11 = G.rewardFor(11)
check(t11 == false, "eleventh does not repeat the title")
local b0, t0 = G.rewardFor(0)
check(b0 == 0 and t0 == false, "zero is nothing")
local found = T.byId("samaritan")
check(found ~= nil, "title exists")
if found then
	check(
		found.earned({ stats = { rescues = 9 }, discoveries = {}, unlocks = {} }) == false,
		"9 rescues: locked"
	)
	check(
		found.earned({ stats = { rescues = 10 }, discoveries = {}, unlocks = {} }) == true,
		"10 rescues: earned"
	)
end
