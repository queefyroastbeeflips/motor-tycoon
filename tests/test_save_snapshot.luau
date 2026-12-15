local stored
local store = {
	UpdateAsync = function(_, _, f)
		local result = f(stored)
		if result then
			stored = result
		end
		return result
	end,
}
local load = newServer({
	Types = {
		defaultPlayerData = function()
			return {}
		end,
		SCHEMA_VERSION = 4,
	},
}, {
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
})
local DataService = load("DataService")
local player = { UserId = 5, Name = "t" }
local session = { data = { inventory = { SteelSheet = 2 } }, dirty = true, released = false }
local held = { SteelSheet = 3, CopperBundle = 1 }
DataService.onSnapshot(function()
	return held
end)
DataService.onSnapshot(function()
	error("a broken provider must not stop the save")
end)

check(DataService._saveProfile(player, session, false), "autosave ok")
check(
	stored.data.inventory.SteelSheet == 5 and stored.data.inventory.CopperBundle == 1,
	"autosave includes held goods"
)
check(
	session.data.inventory.SteelSheet == 2 and session.data.inventory.CopperBundle == nil,
	"live profile untouched"
)
check(DataService._saveProfile(player, session, false), "second autosave ok")
check(stored.data.inventory.SteelSheet == 5, "no doubling on repeat saves")

held = {}
check(
	DataService._saveProfile(player, session, false) and stored.data.inventory.SteelSheet == 2,
	"nothing held, plain save"
)
held = { SteelSheet = 3 }
session.data.inventory.SteelSheet = 5 -- what the before-release hooks do
check(DataService._saveProfile(player, session, true), "release ok")
check(stored.data.inventory.SteelSheet == 5, "release save never adds held goods twice")
check(stored.lockJobId == nil, "lock released")

-- Forced leave through the real join/leave path: progress lands once, an outage keeps it, a rejoin never doubles it.
do
	local function deepCopy(v: any): any
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, x in v do
			out[k] = deepCopy(x)
		end
		return out
	end

	local records: { [string]: any } = {}
	local down = false
	local store = {
		UpdateAsync = function(_, k, f)
			if down then
				error("store down")
			end
			local result = f(deepCopy(records[k]))
			if result then
				records[k] = deepCopy(result)
			end
			return result
		end,
	}
	local added, removing
	local loadData = newServer({}, {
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
		Players = {
			PlayerAdded = {
				Connect = function(_, f)
					added = f
				end,
			},
			PlayerRemoving = {
				Connect = function(_, f)
					removing = f
				end,
			},
			GetPlayers = function()
				return {}
			end,
		},
	})
	local DataService = loadData("DataService")
	local cargoInTruck = 6
	DataService.onBeforeRelease(function(p)
		local d = DataService.get(p)
		if d and cargoInTruck > 0 then
			d.inventory.SteelSheet = (d.inventory.SteelSheet or 0) + cargoInTruck
			cargoInTruck = 0
		end
	end)
	DataService.start()
	local function player(id: number): any
		return {
			UserId = id,
			Name = "p" .. id,
			IsDescendantOf = function()
				return true
			end,
			Kick = function() end,
		}
	end

	-- Leave with a healthy store: hooks run first, the save lands once, a second leave event is ignored.
	local p1 = player(11)
	added(p1)
	local d = DataService.get(p1)
	check(d ~= nil and d.money == 100, "joined with a fresh profile")
	d.money = 450
	DataService.markDirty(p1)
	removing(p1)
	check(records.Player_11.data.money == 450, "forced leave saved the money")
	check(records.Player_11.data.inventory.SteelSheet == 6, "truck cargo came home exactly once")
	check(records.Player_11.lockJobId == nil, "lock released on leave")
	removing(p1)
	check(records.Player_11.data.inventory.SteelSheet == 6, "a second leave event adds nothing")
	check(DataService.get(p1) == nil, "session gone after leave")
	local p1b = player(11)
	added(p1b)
	check(
		DataService.get(p1b).money == 450 and DataService.get(p1b).inventory.SteelSheet == 6,
		"rejoin sees the same progress"
	)
	check(
		DataService.saveNow(p1b) and records.Player_11.data.inventory.SteelSheet == 6,
		"autosave after rejoin never doubles"
	)

	-- Leave while the store is down: nothing is lost, and a rejoin on the same server gets the newer copy.
	local p2 = player(12)
	added(p2)
	local d2 = DataService.get(p2)
	d2.money = 777
	DataService.markDirty(p2)
	down = true
	removing(p2)
	check(records.Player_12.data.money == 100, "store untouched during the outage")
	down = false
	local p2b = player(12)
	added(p2b)
	local d2b = DataService.get(p2b)
	check(d2b ~= nil and d2b.money == 777, "rejoin keeps the progress the outage could not save")
	check(records.Player_12.data.money == 777, "held profile written once the store is back")

	-- A server that lost the lock never writes, and a late autosave after leaving cannot overwrite the release.
	local p3 = player(13)
	added(p3)
	DataService.get(p3).money = 5
	DataService.markDirty(p3)
	records.Player_13.lockJobId = "other-server"
	check(DataService.saveNow(p3) == false, "lost lock: autosave refuses")
	check(records.Player_13.data.money == 100, "lost lock: the other server's data is untouched")
end
