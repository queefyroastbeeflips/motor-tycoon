-- C129: the pass claim path drops junk (NaN, inf, fractions, negatives, tables, long strings) with no error and no
-- state change; a valid claim pays once and a repeat pays nothing.
local data: any = { stats = { passXp = 100000 }, discoveries = {}, unlocks = {} }
local paid, bolts = 0, 0
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "seasonPass"
		end,
	},
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, _, amount)
			paid += amount
			return true
		end,
	},
	Bolts = {
		add = function(_, n)
			bolts += n
		end,
	},
	NotifyService = { send = function() end },
	Remotes = {
		get = function()
			return { OnServerEvent = { Connect = function() end } }
		end,
	},
})
local S = load("SeasonPassService")
local p: any = { UserId = 1, SetAttribute = function() end }
local function snapshot(): number
	local n = 0
	for _ in data.stats do
		n += 1
	end
	for _ in data.discoveries do
		n += 1
	end
	return n * 1000 + paid + bolts
end
local before = snapshot()
local junkLevels: { any } =
	{ 0 / 0, math.huge, -math.huge, -1, 0, 1.5, 9999, "3", {}, true, string.rep("9", 10000) }
local junkTracks: { any } = { 5, {}, "", "gold", string.rep("x", 10000), true }
for _, lvl in junkLevels do
	local ok, res = pcall(S.claim, p, lvl, "free")
	check(ok and res == false, "junk level dropped without error")
end
for _, tr in junkTracks do
	local ok, res = pcall(S.claim, p, 1, tr)
	check(ok and res == false, "junk track dropped without error")
end
check(snapshot() == before, "junk changes no state")
local ok1 = S.claim(p, 1, "free")
local after = snapshot()
check(ok1 == true and after ~= before, "a valid claim goes through")
check(S.claim(p, 1, "free") == false and snapshot() == after, "a repeat claim pays nothing")
check(S.claim(p, 1, "premium") == false, "premium needs the premium flag")
