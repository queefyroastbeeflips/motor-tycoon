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
