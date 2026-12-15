-- HornService (claude C42): the remote stays unconnected while no horn sound is configured.
local handlers = 0
local attrs: { [string]: any } = {}
-- Module-name proxy, as the job service test does: Shared.Config.X and Shared.X resolve to the name X.
local function names(): any
	return setmetatable({}, {
		__index = function(_, key)
			if key == "Shared" or key == "Config" then
				return names()
			end
			return key
		end,
	})
end
local rs: any = setmetatable({
	SetAttribute = function(_, k: string, v: any)
		attrs[k] = v
	end,
}, {
	__index = function(_, key)
		if key == "Shared" then
			return names()
		end
		return key
	end,
})
local load = newServer({
	RateLimit = {
		allow = function()
			return true
		end,
	},
	VehicleService = {
		get = function()
			return nil
		end,
	},
	Remotes = {
		get = function()
			return {
				OnServerEvent = {
					Connect = function()
						handlers += 1
					end,
				},
			}
		end,
	},
}, { ReplicatedStorage = rs })
local Audio = load("Audio")
local S = load("HornService")
Audio.IDS.horn = ""
S.start()
check(handlers == 0 and attrs.HornActive == nil, "no horn sound: remote not connected, flag unset")
Audio.IDS.horn = "rbxassetid://1"
S.start()
check(handlers == 1 and attrs.HornActive == true, "horn sound set: remote connected once, flag on")
