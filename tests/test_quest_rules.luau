-- C104 quest rules and rewards.
local load = newServer({}, nil)
local R = load("QuestRules")
local Rewards = load("QuestRewards")
local steps = {
	{ kind = "find", target = "A", count = 1 },
	{ kind = "haul", target = "Block", count = 3 },
	{ kind = "talk", target = "Gus", count = 1 },
}
local s = R.start()
local _, moved = R.apply(s, steps, "find", "B", 1)
check(not moved and s.step == 1, "wrong target does nothing")
_, moved = R.apply(s, steps, "haul", "A", 1)
check(not moved, "wrong kind does nothing")
_, moved = R.apply(s, steps, "find", "A", 1)
check(moved and s.step == 2, "find advances")
_, moved = R.apply(s, steps, "haul", "Block", 2)
check(not moved and s.count == 2 and s.step == 2, "partial haul counts")
_, moved = R.apply(s, steps, "haul", "Block", 50)
check(moved and s.step == 3 and s.count == 0, "haul capped at the step count")
local _, m2, fin = R.apply(s, steps, "talk", "Gus", 1)
check(m2 and fin and s.done, "last step finishes")
_, moved = R.apply(s, steps, "talk", "Gus", 1)
check(not moved, "done quest ignores events")
check(not select(2, R.apply(R.start(), steps, "find", "A", 0 / 0)), "NaN amount ignored")
check(
	not select(
		2,
		R.apply(
			{ step = 1, count = 0, done = false },
			{ { kind = "tow", target = "X", count = 1 } },
			"tow",
			"X",
			1
		)
	),
	"uncounted kinds never advance"
)
local p = R.pack({ step = 3, count = 7, done = false })
local u = R.unpack(p)
check(u ~= nil and u.step == 3 and u.count == 7 and not u.done, "pack round trip")
check(R.unpack(R.pack({ step = 1, count = 0, done = true })).done, "done round trip")
check(
	R.unpack(0) == nil and R.unpack("x") == nil and R.unpack(nil) == nil,
	"bad saved value is no quest"
)
local Story = load("Story")
for id, r in Rewards.BY_QUEST do
	check(Story.quests[id] ~= nil and r.coins > 0, "reward " .. id .. " matches a real quest")
end
