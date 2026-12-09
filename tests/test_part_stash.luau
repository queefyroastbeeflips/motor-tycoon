-- Stored parts are saved money: whatever happens, none may vanish or appear twice.
local load = newServer({}, nil)
local Stash, Catalog, Types = load("PartStash"), load("PartCatalog"), load("Types")
local defId = next(Catalog.byId)

local function places(data)
	local seen, n = {}, 0
	for _, list in { data.worldParts, data.stash, data.lostFound } do
		for _, entry in list do
			check(not seen[entry], "one part in two places")
			seen[entry] = true
			n += 1
		end
	end
	return n
end

math.randomseed(7)
for run = 1, 200 do
	local data = Types.defaultPlayerData()
	local total, now = 0, 1000
	for step = 1, 300 do
		local pick = math.random(1, 100)
		now += math.random(0, 600)
		if pick <= 45 then
			Stash.track(data, { d = defId, r = 1, c = 1, v = 10 })
			total += 1
		elseif pick <= 70 and #data.worldParts > 0 then
			local entry = data.worldParts[math.random(1, #data.worldParts)]
			check(Stash.untrack(data, entry), "untrack")
			check(not Stash.untrack(data, entry), "cannot untrack twice")
			Stash.add(data, entry, now)
		elseif pick <= 85 then
			local entry = Stash.take(data)
			if entry then
				Stash.track(data, entry)
			end
		elseif pick <= 92 then
			Stash.settle(data, now)
		else
			local count, money = Stash.expire(data, now)
			check(money == count * 5, "expired parts pay half")
			total -= count
		end
		check(places(data) == total, "no part lost or copied")
		check(#data.stash <= Stash.CAP, "stash cap")
	end
end

-- A part whose definition left the catalog stays stored instead of being thrown away.
local data = Types.defaultPlayerData()
Stash.add(data, { d = "gone_part", r = 1, c = 1, v = 5 }, 0)
check(Stash.take(data) == nil and #data.stash == 1, "unknown part kept")

-- An old save gains the new lists without losing anything.
local old = {
	UpdateAsync = function(_, _, f)
		return f({
			data = {
				money = 42,
				inventory = { MixedScrap = 3 },
				plot = { placed = {} },
				schemaVersion = 4,
			},
			lockTime = 0,
		})
	end,
}
local D = newServer({}, { DataStoreService = {
	GetDataStore = function()
		return old
	end,
} })("DataService")
D.storeOverride = old
local s = D._loadProfile({ UserId = 1, Name = "old" })
check(s.data.money == 42 and s.data.inventory.MixedScrap == 3, "old values kept")
check(#s.data.stash == 0 and #s.data.lostFound == 0 and #s.data.worldParts == 0, "new lists added")

-- LAUNCH_SPECS L8: lost-and-found waits for its owner; a part a year old is still there and nothing is sold.
local kept = Types.defaultPlayerData()
for _ = 1, Stash.CAP do
	Stash.add(kept, { d = defId, r = 1, c = 1, v = 10 }, 0)
end
check(
	Stash.add(kept, { d = defId, r = 1, c = 1, v = 10 }, 0) == "lost",
	"a full stash sends it to lost and found"
)
local soldCount, soldMoney = Stash.expire(kept, 365 * 24 * 3600)
check(soldCount == 0 and soldMoney == 0 and #kept.lostFound == 1, "lost and found never auto-sells")
