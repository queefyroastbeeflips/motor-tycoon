--!strict
-- C155 + G65: Car Show top garages board, docked below MinimapRing so it never overlaps it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Helper = require(script.Parent:WaitForChild("WeeklyBoardHelper"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local gui = Instance.new("ScreenGui")
gui.Name = "CarShowBoard"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -14, 0, Helper.rightDockTopY(720, isPhone))
label.Size = UDim2.fromOffset(200, 110)
label.BackgroundTransparency = 0.18
label.BackgroundColor3 = P.CARD
label.TextColor3 = P.TEXT
label.Font = UiKit.FONTS.BODY
label.TextSize = 13
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.AutomaticSize = Enum.AutomaticSize.Y
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke")
stroke.Color = P.GOLD
stroke.Thickness = 1
stroke.Transparency = 0.45
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 6)
pad.PaddingBottom = UDim.new(0, 6)
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = label

local function updatePosition()
	local cam = Workspace.CurrentCamera
	local vy = if cam then cam.ViewportSize.Y else 720
	label.Position = UDim2.new(1, -14, 0, Helper.rightDockTopY(vy, isPhone))
end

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
