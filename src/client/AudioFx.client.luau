--!strict
-- AudioFx: client-side sound. Engine loop whose pitch and volume follow the truck's speed, a thud when the truck loses
-- speed suddenly, a click on every GUI button, and a Sound on/off button (saved only for this session).
-- The engine pitch is mirrored to the player attribute "EnginePitch" so a test can read it.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Audio =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Audio"))
local Headlights = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Headlights")
)
local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local muted = false
local playing = 0

local group = Instance.new("SoundGroup")
group.Name = "MotorTycoonSfx"
group.Volume = 1
group.Parent = SoundService
local function isValidSoundId(id: unknown): boolean
	return typeof(id) == "string" and id ~= "" and string.match(id, "%S") ~= nil
end

local function resolveSfxVolume(): number
	if muted or player:GetAttribute("SfxMuted") == true then
		return 0
	end
	local raw = Settings.get(player, "sfxVolume")
	if typeof(raw) ~= "number" or raw ~= raw or raw == math.huge or raw == -math.huge then
		local fallback = Settings.default("sfxVolume", false)
		raw = if typeof(fallback) == "number" then fallback else 0.8
	end
	return math.clamp(raw :: number, 0, 1)
end

-- Sound effects volume from the settings panel (LAUNCH_SPECS L4); the Sound button still mutes everything.
local function applyVolume()
	group.Volume = resolveSfxVolume()
end
player:GetAttributeChangedSignal(Settings.ATTR .. "sfxVolume"):Connect(applyVolume)
player:GetAttributeChangedSignal("SfxMuted"):Connect(applyVolume)
applyVolume()

local function oneShot(id: unknown, volume: number, speed: number)
	if typeof(id) ~= "string" or not isValidSoundId(id) then
		return
	end
	if typeof(volume) ~= "number" or volume <= 0 or typeof(speed) ~= "number" or speed <= 0 then
		return
	end
	if
		muted
		or player:GetAttribute("SfxMuted") == true
		or group.Volume <= 0
		or playing >= Audio.MAX_ONE_SHOTS
	then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = speed
	sound.SoundGroup = group
	sound.Parent = SoundService
	playing += 1
	local freed = false
	local function free()
		if not freed then
			freed = true
			playing = math.max(0, playing - 1)
		end
	end
	sound.Ended:Once(free)
	sound:Play()
	Debris:AddItem(sound, 3)
	task.delay(3, free) -- Ended may never fire for a sound that failed to load
end

-- Engine ---------------------------------------------------------------------------------------------------
local engineId = if Audio.IDS and isValidSoundId(Audio.IDS.engine) then Audio.IDS.engine else ""
local engine = Instance.new("Sound")
engine.Name = "Engine"
engine.SoundId = engineId
engine.Looped = true
engine.Volume = 0
engine.SoundGroup = group
engine.Parent = SoundService

local smoothedSpeed = 0
local lastSpeed = 0
local lastCrash = 0

local function drivenSeat(): VehicleSeat?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") then
		return seat
	end
	return nil
end

RunService.Heartbeat:Connect(function(dt: number)
	local seat = drivenSeat()
	local hasEngineId = Audio.IDS ~= nil and isValidSoundId(Audio.IDS.engine)
	if
		not seat
		or muted
		or player:GetAttribute("SfxMuted") == true
		or group.Volume <= 0
		or not hasEngineId
	then
		if engine.IsPlaying then
			engine:Stop()
		end
		engine.Volume = 0
		smoothedSpeed = 0
		lastSpeed = 0
		return
	end
	if not engine.IsPlaying then
		engine:Play()
	end
	local speed = seat.AssemblyLinearVelocity.Magnitude
	local topSpeed = seat:GetAttribute("TopSpeed")
	local top = if typeof(topSpeed) == "number" and topSpeed > 0 then topSpeed else 60
	smoothedSpeed += (speed - smoothedSpeed) * math.min(dt * Audio.ENGINE.smoothing, 1)
	local t = math.clamp(smoothedSpeed / top, 0, 1)
	local e = Audio.ENGINE
	-- A full bed sounds a little lower (LAUNCH_SPECS L3).
	local truck = seat:FindFirstAncestorOfClass("Model")
	local weight = truck and truck:GetAttribute("CargoWeight")
	local capacity = truck and truck:GetAttribute("CargoCapacity")
	local load = if typeof(weight) == "number" and typeof(capacity) == "number"
		then Headlights.enginePitchFactor(weight, capacity)
		else 1
	engine.PlaybackSpeed = (e.idlePitch + (e.topPitch - e.idlePitch) * t) * load
	engine.Volume = e.idleVolume + (e.topVolume - e.idleVolume) * t
	player:SetAttribute("EnginePitch", engine.PlaybackSpeed)
	-- A sudden big loss of speed is a crash.
	if lastSpeed - speed > Audio.IMPACT_SPEED_DROP and os.clock() - lastCrash > 0.6 then
		lastCrash = os.clock()
		oneShot(Audio.IDS and Audio.IDS.impact, 0.7, 0.8 + math.random() * 0.2)
	end
	lastSpeed = speed
end)

-- UI clicks & cash chimes ------------------------------------------------------------------------------------
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local hooked: { [Instance]: boolean } = {}
local function hook(button: Instance)
	if hooked[button] or not button:IsA("GuiButton") then
		return
	end
	hooked[button] = true
	button.Activated:Connect(function()
		if button:GetAttribute("UiFeedbackCustom") ~= true then
			oneShot(Audio.IDS and Audio.IDS.uiClick, 0.35, 1)
		end
	end)
end
for _, d in playerGui:GetDescendants() do
	hook(d)
end
playerGui.DescendantAdded:Connect(hook)

task.spawn(function()
	local stats = player:WaitForChild("leaderstats", 15)
	local money = stats and stats:WaitForChild("Money", 15)
	if money and money:IsA("IntValue") then
		local prev = money.Value
		money.Changed:Connect(function(now: number)
			if now > prev then
				UiKit.playFeedback("cash")
			end
			prev = now
		end)
	end
end)

-- Mute button ------------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "AudioFx"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Position = UDim2.fromOffset(12, 292)
button.Size = UDim2.fromOffset(110, 44)
button.BackgroundColor3 = Color3.fromRGB(70, 90, 140)
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBold
button.TextSize = 16
button.Text = Strings.t("AUDIO_ON")
button.Parent = gui
-- Short phone screens: move up so this stays clear of the bottom button row (planner Q29).
do
	local camera = workspace.CurrentCamera
	if camera then
		local function layout()
			button.Position = UDim2.fromOffset(12, if camera.ViewportSize.Y < 500 then 152 else 292)
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end
Instance.new("UICorner").Parent = button
player:SetAttribute("SfxMuted", muted)
button.Activated:Connect(function()
	muted = not muted
	button.Text = if muted then Strings.t("AUDIO_OFF") else Strings.t("AUDIO_ON")
	player:SetAttribute("SfxMuted", muted)
	applyVolume()
end)
