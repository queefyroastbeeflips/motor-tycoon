-- DataStore failure modes (claude C15), all offline with a fake store: retries, exhausted budget, a corrupt record and
-- schema version skew. The rule under test: a bad store may delay a save, but never hands out or writes default data.
local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end
local saved: { [string]: any } = {}
local failures = 0 -- how many upcoming UpdateAsync calls throw
local calls = 0
local store = {
	UpdateAsync = function(_, k: string, f: any)
		calls += 1
		if failures > 0 then
			failures -= 1
			error("429 request was throttled")
		end
		local result = f(copy(saved[k]))
		if result then
			saved[k] = copy(result)
		end
		return copy(result)
	end,
}
local loadMod = newServer({}, {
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
}, "a")
local D = loadMod("DataService")
local Types = loadMod("Types")
D.storeOverride = store
local realWarn = warn
warn = function() end

local waits: { number } = {}
local realWait = task.wait
task.wait = function(t: any)
	table.insert(waits, t or 0)
	return t
end

local player: any = { UserId = 77, Name = "t" }

-- 1. Transient failures inside the budget: load succeeds on the last allowed try, with backoff waits 1,2,4,8.
D.BACKOFF = { 1, 2, 4, 8 }
failures = 4
calls = 0
local s = D._loadProfile(player)
check(s ~= nil and calls == 5, "load succeeds on the 5th and last try: calls " .. calls)
check(
	table.concat(waits, ",") == "1,2,4,8",
	"backoff waits are 1,2,4,8: " .. table.concat(waits, ",")
)
check(s ~= nil and saved.Player_77.lockJobId == "a", "the lock is taken once it gets through")

-- 2. Budget exhausted on load: nothing handed out, nothing written, exactly BACKOFF+1 tries.
saved = {}
failures = 99
calls = 0
waits = {}
check(D._loadProfile(player) == nil, "budget exhausted: no profile, never default data")
check(calls == 5 and #waits == 4, "stops after 5 tries: calls " .. calls)
check(next(saved) == nil, "an exhausted load writes nothing to the store")

-- 3. Exhausted save keeps the profile dirty and in memory; the next autosave lands it.
failures = 0
saved = {}
local live: any = D._loadProfile(player)
live.data.money = 1234
live.dirty = true
failures = 99
check(not D._saveProfile(player, live, false), "exhausted autosave reports failure")
check(
	live.dirty == true and live.data.money == 1234,
	"failed save leaves the profile dirty and intact"
)
check(saved.Player_77.data.money ~= 1234, "store still holds the old value")
failures = 0
check(D._saveProfile(player, live, false) and live.dirty == false, "next autosave lands it")
check(saved.Player_77.data.money == 1234, "store has the new value")

-- 4. A failed release save is not a lost profile: it stays held (dirty, not released-and-forgotten).
failures = 99
check(not D._saveProfile(player, live, true), "release save fails while the store is down")
check(saved.Player_77.lockJobId == "a", "lock is still ours after the failed release")

-- 5. Corrupt records. An empty data table is filled with defaults; unusable shapes fail closed (nil), never default.
failures = 0
saved = { Player_77 = { data = {}, lockTime = 0 } }
local fromEmpty: any = D._loadProfile(player)
check(
	fromEmpty ~= nil and fromEmpty.data.money ~= nil and fromEmpty.data.plot ~= nil,
	"empty data gets every default field"
)
check(type(fromEmpty.data.plot.placed) == "table", "default plot has a placed list")
saved = { Player_77 = { lockTime = 0 } } -- record with no data field at all
check(D._loadProfile(player) == nil, "record without data: fail closed")
saved = { Player_77 = { data = "garbage", lockTime = 0 } }
check(D._loadProfile(player) == nil, "string data: fail closed")
saved = { Player_77 = { data = { plot = "garbage" }, lockTime = 0 } }
check(D._loadProfile(player) == nil, "plot of the wrong type: fail closed")
check(
	saved.Player_77.data.plot == "garbage",
	"a corrupt record is left for a human, not overwritten"
)

-- 6. Schema version skew.
saved = { Player_77 = { data = { schemaVersion = 1, money = 55 }, lockTime = 0 } }
local old: any = D._loadProfile(player)
check(
	old ~= nil and old.data.money == 55 and old.data.schemaVersion == Types.SCHEMA_VERSION,
	"v1 record upgrades and keeps money"
)
saved = {
	Player_77 = { data = { schemaVersion = Types.SCHEMA_VERSION + 5, money = 66 }, lockTime = 0 },
}
local newer: any = D._loadProfile(player)
check(
	newer ~= nil and newer.data.money == 66,
	"a record from a newer build still loads with its progress"
)
-- GAP (documented in docs/REVIEWS.md C15): migrate() stamps the current version over a newer one, so a rollback
-- build silently downgrades the label. Pinned so a fix (refuse or keep the higher number) must update this line.
check(
	newer ~= nil and newer.data.schemaVersion == Types.SCHEMA_VERSION,
	"GAP pinned: newer version is relabelled down"
)

-- C17 forward check: a v15 record (before daily jobs) upgrades to v16 with defaults and keeps everything it had.
D.BACKOFF = { 1 }
saved = {
	Player_77 = {
		data = {
			schemaVersion = 15,
			money = 4242,
			rarityPity = { A = 3 },
			items = { { id = "x" } },
			bolts = 9,
		},
		lockTime = 0,
	},
}
local v15: any = D._loadProfile(player)
check(
	v15 ~= nil and v15.data.schemaVersion == Types.SCHEMA_VERSION,
	"v15 record is stamped current"
)
check(v15 ~= nil and v15.data.money == 4242 and v15.data.bolts == 9, "v15 money and bolts are kept")
check(
	v15 ~= nil and v15.data.rarityPity.A == 3 and #v15.data.items == 1,
	"v15 pity and items are kept"
)
check(
	v15 ~= nil and type(v15.data.jobs) == "table" and v15.data.jobs.rerolled == false,
	"v16 daily jobs table is filled with defaults"
)
-- G19 (pass screens) and G22 (effects) are client only: no pass or skin progress may be persisted until the server
-- exists. If someone adds such a field to PlayerData they must bump SCHEMA_VERSION and extend this check.
local fresh: any = Types.defaultPlayerData()
check(
	fresh.pass == nil and fresh.skins == nil and fresh.passTier == nil,
	"no pass or skin fields in the save yet"
)
check(Types.SCHEMA_VERSION == 17, "schema is v17; a bump needs a migration test here (C17)")
-- A future field written by a newer build survives a load and save round trip under the current build.
saved =
	{ Player_77 = { data = { schemaVersion = 16, money = 1, pass = { tier = 4 } }, lockTime = 0 } }
local fut: any = D._loadProfile(player)
check(
	fut ~= nil and fut.data.pass ~= nil and fut.data.pass.tier == 4,
	"unknown future field is kept in memory"
)
if fut then
	fut.dirty = true
	D._saveProfile(player, fut, false)
	check(
		saved.Player_77.data.pass ~= nil and saved.Player_77.data.pass.tier == 4,
		"and written back, not dropped"
	)
end

task.wait = realWait
warn = realWarn
