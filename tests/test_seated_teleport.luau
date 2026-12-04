-- Neither yard teleport may drag a seated player's truck along.
local moved = 0
local seat = {}
local humanoid = { SeatPart = seat }
local function character()
	return {
		FindFirstChildOfClass = function()
			return humanoid
		end,
		PivotTo = function()
			moved += 1
		end,
	}
end
local visitor = { UserId = 1, Name = "a", DisplayName = "a", Character = character() }
local host = { UserId = 2, Name = "b", DisplayName = "b" }
Vector3.new = function()
	return setmetatable({}, {
		__add = function(a)
			return a
		end,
	})
end
CFrame = {
	new = function()
		return {}
	end,
}
local load = newServer({
	DataService = {
		get = function()
			return { unlocks = {} }
		end,
	},
	NotifyService = { send = function() end },
	PlotService = {
		get = function()
			return { origin = Vector3.new(), cells = 12 }
		end,
	},
	RateLimit = { connectPrompt = function() end },
}, {
	Players = {
		GetPlayers = function()
			return { visitor, host }
		end,
		PlayerRemoving = signal(),
	},
})
local Visit = load("VisitService")
local ok, message = Visit.visit(visitor)
check(not ok and message == "Get out of your seat first." and moved == 0, "seated: no visit")
humanoid.SeatPart = nil
check(Visit.visit(visitor), "on foot, straight away, the visit works")
check(moved == 1, "moved once")
