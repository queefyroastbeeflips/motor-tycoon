--!strict
-- Lap clock (docs/LAUNCH_SPECS.md L10): while the server says a timed run is on (player attributes LapRoute and
-- LapStart, server time), a small clock at the top shows the route and the time running. Display only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LapRun =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("LapRun"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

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
label.BackgroundColor3 = UiKit.PALETTE.INK
label.BackgroundTransparency = 0.15
label.TextColor3 = UiKit.PALETTE.GOLD
label.Font = UiKit.FONTS.BOLD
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
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MaxTextSize = 18
textLimit.MinTextSize = 11
textLimit.Parent = label

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.GOLD
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

do
	local sizeConn: RBXScriptConnection? = nil
	local function layoutTimer()
		local camera = Workspace.CurrentCamera
		local compact = camera ~= nil and camera.ViewportSize.X < 1100
		label.Position = UDim2.new(0.5, 0, 0, if compact then 104 else 64)
		label.Size = UDim2.fromOffset(if compact then 220 else 260, 36)
	end
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutTimer)
		end
		layoutTimer()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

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
