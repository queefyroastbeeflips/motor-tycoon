--!strict
-- DriveHud: a small speedometer while you are behind a wheel. Speed, how close that is to the truck's top speed, and a
-- word when reversing or in mud. Display only: nothing here changes how the truck drives.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Vehicles = require(Shared:WaitForChild("Config"):WaitForChild("Vehicles"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

local MPH_PER_STUD = 0.626 -- one stud is about 0.28 m

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "DriveHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = -1 -- open panels (contracts, shop) draw over it
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(150, 42)
panel.BackgroundColor3 = UiKit.PALETTE.INK
panel.BackgroundTransparency = 0.15
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner").Parent = panel
local panelStroke = Instance.new("UIStroke")
panelStroke.Thickness = 1.5
panelStroke.Transparency = 0.2
panelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
panelStroke.Parent = panel

local function words(font: Enum.Font, size: number, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = colour
	label.Parent = panel
	return label
end

local number = words(F.TITLE, UiKit.fontSize(22), UiKit.PALETTE.TEXT)
number.Position = UDim2.fromOffset(10, 3)
number.Size = UDim2.fromOffset(44, 28)
number.TextXAlignment = Enum.TextXAlignment.Right

local unit = words(F.BOLD, math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14)), UiKit.PALETTE.GOLD)
unit.Position = UDim2.fromOffset(58, 9)
unit.Size = UDim2.fromOffset(36, 18)
unit.TextXAlignment = Enum.TextXAlignment.Left
unit.TextTruncate = Enum.TextTruncate.AtEnd
unit.Text = "MPH"

local state = words(F.BOLD, math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14)), UiKit.PALETTE.MUTED)
state.Position = UDim2.fromOffset(94, 9)
state.Size = UDim2.fromOffset(48, 18)
state.TextXAlignment = Enum.TextXAlignment.Right
state.TextTruncate = Enum.TextTruncate.AtEnd

local track = Instance.new("Frame")
track.Position = UDim2.new(0, 10, 1, -9)
track.Size = UDim2.new(1, -20, 0, 4)
track.BackgroundColor3 = UiKit.PALETTE.TRACK
track.BorderSizePixel = 0
track.Parent = panel
local fill = Instance.new("Frame")
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(0, 1)
fill.Parent = track

local lastMuddy = false

local function applyPalette()
	local pal = UiKit.PALETTE
	panel.BackgroundColor3 = pal.INK
	panelStroke.Color = if lastMuddy then pal.AMBER else pal.GOLD
	number.TextColor3 = pal.TEXT
	unit.TextColor3 = pal.GOLD
	state.TextColor3 = pal.MUTED
	track.BackgroundColor3 = pal.TRACK
	fill.BackgroundColor3 = if lastMuddy then pal.AMBER else pal.GREEN
end

local function applyTextScale()
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	local minLabelPx = UiKit.MIN_BODY_TEXT
	local numPx = math.clamp(UiKit.fontSize(22), 22, 28)
	local bodyPx = math.clamp(UiKit.fontSize(minLabelPx), minLabelPx, 18)
	local panelW = math.clamp(math.floor(150 * (0.5 + 0.5 * scale) + 0.5), 150, 180)
	local panelH = math.clamp(math.floor(42 * (0.76 + 0.24 * scale) + 0.5), 42, 48)
	local numW = math.clamp(math.floor(44 * (0.2 + 0.8 * scale) + 0.5), 44, 58)
	local unitW = math.clamp(math.floor(36 * (0.3 + 0.7 * scale) + 0.5), 36, 46)
	local unitX = 10 + numW + 4
	local stateX = unitX + unitW
	local stateW = math.max(40, panelW - stateX - 8)
	panel.Size = UDim2.fromOffset(panelW, panelH)
	number.Position = UDim2.fromOffset(10, 3)
	number.Size = UDim2.fromOffset(numW, 30)
	number.TextSize = numPx
	unit.Position = UDim2.fromOffset(unitX, 8)
	unit.Size = UDim2.fromOffset(unitW, 22)
	unit.TextSize = bodyPx
	state.Position = UDim2.fromOffset(stateX, 8)
	state.Size = UDim2.fromOffset(stateW, 22)
	state.TextSize = bodyPx
	track.Position = UDim2.new(0, 10, 1, -8)
end

applyPalette()
applyTextScale()
UiKit.onPaletteChanged(function()
	applyPalette()
end)
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function drivenSeat(): VehicleSeat?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") then
		return seat
	end
	return nil
end

-- Sits just above the bottom bar. On a wide screen it is left of centre, clear of the winch panel; on a phone it is
-- centred (the sides belong to the thumbs) and steps aside while the winch panel is up.
local function place(): boolean
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local phone = UserInputService.TouchEnabled and size.Y < 500
	local centered = phone or size.X < 680
	local lifted = size.X < 1530 -- the bottom bar moves up on narrow screens (see init)
	panel.AnchorPoint = Vector2.new(if centered then 0.5 else 1, 1)
	panel.Position = UDim2.new(0.5, if centered then 0 else -140, 1, if lifted then -124 else -82)
	if phone then
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		local winch = playerGui and playerGui:FindFirstChild("WinchUi")
		for _, child in if winch then winch:GetChildren() else {} do
			if child:IsA("GuiObject") and child.Visible then
				return false
			end
		end
	end
	return true
end

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				place()
			end)
		end
		place()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

RunService.RenderStepped:Connect(function()
	local seat = drivenSeat()
	local model = seat and seat:FindFirstAncestorOfClass("Model")
	if not seat or not model then
		gui.Enabled = false
		return
	end
	gui.Enabled = place()
	seat.HeadsUpDisplay = false -- Roblox's own plain "Speed" bar, replaced by this one

	local velocity = seat.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local id = model:GetAttribute("VehicleType")
	local vehicle = if typeof(id) == "string" then (Vehicles :: any)[id] else nil
	local top = if vehicle then vehicle.topSpeed :: number else 55
	local muddy = model:GetAttribute("InMud") == true
	lastMuddy = muddy
	local pal = UiKit.PALETTE

	number.Text = tostring(math.floor(speed * MPH_PER_STUD + 0.5))
	fill.Size = UDim2.fromScale(math.clamp(speed / top, 0, 1), 1)
	fill.BackgroundColor3 = if muddy then pal.AMBER else pal.GREEN
	panelStroke.Color = if muddy then pal.AMBER else pal.GOLD
	state.Text = if muddy
		then "MUD"
		elseif velocity:Dot(seat.CFrame.LookVector) < -2 then "REV"
		else ""
end)
