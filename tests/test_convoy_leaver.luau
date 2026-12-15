local online, profiles, money, release, joined = {}, {}, {}, nil, signal()
local Players = {
	PlayerAdded = joined,
	GetPlayers = function()
		return {}
	end,
	GetPlayerByUserId = function(_, id)
		return online[id]
	end,
}
local load = newServer({
	DataService = {
		get = function(p)
			return profiles[p.UserId]
		end,
		markDirty = function() end,
		onBeforeRelease = function(f)
			release = f
		end,
	},
	Ledger = {
		source = function(p, _, n)
			money[p.UserId] = (money[p.UserId] or 0) + n
			return true
		end,
	},
	NotifyService = { send = function() end },
	RateLimit = { connectPrompt = function() end },
	Flags = {
		enabled = function(name)
			return name == "convoys"
		end,
	},
}, { Players = Players, RunService = {
	IsStudio = function()
		return false
	end,
} })

local Convoy = load("ConvoyService")
Convoy.start()
table.clear(spawned)

local function join(id)
	local p = { UserId = id, Parent = true }
	online[id] = p
	profiles[id] = profiles[id] or { inventory = {}, stats = { totalEarned = 0 } }
	joined:Fire(p)
	for _, s in spawned do
		s[1](table.unpack(s[2]))
	end
	table.clear(spawned)
	return p
end
local function giveAll(p)
	for _, m in { "SteelSheet", "CopperWire", "MixedScrap" } do
		profiles[p.UserId].inventory[m] = 5
	end
end

local a, b = join(1), join(2)
giveAll(a)
check(Convoy.contribute(a) == 5, "a delivers")
release(a)
online[1] = nil
local owed = profiles[1].stats.convoyPending
check(owed and owed > 0, "leaver is owed a share")
check(money[1] == nil, "nothing is paid while leaving")

-- Fill the order with b: b must only get b's weight, not the leaver's.
profiles[2].inventory = { SteelSheet = 100000, CopperWire = 100000, MixedScrap = 100000 }
local Materials, Contracts = load("Materials"), load("Contracts")
local taken = Convoy.contribute(b)
check(taken > 0, "b finishes the order")
local total = money[2]
local reward
for name, m in Materials do
	local used = 100000 - (profiles[2].inventory[name] or 100000)
	if used > 0 then
		reward = math.ceil((used + 5) * m.rawValue * Contracts.CONVOY_MULT)
		check(
			total <= math.ceil(reward * used / (used + 5)) + 1,
			"b does not collect the leaver's part"
		)
		check(
			owed <= math.floor(reward * 5 / (used + 5) * Contracts.CONVOY_PARTIAL) + 1,
			"leaver gets the partial rate"
		)
	end
end
check(reward, "found the ordered material")

join(1)
check(money[1] == owed, "paid on next join")
check(profiles[1].stats.totalEarned == owed, "counts as earned")
check(profiles[1].stats.convoyPending == nil, "cleared")
join(1)
check(money[1] == owed, "paid only once")

profiles[1].stats.convoyPending = 50
profiles[1].stats.convoyPendingUntil = os.time() - 1
join(1)
check(money[1] == owed and profiles[1].stats.convoyPending == nil, "expires after 24 h")
