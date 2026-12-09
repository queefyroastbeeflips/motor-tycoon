--!strict
-- Combo and FULL LOAD stamp (docs/LAUNCH_SPECS.md L1 and L2). Display only: nothing here pays or saves anything.
-- Combo: every strip step within COMBO_WINDOW seconds of the last one adds 1; "Combo x2" shows from 2 up and pops,
-- with the colour climbing white -> yellow (x5) -> orange (x8) -> gold (x10). Idle COMBO_WINDOW seconds and it fades.
-- FULL LOAD: the server pays the bonus and sets the player attribute FullLoadAt; this draws the rubber stamp.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
)

local ComboConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Combo"))

local COMBO_WINDOW = ComboConfig.WINDOW
local COMBO_CAP = ComboConfig.CAP

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "Combo"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = playerGui

local combo = Instance.new("TextLabel")
combo.Name = "ComboLabel"
combo.AnchorPoint = Vector2.new(0.5, 1)
combo.Position = UDim2.fromScale(0.5, 0.62) -- above the step label and the context prompt
combo.Size = UDim2.fromOffset(220, 48)
combo.BackgroundTransparency = 1
combo.Font = Enum.Font.GothamBlack
combo.TextScaled = true
combo.TextColor3 = Color3.new(1, 1, 1)
combo.TextStrokeTransparency = 0.3
combo.Visible = false
combo.Parent = gui
local comboScale = Instance.new("UIScale")
comboScale.Parent = combo

local stamp = Instance.new("TextLabel")
stamp.Name = "FullLoadStamp"
stamp.AnchorPoint = Vector2.new(0.5, 0.5)
stamp.Position = UDim2.fromScale(0.5, 0.4)
stamp.Size = UDim2.fromOffset(300, 70)
stamp.BackgroundTransparency = 1
stamp.Font = Enum.Font.GothamBlack
stamp.Text = "FULL LOAD!"
stamp.TextScaled = true
stamp.TextColor3 = Color3.fromRGB(220, 40, 40)
stamp.TextStrokeColor3 = Color3.fromRGB(255, 255, 255)
stamp.TextStrokeTransparency = 0.2
stamp.Rotation = -8
stamp.Visible = false
stamp.Parent = gui
local stampScale = Instance.new("UIScale")
stampScale.Parent = stamp
local stampBorder = Instance.new("UIStroke")
stampBorder.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stampBorder.Color = Color3.fromRGB(220, 40, 40)
stampBorder.Thickness = 4
stampBorder.Parent = stamp

local function colourFor(n: number): Color3
	if n >= 10 then
		return Color3.fromRGB(255, 205, 60)
	elseif n >= 8 then
		return Color3.fromRGB(255, 140, 40)
	elseif n >= 5 then
		return Color3.fromRGB(255, 230, 90)
	end
	return Color3.new(1, 1, 1)
end

local count = 0
local lastStep = 0
local announcedTen = false
local fadeToken = 0

local function pop(scale: UIScale, from: number, seconds: number)
	if Settings.get(player, "reducedMotion") == true then
		scale.Scale = 1
		return
	end
	scale.Scale = from
	TweenService
		:Create(scale, TweenInfo.new(seconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		})
		:Play()
end

local function onStep()
	local now = os.clock()
	count = if now - lastStep <= COMBO_WINDOW then count + 1 else 1
	lastStep = now
	if count < 2 then
		return
	end
	local shown = math.min(count, COMBO_CAP)
	combo.Text = string.format("Combo x%d", shown)
	combo.TextColor3 = colourFor(shown)
	combo.TextTransparency = 0
	combo.TextStrokeTransparency = 0.3
	combo.Visible = true
	pop(comboScale, 1.3, 0.15)
	if shown >= COMBO_CAP and not announcedTen then
		announcedTen = true
		combo.Text = "Combo x10! Scrap machine!"
	end
	fadeToken += 1
	local token = fadeToken
	task.delay(COMBO_WINDOW, function()
		if token ~= fadeToken then
			return
		end
		local fade = TweenInfo.new(0.5)
		TweenService:Create(combo, fade, { TextTransparency = 1, TextStrokeTransparency = 1 })
			:Play()
		task.delay(0.5, function()
			if token == fadeToken then
				combo.Visible = false
				count = 0
			end
		end)
	end)
end

Remotes.get("DismantleStep").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) == "table" then
		onStep()
	end
end)

local stampToken = 0
player:GetAttributeChangedSignal("FullLoadAt"):Connect(function()
	stampToken += 1
	local token = stampToken
	stamp.TextTransparency = 0
	stamp.TextStrokeTransparency = 0.2
	stampBorder.Transparency = 0
	stamp.Visible = true
	pop(stampScale, 2, 0.12)
	task.delay(1.6, function()
		if token ~= stampToken then
			return
		end
		local fade = TweenInfo.new(0.4)
		TweenService:Create(stamp, fade, { TextTransparency = 1, TextStrokeTransparency = 1 })
			:Play()
		TweenService:Create(stampBorder, fade, { Transparency = 1 }):Play()
		task.delay(0.4, function()
			if token == stampToken then
				stamp.Visible = false
			end
		end)
	end)
end)
