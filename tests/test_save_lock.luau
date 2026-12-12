-- Two servers sharing one store: only the lock holder may write.
-- Copies like a real DataStore does, so a server cannot change the store just by changing its own table.
local function copy(v)
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end
local saved = {}
local store = {
	UpdateAsync = function(_, k, f)
		local result = f(copy(saved[k]))
		if result then
			saved[k] = copy(result)
		end
		return copy(result)
	end,
}
local function server(jobId)
	local D = newServer({}, {
		DataStoreService = {
			GetDataStore = function()
				return store
			end,
		},
		RunService = {
			IsStudio = function()
				return false
			end,
		},
	}, jobId)("DataService")
	D.storeOverride = store
	return D
end
local A, B = server("a"), server("b")
local player = { UserId = 9, Name = "t" }

local sa = A._loadProfile(player)
check(sa and saved.Player_9.lockJobId == "a", "first server takes the lock")
sa.data.money = 700
check(B._loadProfile(player) == nil, "second server is refused while locked")
check(A._saveProfile(player, sa, false) and saved.Player_9.data.money == 700, "holder can save")

-- An idle session needs a renewal before the stale-lock timeout, even with no changes to save.
check(not A._autosaveDue(sa, sa.lastSavedAt), "fresh clean session does not need a write")
check(A._autosaveDue(sa, sa.lastSavedAt + 240), "idle lock gets renewed")
saved.Player_9.lockTime = os.time() - 240
check(A._saveProfile(player, sa, false), "holder renews the idle lock")
check(os.time() - saved.Player_9.lockTime < 10, "renewal refreshes the stored lock time")
check(B._loadProfile(player) == nil, "another server cannot take the renewed lock")

-- Simulate a change after the transform ran but before the store call returned.
A.storeOverride = {
	UpdateAsync = function(_, k, f)
		local result = store:UpdateAsync(k, f)
		sa.data.money = 710
		sa.dirty = true
		return result
	end,
}
check(A._saveProfile(player, sa, false) and sa.dirty, "a change during a save stays dirty")
A.storeOverride = store

-- A dies; ten minutes later the lock is stale and B may take it.
saved.Player_9.lockTime = os.time() - 601
local sb = B._loadProfile(player)
check(sb and sb.data.money == 700, "stale lock is taken over with the data intact")
sa.data.money = 999999
check(not A._saveProfile(player, sa, false), "old server cannot overwrite")
check(saved.Player_9.data.money == 700 and saved.Player_9.lockJobId == "b", "store untouched")

sb.data.money = 650
check(B._saveProfile(player, sb, true) and saved.Player_9.lockJobId == nil, "release unlocks")
sb.released = true
B._saveProfile(player, sb, false)
check(saved.Player_9.lockJobId == nil, "a late autosave cannot lock it again")

-- A failing store must never hand out a fresh profile.
A.BACKOFF = {}
A.storeOverride = {
	UpdateAsync = function()
		error("down")
	end,
}
check(A._loadProfile(player) == nil, "no default data when the store is down")
