-- Ledger exploit review (claude C6): the only door to data.money. Money is never created from NaN, infinity,
-- zero or negative amounts, nor spent below zero, and every kind used by a service is a known kind.
local datas: { [any]: any } = {}
local load = newServer({
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
	},
}, {
	AnalyticsService = {},
	RunService = {
		IsStudio = function()
			return true
		end,
	},
	ServerStorage = {},
	Players = {
		PlayerAdded = { Connect = function() end },
		PlayerRemoving = { Connect = function() end },
		GetPlayers = function()
			return {}
		end,
	},
})
local Ledger = load("Ledger")

local function mk(id: number, money: number): any
	local attrs: { [string]: any } = {}
	local p: any = {
		UserId = id,
		Name = "L" .. id,
		SetAttribute = function(_, k: string, v: any)
			attrs[k] = v
		end,
		GetAttribute = function(_, k: string)
			return attrs[k]
		end,
	}
	datas[p] = { money = money, discoveries = {} }
	return p
end

-- Every kind the services use (found by reading src/server on 2026-12-15) is a known kind.
for _, kind in
	{
		"auction",
		"barn",
		"rumor",
		"code",
		"codex",
		"contract",
		"daily",
		"decor",
		"sell",
		"event",
		"objective",
		"parts",
		"partsale",
		"plot",
		"restore",
		"sinister",
		"shop",
		"recovery",
		"trial",
		"recall",
		"goal",
		"legend",
	}
do
	check(Ledger.KINDS[kind] ~= nil, kind .. " is a known Ledger kind")
end

local p = mk(1, 100)
local d = datas[p]
-- source: only finite positive amounts
check(Ledger.source(p, "sell", 50) == true and d.money == 150, "a normal source adds")
for _, bad in { 0, -5, 0 / 0, math.huge, -math.huge } do
	check(
		Ledger.source(p, "sell", bad) == false and d.money == 150,
		"source refuses " .. tostring(bad)
	)
end
check(
	Ledger.source({ UserId = 77 } :: any, "sell", 10) == false,
	"source with no profile is refused"
)

-- sink: cannot overdraw, cannot be negative or NaN (a negative sink would be free money)
check(Ledger.sink(p, "shop", 150) == true and d.money == 0, "can spend exactly all")
check(Ledger.sink(p, "shop", 1) == false and d.money == 0, "cannot go below zero")
d.money = 100
for _, bad in { -1, -1000000, 0 / 0, math.huge } do
	check(Ledger.sink(p, "shop", bad) == false and d.money == 100, "sink refuses " .. tostring(bad))
end
check(Ledger.sink({ UserId = 78 } :: any, "shop", 1) == false, "sink with no profile is refused")

-- Session totals follow the real flow.
local q = mk(2, 0)
Ledger.source(q, "contract", 300)
Ledger.sink(q, "shop", 120)
local t = Ledger.totals(q)
check(
	t.contract == 300 and t.shop == -120 and datas[q].money == 180,
	"totals match the money moved"
)

-- An unknown kind still moves money (warn only): a typo cannot be exploited, but it is analytics-blind.
check(
	Ledger.source(q, "typo_kind", 5) == true and datas[q].money == 185,
	"unknown kind is allowed, warned"
)

-- Flags: a transaction far above the median of its kind is flagged, not blocked.
local r = mk(3, 0)
for _ = 1, 6 do
	Ledger.source(r, "event", 10)
end
local flagsBefore = #Ledger.flags
Ledger.source(r, "event", 5000)
check(
	#Ledger.flags == flagsBefore + 1 and datas[r].money == 5060,
	"outlier is flagged and still paid"
)
