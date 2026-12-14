--!strict
-- Joyful-moment banner: a big title, a line of text, falling confetti and a rising chime. Skips the confetti when the
-- player asked for reduced motion (GuiService.ReducedMotionEnabled). Display only.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Audio = require(Shared:WaitForChild("Config"):WaitForChild("Audio"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))
local SoundEffects = require(script.Parent:WaitForChild("SoundEffects"))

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
	banner.Size = UDim2.new(0.8, 0, 0, 104)
	UiTheme.stylePanel(
		banner,
		{ accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.06 }
	)
	banner.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(560, 104)
	limit.Parent = banner

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -24, 0, 44)
	title.Position = UDim2.fromOffset(12, 10)
	title.TextScaled = true
	title.Font = UiTheme.FONT.Display
	title.TextColor3 = UiTheme.COLOR.Amber
	title.Text = tostring(info.title)
	UiTheme.markStyled(title)
	local titleCap = Instance.new("UITextSizeConstraint")
	titleCap.MaxTextSize = 28
	titleCap.Parent = title
	title.Parent = banner

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.new(1, -24, 0, 34)
	sub.Position = UDim2.fromOffset(12, 58)
	sub.TextScaled = true
	sub.TextWrapped = true
	sub.Font = UiTheme.FONT.Body
	sub.TextColor3 = UiTheme.COLOR.TextPrimary
	sub.Text = tostring(info.subtitle)
	UiTheme.markStyled(sub)
	local subCap = Instance.new("UITextSizeConstraint")
	subCap.MaxTextSize = 18
	subCap.Parent = sub
	sub.Parent = banner

	SoundEffects.play(Audio.IDS.celebrate, 0.6, 1, 5)
	local reduced = UiKit.reducedMotion()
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
