-- Daily jobs (UPDATE1_SPECS U5): the pure rules in Config/Jobs.
local load = newServer({}, nil)
local Jobs = load("Jobs")
local DAY = 20000
local USER = 1234

local state = Jobs.empty()
check(Jobs.rollover(state, DAY, USER, 0, false) == 0, "a first day owes nothing")
check(#state.list == 3, "three jobs show")
local seen = {}
for _, entry in state.list do
	check(not seen[entry.id], "three different jobs")
	seen[entry.id] = true
	check(Jobs.get(entry.id).wired, "only wired jobs are offered")
end

-- the same day and user always get the same jobs; another user differs somewhere
local again = Jobs.empty()
Jobs.rollover(again, DAY, USER, 0, false)
for i = 1, 3 do
	check(again.list[i].id == state.list[i].id, "the pick is stable per day and user")
end
local differs = false
for user = 1, 40 do
	local other = Jobs.empty()
	Jobs.rollover(other, DAY, user, 5, false)
	for i = 1, 3 do
		if other.list[i].id ~= state.list[i].id then
			differs = true
		end
	end
end
check(differs, "other players get other jobs")

-- tier gating and weather: nothing a player cannot do, no storm job on a dry day
for user = 1, 60 do
	local s = Jobs.empty()
	Jobs.rollover(s, DAY + user, user, 0, false)
	for _, entry in s.list do
		local job = Jobs.get(entry.id)
		check(job.minTier <= 0, "tier 0 never gets " .. entry.id)
		check(not job.storm, "no storm job on a dry day")
	end
end

-- progress counts the right events only
local s = Jobs.empty()
s.day = DAY
s.list = {
	{ id = "strip_appliances", target = 5, progress = 0, claimed = false },
	{ id = "strip_wrecks", target = 3, progress = 0, claimed = false },
	{ id = "sell_500", target = 500, progress = 0, claimed = false },
}
check(
	Jobs.note(s, "strip", "Appliance", 1) and s.list[1].progress == 1,
	"an appliance strip counts"
)
check(s.list[2].progress == 0, "an appliance is not a wreck")
check(not Jobs.note(s, "strip", "Appliance", 0), "zero does nothing")
Jobs.note(s, "strip", "CarWreck", 1)
check(s.list[2].progress == 1, "a wreck counts")
Jobs.note(s, "sell_kg", nil, 800)
check(s.list[3].progress == 500, "progress stops at the target")
check(not Jobs.note(s, "process", nil, 1), "unrelated event moves nothing")

-- claim pays once, scaled by tier, and only when finished
check(Jobs.claim(s, 1, 0) == nil, "not finished: no pay")
check(Jobs.claim(s, 3, 0) == 200, "tier 0 pays the plain coins")
check(Jobs.claim(s, 3, 0) == nil, "a claim pays once")
local scales = { [0] = 1, [1] = 1, [2] = 3, [3] = 8, [4] = 20, [5] = 50 }
for tier, scale in scales do
	check(Jobs.scale(tier) == scale, "tier scale " .. tier)
end
check(Jobs.reward(Jobs.get("sell_500"), 5) == 200 * 50, "tier 5 pays x50")
check(Jobs.claim(s, 9, 0) == nil, "a bad index pays nothing")

-- reroll: once a day, only an untouched job, never a duplicate
local r = Jobs.empty()
Jobs.rollover(r, DAY, USER, 5, false)
local before = r.list[1].id
check(Jobs.reroll(r, 1, USER, 5, false), "reroll works")
check(r.list[1].id ~= before, "reroll gives a different job")
for i = 2, 3 do
	check(r.list[i].id ~= r.list[1].id, "no duplicate after a reroll")
end
check(not Jobs.reroll(r, 2, USER, 5, false), "only one free reroll a day")
local p = Jobs.empty()
Jobs.rollover(p, DAY, USER, 5, false)
p.list[1].progress = 1
check(not Jobs.reroll(p, 1, USER, 5, false), "a job with progress cannot be rerolled")

-- day change: a finished unclaimed job pays, an unfinished one is dropped, a claimed one never pays twice
local d = Jobs.empty()
d.day = DAY
d.list = {
	{ id = "sell_500", target = 500, progress = 500, claimed = false },
	{ id = "strip_crates", target = 8, progress = 7, claimed = false },
	{ id = "strip_appliances", target = 5, progress = 5, claimed = true },
}
check(
	Jobs.rollover(d, DAY + 1, USER, 2, false) == 200 * 3,
	"the finished job pays at the day change, with the tier scale"
)
check(d.day == DAY + 1 and #d.list == 3 and not d.rerolled, "a fresh day, fresh jobs, reroll back")
check(Jobs.rollover(d, DAY + 1, USER, 2, false) == 0, "the same day twice pays nothing")

-- C47: the winch rescue job is offered only while the winch flag is on, and counts "recover" events.
Jobs.FLAGS_ON.winch = false
for t = 0, 5 do
	for _, j in Jobs.eligible(t, true) do
		check(j.id ~= "recover", "recover is hidden while the winch flag is off")
	end
end
Jobs.FLAGS_ON.winch = true
local found = false
for _, j in Jobs.eligible(1, false) do
	found = found or j.id == "recover"
end
check(found, "recover is offered at tier 1 with the flag on")
local st = Jobs.empty()
table.insert(st.list, { id = "recover", target = 2, progress = 0, claimed = false })
check(Jobs.note(st, "recover", nil, 1) and st.list[1].progress == 1, "a recovery counts")
Jobs.FLAGS_ON.winch = false
