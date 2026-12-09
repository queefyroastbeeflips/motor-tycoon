--!strict
-- HornService (docs/LAUNCH_SPECS.md L3): remote Horn (no payload) from the driver plays the horn at their truck for
-- everyone within Audio.HORN_RANGE studs. RateLimit 1 per 0.6 s (rate 1.6, burst 1). Silent and the remote ignored
-- while Config/Audio IDS.horn is "" (no approved horn sound yet: PARKER, paste one there and it works).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Config.Audio)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local VehicleService = require(script.Parent.VehicleService)

local HornService = {}

local function isDriver(player: Player, model: Model): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil and seat:IsA("VehicleSeat") and seat:IsDescendantOf(model)
end

function HornService.start()
	local id = Audio.IDS.horn
	if id == nil or id == "" then
		return
	end
	ReplicatedStorage:SetAttribute("HornActive", true)
	Remotes.get("Horn").OnServerEvent:Connect(function(player: Player)
		if not RateLimit.allow(player, "Horn") then
			return
		end
		local vehicle = VehicleService.get(player)
		local body = vehicle and vehicle.model.PrimaryPart
		if not vehicle or not body or not isDriver(player, vehicle.model) then
			return
		end
		local sound = body:FindFirstChild("Horn")
		if not sound then
			local s = Instance.new("Sound")
			s.Name = "Horn"
			s.SoundId = id
			s.Volume = Audio.HORN_VOLUME
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.RollOffMaxDistance = Audio.HORN_RANGE
			s.Parent = body
			sound = s
		end
		if sound and sound:IsA("Sound") then
			sound.TimePosition = 0
			sound:Play()
		end
	end)
end

return HornService
