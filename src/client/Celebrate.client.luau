--!strict
-- Joyful-moment banner: a big title, a line of text, falling confetti and a rising chime. Skips the confetti when the
-- player asked for reduced motion (GuiService.ReducedMotionEnabled). Display only.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Audio = require(Shared:WaitForChild("Config"):WaitForChild("Audio"))
local Settings = require(Shared:WaitForChild("Config"):WaitForChild("Settings"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "Celebrate"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local COLORS = {
	Color3.fromRGB(255, 205, 60),
	Color3.fromRGB(90, 200, 120),
	Color3.fromRGB(90, 160, 255),
	Color3.fromRGB(255, 110, 110),
	Color3.fromRGB(200, 120, 255),
}

local function reducedMotion(): boolean
	if Settings.get(player, "reducedMotion") == true then
		return true
	end
	local ok, value = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and value == true
end

local function chime()
	local sfxVolume = Settings.get(player, "sfxVolume") :: number
	if player:GetAttribute("SfxMuted") == true or sfxVolume <= 0 or Audio.IDS.celebrate == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = Audio.IDS.celebrate
	sound.Volume = 0.6 * sfxVolume
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 5)
end

local function confetti()
	for i = 1, 40 do
		local piece = Instance.new("Frame")
		piece.Size = UDim2.fromOffset(8, 12)
		piece.BackgroundColor3 = COLORS[(i % #COLORS) + 1]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 180)
		piece.Position = UDim2.new(math.random(), 0, 0, -20)
		piece.Parent = gui
		local fall = TweenService:Create(
			piece,
			TweenInfo.new(1.6 + math.random() * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				Position = UDim2.new(piece.Position.X.Scale, math.random(-60, 60), 1, 20),
				Rotation = piece.Rotation + math.random(180, 540),
			}
		)
		fall:Play()
		Debris:AddItem(piece, 3.2)
	end
end

Remotes.get("Celebrate").OnClientEvent:Connect(function(info: any)
	if typeof(info) ~= "table" then
		return
	end
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, -140)
	banner.Size = UDim2.new(0.8, 0, 0, 100)
	banner.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
	banner.BackgroundTransparency = 0.1
	banner.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(560, 100)
	limit.Parent = banner
	Instance.new("UICorner").Parent = banner

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -20, 0, 48)
	title.Position = UDim2.fromOffset(10, 6)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = Color3.fromRGB(255, 220, 90)
	title.Text = tostring(info.title)
	title.Parent = banner

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.new(1, -20, 0, 36)
	sub.Position = UDim2.fromOffset(10, 56)
	sub.TextScaled = true
	sub.TextWrapped = true
	sub.Font = Enum.Font.Gotham
	sub.TextColor3 = Color3.new(1, 1, 1)
	sub.Text = tostring(info.subtitle)
	sub.Parent = banner

	chime()
	local reduced = reducedMotion()
	if reduced then
		banner.Position = UDim2.new(0.5, 0, 0, 170)
	else
		TweenService:Create(
			banner,
			TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, 0, 170) }
		):Play()
		confetti()
	end
	task.delay(4.5, function()
		banner:Destroy()
	end)
end)
