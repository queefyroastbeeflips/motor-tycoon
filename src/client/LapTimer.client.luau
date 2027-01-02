--!strict
-- Lap clock (docs/LAUNCH_SPECS.md L10): while the server says a timed run is on (player attributes LapRoute and
-- LapStart, server time), a small clock at the top shows the route and the time running. Display only.
local GuiService = game:GetService("GuiService")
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
label.Name = "LapTimerLabel"
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 64)
label.Size = UDim2.fromOffset(260, 36)
label.BackgroundColor3 = UiKit.PALETTE.INK
label.BackgroundTransparency = 0.15
label.TextColor3 = UiKit.PALETTE.GOLD
label.Font = UiKit.FONTS.BOLD
label.TextScaled = true
label.TextWrapped = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Active = false
label.Selectable = false
label.Visible = false
label.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label
local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = UiKit.PALETTE.GOLD
stroke.Thickness = 1
stroke.Transparency = 0.45
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 2)
pad.PaddingBottom = UDim.new(0, 2)
pad.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.Parent = label

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.GOLD
	stroke.Color = pal.GOLD
end

UiKit.onPaletteChanged(applyPalette)

do
	local sizeConn: RBXScriptConnection? = nil
	local function layoutTimer()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local scale = math.clamp(UiKit.textScale(), 1, 1.4)
		local narrow = view.X < 500
		local compact = view.X < 1100
		local timerH = math.clamp(math.floor(36 * (0.6 + 0.4 * scale) + 0.5), 36, 42)
		textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))
		if narrow then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local timerW = math.clamp(view.X - leftMargin - 144, 176, 208)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftMargin, 104)
			label.Size = UDim2.fromOffset(timerW, timerH)
		elseif compact then
			local timerW = math.clamp(math.floor(220 * (0.5 + 0.5 * scale) + 0.5), 220, 264)
			label.AnchorPoint = Vector2.new(0.5, 0)
			label.Position = UDim2.new(0.5, 0, 0, 104)
			label.Size = UDim2.fromOffset(timerW, timerH)
		else
			local timerW = math.clamp(math.floor(260 * scale + 0.5), 260, 364)
			label.AnchorPoint = Vector2.new(0.5, 0)
			label.Position = UDim2.new(0.5, 0, 0, 64)
			label.Size = UDim2.fromOffset(timerW, timerH)
		end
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
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(layoutTimer)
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
