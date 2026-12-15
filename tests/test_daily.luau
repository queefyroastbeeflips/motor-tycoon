-- DailyService: streak pays once per UTC day, a missed day pauses (never resets) the streak, day 3 and 7 unlock
-- cosmetics, day 7 awards the badge and bolts, the cycle wraps, and the kill switch pays nothing.
local flagOn = true
local datas, paid, badges, bolts, notes = {}, {}, {}, {}, {}
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "daily" and flagOn
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, kind, amount)
			table.insert(paid, { kind = kind, amount = amount })
			return true
		end,
	},
	NotifyService = {
		send = function(_, text)
			table.insert(notes, text)
		end,
	},
	BadgeAwardService = {
		award = function(_, id)
			table.insert(badges, id)
		end,
	},
	Bolts = {
		DAILY_SEVEN = 5,
		add = function(_, n)
			table.insert(bolts, n)
			return true
		end,
	},
}, {
	Players = {
		PlayerAdded = { Connect = function() end },
		GetPlayers = function()
			return {}
		end,
	},
	RunService = {
		IsStudio = function()
			return true
		end,
	},
})
local Daily = load("DailyService")

local function newPlayer(id: number)
	local p = {
		UserId = id,
		attrs = {},
		SetAttribute = function(self, k, v)
			self.attrs[k] = v
		end,
	}
	datas[p] = { discoveries = {} }
	return p
end
local function total(): number
	local sum = 0
	for _, e in paid do
		sum += e.amount
	end
	return sum
end

local p = newPlayer(1)
check(Daily.claim(p) == true, "first claim pays")
check(
	#paid == 1 and paid[1].kind == "daily" and paid[1].amount == 50,
	"day 1 pays 50 as kind daily"
)
check(Daily.claim(p) == false and #paid == 1, "a second claim the same day pays nothing")
check(
	p.attrs.DailyStreak == 1 and p.attrs.DailyBest == 1 and p.attrs.DailyNext == 75,
	"attributes: streak 1, next 75"
)

-- a day away, then a day skipped: the streak pauses, it does not restart
Daily.dev(p, "next")
check(#paid == 2 and paid[2].amount == 75, "day 2 pays 75")
Daily.dev(p, "skip")
check(#paid == 3 and paid[3].amount == 100, "after a missed day the streak carries on at day 3")
check(datas[p].discoveries.daily_streak == 3, "streak never reset by a gap")
check(datas[p].discoveries.daily_tint == true, "day 3 unlocks the Daily Teal paint")
check(datas[p].discoveries.daily_plate == nil and #badges == 0, "no plate or badge before day 7")

for day = 4, 7 do
	Daily.dev(p, "next")
	check(datas[p].discoveries.daily_streak == day, "streak reaches day " .. day)
end
check(paid[7].amount == 200, "day 7 pays 200")
check(datas[p].discoveries.daily_plate == true, "day 7 unlocks the gold plate")
check(#badges == 1 and badges[1] == "week_warrior", "day 7 awards week_warrior once")
check(#bolts == 1 and bolts[1] == 5, "day 7 grants the Gold Bolts once")

Daily.dev(p, "next")
check(paid[8].amount == 50 and p.attrs.DailyStreak == 8, "the cycle wraps: day 8 pays like day 1")
check(datas[p].discoveries.daily_best == 8, "best follows the streak")
check(#badges == 1 and #bolts == 1, "no repeat badge or bolts on the wrapped day")

-- reset clears streak and cosmetics but keeps the best
Daily.dev(p, "reset")
check(
	datas[p].discoveries.daily_streak == 0 and datas[p].discoveries.daily_best == 8,
	"reset keeps best only"
)
check(
	datas[p].discoveries.daily_tint == nil and datas[p].discoveries.daily_plate == nil,
	"reset clears cosmetics"
)

-- no profile loaded: nothing paid, no error
local before = total()
local ghost = { UserId = 2, SetAttribute = function() end }
check(Daily.claim(ghost) == false and total() == before, "no data: nothing paid")

-- kill switch: nothing paid, nothing saved
flagOn = false
local q = newPlayer(3)
Daily.dev(q, "next")
check(
	Daily.claim(q) == false and total() == before and datas[q].discoveries.daily_streak == nil,
	"flag off: no pay, no save"
)
