-- SalvageService payout helpers (claude C24 follow-up): Sinister payout and daily cap, bay and common scaling.
local datas: { [any]: any } = {}
local sourced: { { any } } = {}
local notes: { string } = {}
local dirty = 0
local firstEver = true
local load = newServer({
	CargoService = {},
	BadgeAwardService = {},
	WreckClassService = {},
	BarnKeyService = {},
	JobService = {},
	ObjectiveService = {},
	PartRollService = {},
	PartWorldService = {},
	EventParticipation = {},
	ScrapRushService = {},
	WeatherService = {},
	Flags = {
		enabled = function()
			return false
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function()
			dirty += 1
		end,
	},
	Ledger = {
		source = function(_, kind, amount)
			table.insert(sourced, { kind, amount })
		end,
		funnel = function() end,
	},
	CodexService = {
		discover = function()
			return firstEver
		end,
	},
	NotifyService = {
		send = function(_, m)
			table.insert(notes, m)
		end,
	},
}, nil)
local S = load("SalvageService")
local Sinister = load("Sinister")
local Materials = load("Materials")

local player: any = { UserId = 1 }
check(S.paySinister({ UserId = 2 }, 1000) == 0 and #sourced == 0, "no data pays nothing")

datas[player] = { discoveries = {} }
local now = 86400 * 100 + 5
check(S.paySinister(player, now) == Sinister.FIRST, "first ever pays the big amount")
check(
	sourced[1][1] == "sinister" and sourced[1][2] == Sinister.FIRST and dirty == 1,
	"paid through Ledger kind sinister"
)
firstEver = false
check(S.paySinister(player, now + 10) == Sinister.REPEAT, "repeat pays the small amount")
check(S.paySinister(player, now + 20) == Sinister.REPEAT, "third find still pays")
check(Sinister.DAILY_CAP == 3, "cap is 3 (update test if tuned)")
local total = #sourced
check(
	S.paySinister(player, now + 30) == 0 and #sourced == total,
	"fourth find the same day pays nothing"
)
check(string.find(notes[#notes], "daily limit") ~= nil, "player told it is the daily limit")
check(S.paySinister(player, now + 86400) == Sinister.REPEAT, "next UTC day pays again")
local stale = 0
for key in datas[player].discoveries do
	if string.find(key, "sinister_paid_" .. Sinister.day(now) .. "_", 1, true) then
		stale += 1
	end
end
check(stale == 0, "old day keys are dropped: " .. stale)

-- scaling: rare materials never change, commons average out to the factor
local rareId, commonId
for id, m in Materials do
	if type(m) == "table" then
		if m.rare == true then
			rareId = rareId or id
		else
			commonId = commonId or id
		end
	end
end
check(rareId ~= nil and commonId ~= nil, "materials have both a rare and a common entry")
local sum = 0
for _ = 1, 2000 do
	local r = { [commonId] = 10, [rareId] = 3 }
	S.bayScale(r)
	check(r[rareId] == 3, "bay never scales rare")
	check(r[commonId] == 12 or r[commonId] == 13, "bay 10 -> 12 or 13: " .. r[commonId])
	sum += r[commonId]
end
check(math.abs(sum / 2000 - 12.5) < 0.2, "bay average is 12.5: " .. sum / 2000)
local r = { [commonId] = 10, [rareId] = 3, unknownMat = 4 }
S.scaleCommon(r, 2)
check(r[commonId] == 20 and r[rareId] == 3, "factor 2 doubles commons exactly, rare untouched")
check(r.unknownMat == 8, "unknown id is treated as common")
S.scaleCommon(r, 0)
check(r[commonId] == 0 or r[commonId] == 1, "factor 0 gives at most 1 (random rounding)")
