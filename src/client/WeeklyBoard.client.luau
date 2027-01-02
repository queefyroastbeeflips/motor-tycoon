--!strict
-- C181 + G65: weekly leaders board (WeeklyBoard, WeeklyHaulTop, WeeklyRescueTop).
-- Display only: reads server-published ReplicatedStorage attributes; stays hidden when flags are off.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Helper = require(script.Parent:WaitForChild("WeeklyBoardHelper"))

local player = Players.LocalPlayer
local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local gui = Instance.new("ScreenGui")
gui.Name = "WeeklyBoard"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -14, 0, Helper.rightBoardOffsetY(1280, 720, isPhone, false, false))
label.Size = UDim2.fromOffset(200, 108)
label.BackgroundTransparency = 0.18
label.Font = UiKit.FONTS.BODY
label.TextSize = 14
label.TextWrapped = true
label.TextTruncate = Enum.TextTruncate.AtEnd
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
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.MIN_BODY_TEXT))
textLimit.Parent = label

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
	local priorHeights: { number } = {}
	local playerGui = player:FindFirstChild("PlayerGui")
	local carShow = if playerGui then playerGui:FindFirstChild("CarShowBoard") else nil
	local carLabel = if carShow then carShow:FindFirstChildWhichIsA("TextLabel") else nil
	local carScaleFactor = 1 + (UiKit.textScale() - 1) * 0.75
	local carMinH = math.round(118 * carScaleFactor)
	if carLabel and carLabel.Visible then
		table.insert(priorHeights, math.max(carMinH, carLabel.AbsoluteSize.Y))
	end
	local scaleFactor = 1 + (UiKit.textScale() - 1) * 0.5
	local minH = math.round(108 * scaleFactor)
	local selfH = math.max(minH, label.AbsoluteSize.Y)
	local offsetX, topY, boardW = Helper.rightBoardPlacement(
		vx,
		vy,
		isPhone,
		hasWeatherChip,
		hasNightChip,
		priorHeights,
		selfH
	)
	label.Size = UDim2.fromOffset(boardW, minH)
	label.Position = UDim2.new(1, offsetX, 0, topY)
end

local function applyTextScale()
	local textPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.MIN_BODY_TEXT))
	textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	textLimit.MaxTextSize = textPx
	label.TextSize = textPx
	updatePosition()
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function buildStarMap(): { [string]: number }
	local map: { [string]: number } = {}
	for _, p in Players:GetPlayers() do
		local s = p:GetAttribute("LegacyStars")
		if typeof(s) == "number" and s >= 1 then
			local stars = math.floor(s)
			map[p.Name] = stars
			map[p.DisplayName] = stars
		end
	end
	return map
end

local function refresh()
	local text = Helper.buildWeeklyText(
		ReplicatedStorage:GetAttribute("WeeklyBoard"),
		ReplicatedStorage:GetAttribute("WeeklyHaulTop"),
		ReplicatedStorage:GetAttribute("WeeklyRescueTop"),
		buildStarMap()
	)
	if text ~= "" then
		label.Text = text
		updatePosition()
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
for _, attr in { "WeeklyBoard", "WeeklyHaulTop", "WeeklyRescueTop", "CarShowBoard" } do
	ReplicatedStorage:GetAttributeChangedSignal(attr):Connect(refresh)
end
local function watchLegacyStars(p: Player)
	p:GetAttributeChangedSignal("LegacyStars"):Connect(refresh)
end
Players.PlayerAdded:Connect(watchLegacyStars)
for _, p in Players:GetPlayers() do
	watchLegacyStars(p)
end
Workspace:GetAttributeChangedSignal("WeatherChip"):Connect(updatePosition)
Workspace:GetAttributeChangedSignal("Night"):Connect(updatePosition)

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(cam: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if cam then
			sizeConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(updatePosition)
		end
		updatePosition()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end
