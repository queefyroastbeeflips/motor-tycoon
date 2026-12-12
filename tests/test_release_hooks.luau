-- A same-server rejoin and shutdown can overlap a disconnect while a release hook yields.
local added, removing = signal(), signal()
local players = {
	PlayerAdded = added,
	PlayerRemoving = removing,
	GetPlayers = function()
		return {}
	end,
}
local store = {}
local releaseWrites = 0
local dataStore = {
	UpdateAsync = function(_, key, transform)
		local result = transform(store[key])
		if result then
			store[key] = result
			if result.lockJobId == nil then
				releaseWrites += 1
			end
		end
	end,
}
local load = newServer({ Flags = {
	enabled = function()
		return false
	end,
} }, {
	Players = players,
	RunService = {
		IsStudio = function()
			return false
		end,
	},
}, "release-test")
local DataService = load("DataService")
DataService.storeOverride = dataStore
DataService.start()

local player = {
	UserId = 31,
	Parent = players,
	SetAttribute = function(self, key, value)
		self[key] = value
	end,
	Kick = function(self)
		self.kicked = true
	end,
	IsDescendantOf = function(_, parent)
		return parent == players
	end,
}
added:Fire(player)
check(DataService.get(player) ~= nil, "initial save loaded")
check(player.SaveStatus == "ready", "the client is told when the save is ready")

local hooks = 0
DataService.onBeforeRelease(function(who)
	hooks += 1
	coroutine.yield()
	DataService.get(who).money = 430
end)

local leaving = coroutine.create(function()
	removing:Fire(player)
end)
check(coroutine.resume(leaving) and hooks == 1, "release waits inside the cleanup hook")
removing:Fire(player)
check(hooks == 1, "a second release signal cannot repeat cleanup")
check(DataService._loadProfile(player) == nil, "same-server load waits during cleanup")
check(coroutine.resume(leaving) and coroutine.status(leaving) == "dead", "release completes")
check(releaseWrites == 1 and DataService.get(player) == nil, "saved once and retired the session")
local rejoined = DataService._loadProfile(player)
check(rejoined and rejoined.data.money == 430, "fast rejoin gets the final state")

added:Fire(player)
store.Player_31.lockJobId = "another-server"
check(not DataService.saveNow(player), "another server's save cannot be overwritten")
check(
	player.SaveStatus == "unavailable" and player.kicked,
	"loss of the save lock ends the session"
)
check(DataService.get(player) == nil, "gameplay cannot use a profile after losing the lock")
