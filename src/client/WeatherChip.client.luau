--!strict
-- C184 + G68: small weather chip, docked cleanly clear of MinimapRing on all viewports.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Helper = require(script.Parent:WaitForChild("WeeklyBoardHelper"))
local P = UiKit.PALETTE

local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local gui = Instance.new("ScreenGui")
gui.Name = "WeatherChip"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -194, 0, 14)
label.Size = UDim2.fromOffset(146, 26)
label.BackgroundColor3 = P.CARD
label.BackgroundTransparency = 0.18
label.TextColor3 = P.TEXT
label.Font = UiKit.FONTS.BOLD
label.TextSize = 13
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke")
stroke.Color = P.GOLD
stroke.Thickness = 1
stroke.Transparency = 0.5
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = label

local function updatePosition()
	local cam = Workspace.CurrentCamera
	local vx = if cam then cam.ViewportSize.X else 1280
	local vy = if cam then cam.ViewportSize.Y else 720
	local xOff, yOff = Helper.rightChipOffset(vx, vy, isPhone, 1)
	label.Position = UDim2.new(1, xOff, 0, yOff)
end

local function refresh()
	local text = Workspace:GetAttribute("WeatherChip")
	if type(text) == "string" and text ~= "" then
		label.Text = text
		updatePosition()
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
Workspace:GetAttributeChangedSignal("WeatherChip"):Connect(refresh)

do
	local cam = Workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(updatePosition)
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		local c = Workspace.CurrentCamera
		if c then
			c:GetPropertyChangedSignal("ViewportSize"):Connect(updatePosition)
			updatePosition()
		end
	end)
end
