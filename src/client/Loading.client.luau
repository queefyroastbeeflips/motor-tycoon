--!strict
-- Loading screen with rotating tips (docs/CONTENT/LOADING_TIPS.lua.md, only tips for features that exist).
-- A cover for the first seconds (map streaming, UI building) with one tip, then it fades. It runs from
-- StarterPlayerScripts, so it does not replace Roblox's own pre-load screen. It can never block play: a hard cap
-- removes it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))
local LoadingLayout = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LoadingLayout")
)

local MIN_SECONDS = 2.5 -- long enough to read one tip
local MAX_SECONDS = 20
local RETRY_MAX_SECONDS = 35 -- absolute cap from startup, including save retries
local TIP_SECONDS = 4

local TIPS = {
	"Tow a whole wreck home and strip it in your Dismantle Bay for 25% more.",
	"Machines next to each other chain. Layout is a skill.",
	"The Mud Crawler keeps more traction in mud.",
	"Rain and storms bring wrecks you can't find on a sunny day.",
	"Check the board by the Contract Board. Rumours pay a little and mean a lot.",
	"Night wrecks drop better loot. Bring a light.",
	"Carry a bundle crate by hand, or load it into the bed. Don't drive over it.",
	"Paint and plates are free to try. Collector Gold is earned.",
	"Fill your Codex for bonuses. Rare finds pay the most.",
	"Convoy orders pay by weight delivered. Bring friends or bring a big truck.",
	"Come back every day. Streaks pay.",
	"Hold the strip prompt on a wreck. The right tool makes cutting faster.",
	"Park close to the Scrap Dealer to sell materials from your truck.",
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
background.BackgroundColor3 = UiTheme.COLOR.PanelBg
background.BorderSizePixel = 0
background.Active = true
UiTheme.markStyled(background)
background.Parent = gui
local topAccent = UiTheme.accentTopBar(background, 4)

local title = Instance.new("TextLabel")
title.Name = "Title"
title.BackgroundTransparency = 1
title.Font = UiTheme.FONT.Display
title.TextScaled = true
title.TextColor3 = UiTheme.COLOR.Amber
title.Text = "MOTOR TYCOON"
UiTheme.markStyled(title)
title.Parent = background
local titleLimit = Instance.new("UITextSizeConstraint")
titleLimit.MaxTextSize = 44
titleLimit.Parent = title

local subtitle = Instance.new("TextLabel")
subtitle.Name = "Subtitle"
subtitle.BackgroundTransparency = 1
subtitle.Font = UiTheme.FONT.Heading
subtitle.TextSize = 18
subtitle.TextColor3 = UiTheme.COLOR.TextSecondary
subtitle.Text = "SALVAGE  •  HAUL  •  BUILD"
UiTheme.markStyled(subtitle)
subtitle.Parent = background

local tip = Instance.new("TextLabel")
tip.Name = "Tip"
tip.BackgroundTransparency = 1
tip.Font = UiTheme.FONT.Body
tip.TextWrapped = true
tip.TextScaled = true
tip.TextColor3 = UiTheme.COLOR.TextPrimary
UiTheme.markStyled(tip)
tip.Parent = background
local tipLimit = Instance.new("UITextSizeConstraint")
tipLimit.MaxTextSize = 22
tipLimit.MinTextSize = 12
tipLimit.Parent = tip

local status = Instance.new("TextLabel")
status.Name = "SaveStatus"
status.BackgroundTransparency = 1
status.Font = UiTheme.FONT.Body
status.TextScaled = true
status.TextColor3 = UiTheme.COLOR.TextMuted
status.TextWrapped = true
status.Text = "Loading your save…"
UiTheme.markStyled(status)
status.Parent = background
local statusLimit = Instance.new("UITextSizeConstraint")
statusLimit.MinTextSize = 12
statusLimit.MaxTextSize = 17
statusLimit.Parent = status

local labels: { [string]: TextLabel } = { title = title, subtitle = subtitle, tip = tip, status = status }
local function layout()
	local height = gui.AbsoluteSize.Y
	if height <= 0 then
		local camera = workspace.CurrentCamera
		height = if camera then camera.ViewportSize.Y else 390
	end
	local rows = LoadingLayout.rows(height)
	for name, label in labels do
		local row = rows[name]
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 0, row.y)
		label.Size = UDim2.new(0.9, 0, 0, row.height)
		label.Visible = row.height > 0
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

-- Start with a concrete first action until the server knows the player's progress.
local tipIndex = math.random(1, #TIPS)
local started = os.clock()
local closed = false

task.spawn(function()
	if player:GetAttribute("NewDriver") ~= false then
		tip.Text = "Hold the prompt on a crate, then sell your scrap at the Scrap Dealer."
		task.wait(TIP_SECONDS)
	end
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
		and player:GetAttribute("SettingsReady") == true
		and workspace:GetAttribute("WestfieldReady") == true
end

while os.clock() - started < RETRY_MAX_SECONDS do
	local state = player:GetAttribute("SaveStatus")
	if state ~= "retrying" and os.clock() - started >= MAX_SECONDS then
		break
	end
	status.Text = if state == "retrying"
		then "Waiting for your save. This can take a moment after a quick rejoin."
		elseif state == "unavailable" then "Couldn't load your save safely."
		elseif state == "ready" then "Getting Westfield ready…"
		else "Loading your save…"
	status.TextColor3 = if state == "unavailable" then Color3.fromRGB(255, 165, 165)
		else Color3.fromRGB(171, 176, 190)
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
TweenService:Create(topAccent, info, { BackgroundTransparency = 1 }):Play()
for _, label in { title, subtitle, tip, status } do
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
end
task.wait(0.7)
gui:Destroy()
