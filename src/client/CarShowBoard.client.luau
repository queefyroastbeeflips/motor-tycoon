--!strict
-- C155 + G65: Car Show top garages board, docked below MinimapRing so it never overlaps it.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Helper = require(script.Parent:WaitForChild("WeeklyBoardHelper"))

local player = Players.LocalPlayer
local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local gui = Instance.new("ScreenGui")
gui.Name = "CarShowBoard"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -14, 0, Helper.rightBoardOffsetY(1280, 720, isPhone, false, false))
label.Size = UDim2.fromOffset(200, 110)
label.BackgroundTransparency = 0.18
label.Font = UiKit.FONTS.BODY
label.TextSize = UiKit.MIN_BODY_TEXT
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.AutomaticSize = Enum.AutomaticSize.Y
label.Active = false
label.Selectable = false
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke")
stroke.Thickness = 1
stroke.Transparency = 0.45
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 6)
pad.PaddingBottom = UDim.new(0, 6)
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = label

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.CARD
	label.TextColor3 = pal.TEXT
	stroke.Color = pal.GOLD
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function updatePosition()
	local cam = Workspace.CurrentCamera
	local vx = if cam then cam.ViewportSize.X else 1280
	local vy = if cam then cam.ViewportSize.Y else 720
	local weather = Workspace:GetAttribute("WeatherChip")
	local hasWeatherChip = typeof(weather) == "string" and weather ~= ""
	local hasNightChip = Workspace:GetAttribute("Night") == true
	local scaleFactor = 1 + (UiKit.textScale() - 1) * 0.75
	local minH = math.round(118 * scaleFactor)
	local selfH = math.max(minH, label.AbsoluteSize.Y)
	local offsetX, topY, boardW =
		Helper.rightBoardPlacement(vx, vy, isPhone, hasWeatherChip, hasNightChip, {}, selfH)
	label.Size = UDim2.fromOffset(boardW, minH)
	label.Position = UDim2.new(1, offsetX, 0, topY)
end

local function applyTextScale()
	label.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.MIN_BODY_TEXT))
	updatePosition()
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function refresh()
	local board = ReplicatedStorage:GetAttribute("CarShowBoard")
	if type(board) == "string" and board ~= "" then
		label.Text = Strings.t("CAR_SHOW_TITLE") .. "\n" .. board
		updatePosition()
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
ReplicatedStorage:GetAttributeChangedSignal("CarShowBoard"):Connect(refresh)
Workspace:GetAttributeChangedSignal("WeatherChip"):Connect(updatePosition)
Workspace:GetAttributeChangedSignal("Night"):Connect(updatePosition)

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
