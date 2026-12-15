-- SettingsService handler path (claude C1): the remote handler rate-limits, validates through Settings.clean,
-- saves into data.settings, mirrors Setting_<key> attributes, and "reset" clears. Fires the captured OnServerEvent.
local handler: any = nil
local datas: { [any]: any } = {}
local dirty = 0
local load = newServer({
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function()
			dirty += 1
		end,
	},
	Remotes = {
		get = function()
			return {
				OnServerEvent = {
					Connect = function(_, fn)
						handler = fn
					end,
				},
			}
		end,
	},
	Players = {
		PlayerAdded = { Connect = function() end },
		GetPlayers = function()
			return {}
		end,
	},
}, nil)
local Service = load("SettingsService")
Service.start()
check(handler ~= nil, "start connects the Settings remote")

local attrs: { [string]: any } = {}
local player: any = {
	UserId = 21,
	Name = "S",
	Parent = {},
	SetAttribute = function(_, k: string, v: any)
		attrs[k] = v
	end,
	GetAttribute = function(_, k: string)
		return attrs[k]
	end,
}
datas[player] = { settings = {} }

handler(player, "sfxVolume", 0.42)
check(datas[player].settings.sfxVolume == 0.4, "valid change saved, snapped")
check(attrs.Setting_sfxVolume == 0.4 and dirty == 1, "attribute mirrored and profile marked dirty")

-- Rejections change nothing (the limiter's burst is used by the valid call above; wait for refill is not
-- needed because rejected inputs return false from set directly).
check(Service.set(player, "adminMode", true) == false, "unknown key refused")
check(Service.set(player, "sfxVolume", "loud") == false, "wrong type refused")
check(Service.set(player, "sfxVolume", 0 / 0) == false, "NaN refused")
check(Service.set(player, { 1 }, 1) == false, "table key refused")
check(
	datas[player].settings.adminMode == nil and datas[player].settings.sfxVolume == 0.4,
	"saved settings untouched"
)
check(dirty == 1, "no dirty mark for rejected input")

-- No profile (not loaded yet): refused, no error.
check(Service.set({ UserId = 99 }, "sfxVolume", 0.5) == false, "no profile: refused")

-- Reset clears everything and re-mirrors defaults.
check(Service.set(player, "reset", nil) == true, "reset accepted")
check(next(datas[player].settings) == nil, "reset empties saved settings")
check(
	attrs.Setting_sfxVolume == nil,
	"reset clears the mirrored attribute (client falls back to its default)"
)

-- Flooding the remote: only the burst reaches the service.
local before = dirty
for _ = 1, 50 do
	handler(player, "hints", false)
end
check(
	dirty - before >= 1 and dirty - before <= 12,
	"remote flood is rate limited: " .. (dirty - before)
)
