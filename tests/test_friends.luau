local flagOn = false
local added, removing, list = signal(), signal(), {}
local load = newServer({
	Flags = {
		enabled = function()
			return flagOn
		end,
	},
	NotifyService = { send = function() end },
}, {
	Players = {
		PlayerAdded = added,
		PlayerRemoving = removing,
		GetPlayers = function()
			return list
		end,
	},
})
local Friends = load("FriendsService")
Friends.start()
local function join(id)
	local p = {
		UserId = id,
		Parent = true,
		IsFriendsWith = function()
			return true
		end,
	}
	table.insert(list, p)
	added:Fire(p)
	for _, s in spawned do
		s[1]()
	end
	table.clear(spawned)
	return p
end
local function near(x, y)
	return math.abs(x - y) < 1e-9
end
local me = join(1)
check(Friends.multiplier(me) == 1, "alone")
local two = join(2)
check(Friends.multiplier(me) == 1, "switched off by default")
flagOn = true
check(near(Friends.multiplier(me), 1.05) and near(Friends.multiplier(two), 1.05), "both get 5%")
join(3)
check(near(Friends.multiplier(me), 1.10), "10%")
join(4)
join(5)
check(near(Friends.multiplier(me), 1.15), "capped at 15%")
for i = 5, 2, -1 do
	removing:Fire(list[i])
	table.remove(list, i)
end
check(Friends.multiplier(me) == 1, "leaving removes it")
