-- BulletinService.read (claude C39): pays once per hint, flags before paying, no data pays nothing.
local data: any = nil
local paid: { number } = {}
local msgs: { string } = {}
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, kind, amount)
			check(kind == "rumor", "ledger kind is rumor")
			table.insert(paid, amount)
		end,
	},
	NotifyService = {
		send = function(_, m)
			table.insert(msgs, m)
		end,
	},
	RateLimit = {
		allow = function()
			return true
		end,
	},
}, nil)
local S = load("BulletinService")
local Hints = load("Hints")
local player: any = {}

data = nil
check(S.read(player) == 0 and #paid == 0, "no data pays nothing")
data = { discoveries = {} }
local n = S.read(player)
check(n >= 1 and #paid == n, "first read pays each of this week's hints")
for _, a in paid do
	check(a == Hints.PAYOUT, "each payout is Hints.PAYOUT")
end
local flagged = 0
for k, v in data.discoveries do
	if v == true and string.sub(k, 1, 5) == "hint_" then
		flagged += 1
	end
end
check(flagged == n, "one saved flag per hint paid")
check(S.read(player) == 0 and #paid == n, "second read pays nothing")
check(string.find(msgs[#msgs], "already", 1, true) ~= nil, "second read says so")
data.discoveries = {}
check(S.read(player) == n, "a fresh save is paid again")
