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
	IsDescendantOf = function(_, parent)
		return parent == players
	end,
}
added:Fire(player)
check(DataService.get(player) ~= nil, "initial save loaded")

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
