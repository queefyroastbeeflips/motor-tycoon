--!strict
-- Lap clock (docs/LAUNCH_SPECS.md L10): while the server says a timed run is on (player attributes LapRoute and
-- LapStart, server time), a small clock at the top shows the route and the time running. Display only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LapRun =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LapRun"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LapTimer"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 64)
label.Size = UDim2.fromOffset(276, 42)
label.BackgroundColor3 = UiTheme.COLOR.PanelBg
label.BackgroundTransparency = 0.06
label.TextColor3 = UiTheme.COLOR.Amber
label.Font = UiTheme.FONT.Display
label.TextScaled = true
label.Visible = false
UiTheme.markStyled(label)
UiTheme.corner(label, 12)
UiTheme.stroke(label, UiTheme.COLOR.Amber, 1.3, 0.38)
label.Parent = gui
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 20
limit.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 12)
pad.PaddingRight = UDim.new(0, 12)
pad.Parent = label

RunService.RenderStepped:Connect(function()
	local start = player:GetAttribute("LapStart")
	local route = player:GetAttribute("LapRoute")
	if typeof(start) ~= "number" or typeof(route) ~= "string" then
		label.Visible = false
		return
	end
	label.Visible = true
	label.Text = string.format(
		"%s  %s",
		route,
		LapRun.format(math.max(0, Workspace:GetServerTimeNow() - start))
	)
end)
