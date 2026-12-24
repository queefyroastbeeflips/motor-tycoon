--!strict
-- C179 + G68: glowing night wreck badge, docked clear of MinimapRing on all viewports.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Helper = require(script.Parent:WaitForChild("WeeklyBoardHelper"))
local P = UiKit.PALETTE

local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local gui = Instance.new("ScreenGui")
gui.Name = "NightWreckMarker"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -194, 0, 46)
label.Size = UDim2.fromOffset(146, 28)
label.BackgroundColor3 = P.CARD
label.BackgroundTransparency = 0.15
label.TextColor3 = Color3.fromRGB(95, 215, 240)
label.Font = UiKit.FONTS.BOLD
label.TextSize = 13
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(95, 215, 240)
stroke.Thickness = 1.2
stroke.Transparency = 0.35
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = label

local function updatePosition()
	local cam = Workspace.CurrentCamera
	local vx = if cam then cam.ViewportSize.X else 1280
	local vy = if cam then cam.ViewportSize.Y else 720
	local xOff, yOff = Helper.rightChipOffset(vx, vy, isPhone, 2)
	label.Position = UDim2.new(1, xOff, 0, yOff)
end

local function refresh()
	local show = Workspace:GetAttribute("Night")
	if typeof(show) == "boolean" and show == true then
		label.Text = Strings.t("NIGHT_WRECK_GLOWING")
		updatePosition()
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
Workspace:GetAttributeChangedSignal("Night"):Connect(refresh)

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
