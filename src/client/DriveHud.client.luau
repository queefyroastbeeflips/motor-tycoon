--!strict
-- DriveHud: Clean industrial digital speedometer while driving.
-- Displays MPH readout, rounded progress bar, MUD/REV pill, and touch-friendly Exit Truck CTA.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Vehicles = require(Shared:WaitForChild("Config"):WaitForChild("Vehicles"))
local Guide = require(Shared:WaitForChild("Config"):WaitForChild("Guide"))
local DriveHudLayout = require(Shared:WaitForChild("Config"):WaitForChild("DriveHudLayout"))
local Minimap = require(Shared:WaitForChild("Config"):WaitForChild("Minimap"))

local MPH_PER_STUD = 0.626

local GOLD = UiTheme.COLOR.Amber
local GO = UiTheme.COLOR.Primary
local MUD = UiTheme.COLOR.Mud
local EXIT = UiTheme.COLOR.Secondary

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "DriveHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = -1
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "SpeedPanel"
panel.Size = UDim2.fromOffset(158, 48)
UiTheme.stylePanel(panel, { accent = false, radius = 14, transparency = 0.08 })
UiTheme.stroke(panel, GO, 1.4, 0.45)
panel.Parent = gui

local panelStroke = panel:FindFirstChildOfClass("UIStroke")

local exitButton = Instance.new("TextButton")
exitButton.Name = "ExitTruck"
exitButton.Position = UDim2.new(1, 8, 0, 2)
exitButton.Size = UDim2.fromOffset(88, 44)
exitButton.TextSize = 15
exitButton.Text = "Exit Truck"
exitButton.Selectable = false
exitButton.Visible = false
UiTheme.styleButton(exitButton, "secondary")
exitButton.Parent = gui

local function words(font: Enum.Font, size: number, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = colour
	UiTheme.markStyled(label)
	label.Parent = panel
	return label
end

local number = words(UiTheme.FONT.Display, 26, UiTheme.COLOR.TextPrimary)
number.Position = UDim2.fromOffset(10, 2)
number.Size = UDim2.fromOffset(48, 30)
number.TextXAlignment = Enum.TextXAlignment.Right

local unit = words(UiTheme.FONT.Heading, 11, UiTheme.COLOR.TextSecondary)
unit.Position = UDim2.fromOffset(62, 12)
unit.Size = UDim2.fromOffset(32, 16)
unit.TextXAlignment = Enum.TextXAlignment.Left
unit.Text = "MPH"

local state = words(UiTheme.FONT.Display, 11, GOLD)
state.Position = UDim2.new(1, -54, 0, 10)
state.Size = UDim2.fromOffset(44, 18)
state.TextXAlignment = Enum.TextXAlignment.Center
state.BackgroundColor3 = UiTheme.COLOR.CardBg
state.BackgroundTransparency = 0.15
state.Visible = false
UiTheme.corner(state, 5)

local track = Instance.new("Frame")
track.Position = UDim2.new(0, 12, 1, -11)
track.Size = UDim2.new(1, -24, 0, 5)
track.BackgroundColor3 = UiTheme.COLOR.TrackBg
track.BorderSizePixel = 0
track.ClipsDescendants = true
UiTheme.markStyled(track)
UiTheme.corner(track, 3)
track.Parent = panel

local fill = Instance.new("Frame")
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = GO
UiTheme.markStyled(fill)
UiTheme.corner(fill, 3)
fill.Parent = track

local function drivenSeat(): (VehicleSeat?, Humanoid?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") and seat.Occupant == humanoid then
		return seat, humanoid
	end
	return nil, nil
end

local function canExit(seat: VehicleSeat): boolean
	return UserInputService.TouchEnabled
		and UiKit.inputMode() == "touch"
		and seat.AssemblyLinearVelocity.Magnitude <= Guide.HAUL_EXIT_SPEED
		and not UiKit.hasOpenPanel()
end

exitButton.Activated:Connect(function()
	local seat, humanoid = drivenSeat()
	if seat and humanoid and humanoid.Health > 0 and canExit(seat) then
		humanoid.Sit = false
	end
end)

local function place(showExit: boolean): (boolean, boolean)
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local touch = UserInputService.TouchEnabled
	local safeSize = gui.AbsoluteSize
	local safeHeight = if safeSize.Y > 0 then safeSize.Y else size.Y
	local short = touch and safeHeight < DriveHudLayout.SHORT_HEIGHT
	if short then
		local width = if safeSize.X > 0 then safeSize.X else size.X
		local x, y = DriveHudLayout.shortControl(width, safeHeight, Minimap.diameter(size.X, size.Y, true))
		panel.AnchorPoint = Vector2.new(0.5, 0)
		panel.Position = UDim2.fromOffset(x, y)
		panel.Size = UDim2.fromOffset(DriveHudLayout.SHORT_WIDTH, 44)
		exitButton.AnchorPoint = panel.AnchorPoint
		exitButton.Position = panel.Position
	else
		local compact = touch or size.X < 760
		local lift = touch or size.X < 1530
		local horizontal = if showExit then -48 elseif compact then 0 else -140
		local bottom = if lift then -124 else -82
		panel.AnchorPoint = Vector2.new(if compact then 0.5 else 1, 1)
		panel.Position = UDim2.new(0.5, horizontal, 1, bottom)
		panel.Size = UDim2.fromOffset(158, 48)
		exitButton.AnchorPoint = Vector2.new(0, 1)
		exitButton.Position = UDim2.new(0.5, horizontal + 86, 1, bottom + 2)
	end
	if touch and size.Y < 500 then
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		local winch = playerGui and playerGui:FindFirstChild("WinchUi")
		for _, child in if winch then winch:GetChildren() else {} do
			if child:IsA("GuiObject") and child.Visible then
				return false, short
			end
		end
	end
	return true, short
end

RunService.RenderStepped:Connect(function()
	local seat, humanoid = drivenSeat()
	local model = seat and seat:FindFirstAncestorOfClass("Model")
	if not seat or not humanoid or not model then
		gui.Enabled = false
		return
	end
	local showExit = canExit(seat) and humanoid.Health > 0
	local enabled, short = place(showExit)
	gui.Enabled = enabled
	panel.Visible = not short or not showExit
	number.Position = UDim2.fromOffset(if short then 2 else 10, 2)
	unit.Position = UDim2.fromOffset(if short then 52 else 62, 12)
	exitButton.Visible = enabled and showExit
	if exitButton.Visible then
		local guided = player:GetAttribute("GuideHaulExit") == true
		exitButton.BackgroundColor3 = if guided then GOLD else EXIT
		exitButton.TextColor3 = if guided then UiTheme.COLOR.TextDark else UiTheme.COLOR.TextPrimary
	end
	seat.HeadsUpDisplay = false

	local velocity = seat.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local id = model:GetAttribute("VehicleType")
	local vehicle = if typeof(id) == "string" then (Vehicles :: any)[id] else nil
	local top = if vehicle then vehicle.topSpeed :: number else 55
	local muddy = model:GetAttribute("InMud") == true
	local reversing = velocity:Dot(seat.CFrame.LookVector) < -2

	local accent = if muddy then MUD elseif reversing then UiTheme.COLOR.Warning else GO
	number.Text = tostring(math.floor(speed * MPH_PER_STUD + 0.5))
	fill.Size = UDim2.fromScale(math.clamp(speed / top, 0, 1), 1)
	fill.BackgroundColor3 = accent
	if panelStroke then
		panelStroke.Color = accent
	end
	local labelText = if muddy then "MUD" elseif reversing then "REV" else ""
	state.Text = labelText
	state.TextColor3 = accent
	state.Visible = not short and labelText ~= ""
end)
