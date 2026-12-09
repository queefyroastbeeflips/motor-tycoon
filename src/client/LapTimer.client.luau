--!strict
-- Lap clock (docs/LAUNCH_SPECS.md L10): while the server says a timed run is on (player attributes LapRoute and
-- LapStart, server time), a small clock at the top shows the route and the time running. Display only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LapRun =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LapRun"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LapTimer"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 64)
label.Size = UDim2.fromOffset(260, 40)
label.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
label.BackgroundTransparency = 0.15
label.TextColor3 = Color3.fromRGB(255, 205, 60)
label.Font = Enum.Font.GothamBold
label.TextScaled = true
label.Visible = false
label.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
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
