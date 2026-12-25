--!strict
-- AudioFx: client-side sound. Engine loop whose pitch and volume follow the truck's speed, a thud when the truck loses
-- speed suddenly, a click on every GUI button, and a Sound on/off button (saved only for this session).
-- The engine pitch is mirrored to the player attribute "EnginePitch" so a test can read it.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Audio = require(Shared:WaitForChild("Config"):WaitForChild("Audio"))
local Headlights = require(Shared:WaitForChild("Config"):WaitForChild("Headlights"))
local Settings = require(Shared:WaitForChild("Config"):WaitForChild("Settings"))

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

local CUE_MIN_GAP = 0.25
local cuePlayedAt: { [string]: number } = {}
local CLICK_MIN_GAP = 0.06
local lastClickAt = 0

local function playCue(cueName: string)
	local now = os.clock()
	local prevAt = cuePlayedAt[cueName]
	if prevAt and (now - prevAt) < CUE_MIN_GAP then
		return
	end
	local sounds = Audio.UI_SOUNDS :: { [string]: any }?
	local spec = if typeof(sounds) == "table" then sounds[cueName] else nil
	if typeof(spec) ~= "table" then
		return
	end
	cuePlayedAt[cueName] = now
	local volume = if typeof(spec.volume) == "number" then spec.volume else 0.5
	local pitch = if typeof(spec.pitch) == "number" then spec.pitch else 1.0
	oneShot(spec.id, volume, pitch)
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
			local now = os.clock()
			if now - lastClickAt >= CLICK_MIN_GAP then
				lastClickAt = now
				oneShot(Audio.IDS and Audio.IDS.uiClick, 0.35, 1)
			end
		end
	end)
	local conn: RBXScriptConnection
	conn = button.AncestryChanged:Connect(function(_, parent)
		if not parent then
			hooked[button] = nil
			conn:Disconnect()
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

-- Gameplay feedback cues (G52): purchase, levelUp, towHooked -----------------------------------------------
local function isPurchaseNotify(text: string): boolean
	local lower = string.lower(text)
	if Audio.classifyNotify(text) == "error" or Audio.classifyNotify(text) == "cash" then
		return false
	end
	if
		string.find(lower, "not unlocked", 1, true) ~= nil
		or string.find(lower, "bought your", 1, true) ~= nil
		or string.find(lower, "purchase failed", 1, true) ~= nil
	then
		return false
	end
	return string.find(lower, "purchased", 1, true) ~= nil
		or string.find(lower, "bought", 1, true) ~= nil
		or string.find(lower, "unlocked", 1, true) ~= nil
end

Remotes.get("Notify").OnClientEvent:Connect(function(text: unknown)
	if typeof(text) == "string" and isPurchaseNotify(text) then
		playCue("purchase")
	end
end)

local rawTier = player:GetAttribute("Tier")
local lastTier: number? = if typeof(rawTier) == "number" then rawTier else nil
player:GetAttributeChangedSignal("Tier"):Connect(function()
	local nextTier = player:GetAttribute("Tier")
	if typeof(nextTier) ~= "number" then
		return
	end
	if lastTier == nil then
		lastTier = nextTier
		return
	end
	if nextTier > lastTier then
		playCue("levelUp")
	end
	lastTier = nextTier
end)

-- C121: Season 1 feedback. Skill rank up and pass level up play the existing level-up cue; a quest step plays the
-- success cue. One shared gap so a burst of changes is a single sound. Values seen at join are ignored. Cues are silent
-- until their sound ids are filled in (Audio.UI_SOUNDS), and the one-shot path already honours mute and volume.
local s1Last: { [string]: any } = {}
local s1PlayedAt = 0
local S1_GAP = 1.5
player.AttributeChanged:Connect(function(name: string)
	local cue: string? = nil
	if name == "PassLevel" or string.sub(name, 1, 10) == "SkillRank_" then
		cue = "levelUp"
	elseif name == "QuestLog" then
		cue = "success"
	end
	if not cue then
		return
	end
	local value = player:GetAttribute(name)
	local before = s1Last[name]
	s1Last[name] = value
	if before == nil then
		return
	end
	local grew = if typeof(value) == "number" and typeof(before) == "number"
		then value > before
		else value ~= before
	if cue == "success" and typeof(value) == "string" and #value <= #(before :: string) then
		grew = false -- a quest finishing or clearing shrinks the log; only a new step or quest sounds
	end
	if grew and os.clock() - s1PlayedAt >= S1_GAP then
		s1PlayedAt = os.clock()
		playCue(cue)
	end
end)

local winchActive = false
Remotes.get("WinchState").OnClientEvent:Connect(function(state: unknown)
	local isActive = typeof(state) == "table" and (state :: any).active == true
	if isActive and not winchActive then
		playCue("towHooked")
	end
	winchActive = isActive
end)

local watchedVehicles: { [Model]: boolean } = {}
local function watchVehicle(model: Instance)
	if not model:IsA("Model") or watchedVehicles[model] then
		return
	end
	if
		model:GetAttribute("OwnerUserId") ~= player.UserId
		or model:GetAttribute("VehicleType") == nil
	then
		return
	end
	watchedVehicles[model] = true
	local initLoad = model:GetAttribute("TowLoad")
	local wasTowHooked = typeof(initLoad) == "number" and initLoad > 0
	local prevHitched: boolean? = if typeof(model:GetAttribute("TrailerHitched")) == "boolean"
		then model:GetAttribute("TrailerHitched") :: boolean
		else nil

	local towConn = model:GetAttributeChangedSignal("TowLoad"):Connect(function()
		local load = model:GetAttribute("TowLoad")
		local hookedNow = typeof(load) == "number" and load > 0
		if hookedNow and not wasTowHooked then
			playCue("towHooked")
		end
		wasTowHooked = hookedNow
	end)

	local hitchConn = model:GetAttributeChangedSignal("TrailerHitched"):Connect(function()
		local hitchedNow = model:GetAttribute("TrailerHitched")
		if typeof(hitchedNow) ~= "boolean" then
			return
		end
		if hitchedNow and prevHitched == false then
			playCue("towHooked")
		end
		prevHitched = hitchedNow
	end)

	local ancestryConn: RBXScriptConnection
	ancestryConn = model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			watchedVehicles[model] = nil
			towConn:Disconnect()
			hitchConn:Disconnect()
			ancestryConn:Disconnect()
		end
	end)
end

for _, child in workspace:GetChildren() do
	watchVehicle(child)
end
workspace.ChildAdded:Connect(watchVehicle)

-- G58: Storm weekend / dust-storm wind cue hook (triggers on storm onset, rate-limited).
local windPlayedAt = 0
local WIND_COOLDOWN = 15
local wasStormActive = false
local function checkStormWind()
	local weather = workspace:GetAttribute("Weather")
	local dust = workspace:GetAttribute("DustStorm")
	local dustOn = dust == true or (typeof(dust) == "number" and dust > 0)
	local active = weather == "Storm" or dustOn
	if active and not wasStormActive and os.clock() - windPlayedAt >= WIND_COOLDOWN then
		windPlayedAt = os.clock()
		playCue("stormWind")
	end
	wasStormActive = active
end
workspace:GetAttributeChangedSignal("Weather"):Connect(checkStormWind)
workspace:GetAttributeChangedSignal("DustStorm"):Connect(checkStormWind)
checkStormWind()

-- Mute button ------------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "AudioFx"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "SoundButton"
button.Position = UDim2.fromOffset(12, 292)
button.Size = UDim2.fromOffset(110, 44)
button.BackgroundColor3 = UiKit.PALETTE.BLUE
button.TextColor3 = UiKit.PALETTE.TEXT
button.Font = UiKit.FONTS.BOLD
button.TextTruncate = Enum.TextTruncate.AtEnd
button.TextSize = math.clamp(UiKit.fontSize(16), UiKit.MIN_BODY_TEXT, 22)
button.Text = Strings.t("AUDIO_ON")
button.Parent = gui
local buttonStroke = Instance.new("UIStroke")
buttonStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
buttonStroke.Thickness = 1.5
buttonStroke.Transparency = 0.25
buttonStroke.Color = UiKit.PALETTE.GOLD
buttonStroke.Parent = button
local function applyButtonPalette()
	local pal = UiKit.PALETTE
	button.BackgroundColor3 = pal.BLUE
	button.TextColor3 = pal.TEXT
	buttonStroke.Color = pal.GOLD
end
applyButtonPalette()
UiKit.onPaletteChanged(applyButtonPalette)
-- Short phone screens: move up so this stays clear of the bottom button row (planner Q29).
local function layoutSoundButton()
	local camera = workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	button.Size =
		UDim2.fromOffset(math.clamp(math.floor(110 * (0.7 + 0.3 * scale) + 0.5), 110, 126), 44)
	button.TextSize = math.clamp(UiKit.fontSize(16), UiKit.MIN_BODY_TEXT, 22)
	button.Position = UDim2.fromOffset(12, if short then 152 else 292)
end
do
	local camConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if camera then
			camConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutSoundButton)
		end
		layoutSoundButton()
	end
	bindCamera(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(workspace.CurrentCamera)
	end)
end
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(layoutSoundButton)
Instance.new("UICorner").Parent = button
UiKit.wireFeedback(button, "click")
UiKit.enforce(gui)
player:SetAttribute("SfxMuted", muted)
button.Activated:Connect(function()
	muted = not muted
	button.Text = if muted then Strings.t("AUDIO_OFF") else Strings.t("AUDIO_ON")
	player:SetAttribute("SfxMuted", muted)
	applyVolume()
end)
