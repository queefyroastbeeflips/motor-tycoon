-- C187 goals board: deterministic picks, progress clamp, streak bonus, line text.
local load = newServer({}, nil)
local G = load("Goals")
local a = G.pick("daily", 20000)
local b = G.pick("daily", 20000)
check(#a == 3 and #b == 3, "three daily goals")
for i = 1, 3 do
	check(a[i].label == b[i].label and a[i].target == b[i].target, "same period, same board")
end
local seen = {}
for p = 20000, 20005 do
	seen[G.pick("daily", p)[1].target] = true
end
check(seen[5] and seen[8] and seen[12], "all three tiers appear across days")
check(#G.pick("weekly", 2857) == 3, "three weekly goals")
check(G.pick("weekly", 2857)[1].target >= 40, "weekly goals are bigger")
local goal = a[1]
check(G.progress(goal, 100, 100) == 0, "no progress yet")
check(G.progress(goal, 50, 100) == 0, "negative clamps to zero")
check(G.progress(goal, 999, 100) == goal.target, "progress caps at target")
check(G.done(goal, 100 + goal.target, 100), "done at target")
check(not G.done(goal, 100 + goal.target - 1, 100), "not done one short")
check(G.streakBonus(1) == 25 and G.streakBonus(3) == 75, "streak bonus grows")
check(G.streakBonus(50) == 175, "streak bonus capped at 7 days")
check(G.streakBonus(0) == 25, "streak bonus floor")
local text = G.line(goal, 2, false)
check(
	string.find(text, "[ ]", 1, true) ~= nil and string.find(text, "2/", 1, true) ~= nil,
	"open line"
)
check(string.find(G.line(goal, goal.target, true), "[x]", 1, true) ~= nil, "claimed line")

-- C186 town perk lines (TownRep config)
local T = load("TownRep")
local lines = T.perkLines({ Westfield = 2, Ironworks = 99 })
check(#lines == 3, "one line per town")
check(string.find(lines[1], "level 2/3", 1, true) ~= nil, "Westfield level 2")
check(string.find(lines[1], "Trusted", 1, true) ~= nil, "level 2 perk text")
check(string.find(lines[2], "level 3/3", 1, true) ~= nil, "level capped at max")
check(
	string.find(lines[3], "level 0/3", 1, true) ~= nil
		and string.find(lines[3], "5 favors", 1, true) ~= nil,
	"no rep shows next goal"
)

-- C181 weekly board
local W = load("WeeklyBoard")
local top = W.top({
	{ name = "b", gain = 50 },
	{ name = "a", gain = 50 },
	{ name = "c", gain = 900 },
	{ name = "d", gain = 0 },
	{ name = "e", gain = 10 },
	{ name = "f", gain = 0 / 0 },
})
check(#top == 3, "top three only")
check(top[1].name == "c" and top[2].name == "a" and top[3].name == "b", "order and tie by name")
check(#W.top({}) == 0 and W.lines({})[1] == "Nobody has earned this week yet", "empty board text")
check(W.lines(top)[1] == "1. c - $900", "board line")

-- C184 weather chip
local WX = load("Weather")
check(WX.chipText("Rain") == "Rain - mud +25%", "rain chip")
check(WX.chipText("Storm") == "Storm - mud +50%", "storm chip")
check(WX.chipText("Clear") == "Clear - mud normal", "clear chip")
check(WX.chipText("Bogus") == "" and WX.chipText(nil) == "", "unknown is empty")
