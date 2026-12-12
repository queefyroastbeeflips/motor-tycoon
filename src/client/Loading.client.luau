--!strict
-- Loading screen with rotating tips (docs/CONTENT/LOADING_TIPS.lua.md, only tips for features that exist).
-- A cover for the first seconds (map streaming, UI building) with one tip, then it fades. It runs from
-- StarterPlayerScripts, so it does not replace Roblox's own pre-load screen. It can never block play: a hard cap
-- removes it.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local MIN_SECONDS = 2.5 -- long enough to read one tip
local MAX_SECONDS = 20 -- never trap a player behind the screen
local TIP_SECONDS = 4

local TIPS = {
	"Tow a whole wreck home and strip it in your Dismantle Bay for 25% more.",
	"Machines next to each other chain. Layout is a skill.",
	"Mud slows every truck. The Mud Crawler laughs at it.",
	"Rain and storms bring wrecks you can't find on a sunny day.",
	"Check the board by the Contract Board. Rumours pay a little and mean a lot.",
	"Night wrecks drop better loot. Bring a light.",
	"Carry a bundle crate by hand, or load it into the bed. Don't drive over it.",
	"Paint and plates are free to try. Collector Gold is earned.",
	"Fill your Codex for bonuses. Rare finds pay the most.",
	"Convoy orders pay by weight delivered. Bring friends or bring a big truck.",
	"Come back every day. Streaks pay.",
	"Hold the strip prompt on a wreck. The right tool makes cutting faster.",
	"Some things only show up when the weather cooperates.",
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.Parent = playerGui

local background = Instance.new("Frame")
background.Size = UDim2.fromScale(1, 1)
background.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
background.BorderSizePixel = 0
background.Active = true
background.Parent = gui

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.4)
title.Size = UDim2.new(0.92, 0, 0, 54)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.TextScaled = true
title.TextColor3 = Color3.fromRGB(255, 205, 60)
title.Text = "MOTOR TYCOON"
title.Parent = background
local titleLimit = Instance.new("UITextSizeConstraint")
titleLimit.MaxTextSize = 44
titleLimit.Parent = title

local subtitle = Instance.new("TextLabel")
subtitle.AnchorPoint = Vector2.new(0.5, 0.5)
subtitle.Position = UDim2.new(0.5, 0, 0.4, 44)
subtitle.Size = UDim2.new(0.9, 0, 0, 24)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.GothamMedium
subtitle.TextSize = 18
subtitle.TextColor3 = Color3.fromRGB(190, 195, 205)
subtitle.Text = "Salvage and Haul"
subtitle.Parent = background

local tip = Instance.new("TextLabel")
tip.AnchorPoint = Vector2.new(0.5, 0.5)
tip.Position = UDim2.fromScale(0.5, 0.62)
tip.Size = UDim2.new(0.8, 0, 0, 56)
tip.BackgroundTransparency = 1
tip.Font = Enum.Font.Gotham
tip.TextWrapped = true
tip.TextScaled = true
tip.TextColor3 = Color3.new(1, 1, 1)
tip.Parent = background
local tipLimit = Instance.new("UITextSizeConstraint")
tipLimit.MaxTextSize = 22
tipLimit.MinTextSize = 12
tipLimit.Parent = tip

local status = Instance.new("TextLabel")
status.AnchorPoint = Vector2.new(0.5, 1)
status.Position = UDim2.new(0.5, 0, 1, -24)
status.Size = UDim2.new(0.9, 0, 0, 44)
status.BackgroundTransparency = 1
status.Font = Enum.Font.GothamMedium
status.TextSize = 16
status.TextColor3 = Color3.fromRGB(150, 155, 165)
status.TextWrapped = true
status.Text = "Loading your save…"
status.Parent = background

-- A random first tip so repeat visits differ, then walk the list.
local tipIndex = math.random(1, #TIPS)
local started = os.clock()
local closed = false

task.spawn(function()
	while not closed do
		tip.Text = TIPS[tipIndex]
		tipIndex = tipIndex % #TIPS + 1
		task.wait(TIP_SECONDS)
	end
end)

local function ready(): boolean
	return game:IsLoaded()
		and player.Character ~= nil
		and player:GetAttribute("SaveStatus") == "ready"
end

while os.clock() - started < MAX_SECONDS do
	local state = player:GetAttribute("SaveStatus")
	status.Text = if state == "retrying"
		then "Waiting for your save. This can take a moment after a quick rejoin."
		elseif state == "unavailable" then "Couldn't load your save safely."
		elseif state == "ready" then "Getting Westfield ready…"
		else "Loading your save…"
	if os.clock() - started >= MIN_SECONDS and ready() then
		break
	end
	task.wait(0.1)
end
closed = true

if UiKit.reducedMotion() then
	gui:Destroy()
	return
end

local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
TweenService:Create(background, info, { BackgroundTransparency = 1 }):Play()
for _, label in { title, subtitle, tip, status } do
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
end
task.wait(0.7)
gui:Destroy()
