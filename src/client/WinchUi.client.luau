--!strict
-- Winch screen (flag winch): a HOOK button when something can be winched, then a tension meter with REEL and LET GO.
-- Keys: Z hook or let go, C reel or rest. Gamepad: D-pad up and down. Display only: the server decides everything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local WinchHelper = require(script.Parent:WaitForChild("WinchHelper"))
local P = UiKit.PALETTE
local F = UiKit.FONTS
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local action = Remotes.get("WinchAction")

local gui = Instance.new("ScreenGui")
gui.Name = "WinchUi"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
UiKit.enforce(gui)

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = parent
end

local function button(parent: Instance, text: string, color: Color3): TextButton
	local made = Instance.new("TextButton")
	made.BackgroundColor3 = color
	made.TextColor3 = P.TEXT
	made.Font = F.BOLD
	made.TextSize = UiKit.fontSize(18)
	made.Text = text
	made.Parent = parent
	round(made)
	return made
end

local hook = button(gui, "WINCH (Z)", Color3.fromRGB(200, 130, 30))
hook.AnchorPoint = Vector2.new(0.5, 1)
hook.Position = UDim2.new(0.5, 0, 1, -150)
hook.Size = UDim2.fromOffset(150, 48)
hook.Visible = false

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -110)
panel.Size = UDim2.fromOffset(260, 106)
panel.BackgroundColor3 = P.INK
panel.BackgroundTransparency = 0.15
panel.Visible = false
panel.Parent = gui
round(panel)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(8, 4)
title.Size = UDim2.new(1, -16, 0, 22)
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamMedium
title.TextScaled = true
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Text = ""
title.Parent = panel
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.MinTextSize = 10
	limit.Parent = title
end

local function layoutWinch()
	local camera = Workspace.CurrentCamera
	local narrow = camera ~= nil and camera.ViewportSize.X < 1530
	panel.Position = UDim2.new(0.5, 0, 1, if narrow then -124 else -110)
	hook.Position = UDim2.new(0.5, 0, 1, if narrow then -150 else -150)
end
do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutWinch)
		end
		layoutWinch()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(10, 30)
bar.Size = UDim2.new(1, -20, 0, 14)
bar.BackgroundColor3 = Color3.fromRGB(55, 58, 68)
bar.BorderSizePixel = 0
bar.Parent = panel
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BorderSizePixel = 0
fill.Parent = bar

local reel = button(panel, "REEL (C)", P.GREEN)
reel.Position = UDim2.fromOffset(10, 52)
reel.Size = UDim2.fromOffset(150, 46)
local drop = button(panel, "LET GO (Z)", P.RED)
drop.Position = UDim2.fromOffset(168, 52)
drop.Size = UDim2.fromOffset(82, 46)
drop.TextSize = 13

local active = false
local pullStart: number? = nil
local reeling = false

local function toggleHook()
	if active then
		action:FireServer("release")
	elseif hook.Visible then
		action:FireServer("hook")
	end
end

local function toggleReel()
	if active then
		action:FireServer("reel", not reeling)
	end
end

hook.Activated:Connect(toggleHook)
drop.Activated:Connect(toggleHook)
reel.Activated:Connect(toggleReel)
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.Z or input.KeyCode == Enum.KeyCode.DPadUp then
		toggleHook()
	elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.DPadDown then
		toggleReel()
	end
end)

local function showHook()
	hook.Visible = not active
		and ReplicatedStorage:GetAttribute("WinchActive") == true
		and player:GetAttribute("WinchCanHook") ~= nil
end
player:GetAttributeChangedSignal("WinchCanHook"):Connect(showHook)
ReplicatedStorage:GetAttributeChangedSignal("WinchActive"):Connect(showHook)

Remotes.get("WinchState").OnClientEvent:Connect(function(state: any)
	if typeof(state) ~= "table" then
		return
	end
	local wasActive = active
	active = state.active == true
	if active and (not wasActive or pullStart == nil) then
		pullStart = tonumber(state.left)
	elseif not active then
		pullStart = nil
	end
	reeling = active and state.reeling == true
	panel.Visible = active
	if active then
		local tension = math.clamp((tonumber(state.tension) or 0) / 100, 0, 1)
		fill.Size = UDim2.fromScale(tension, 1)
		fill.BackgroundColor3 = if tension < 0.6
			then Color3.fromRGB(110, 210, 120)
			elseif tension < 0.85 then Color3.fromRGB(240, 180, 60)
			else Color3.fromRGB(235, 80, 70)
		title.Text = if state.overload == true
			then "TOO HEAVY for your " .. tostring(state.cable)
			elseif tension >= 0.85 then "Groaning! Rest the winch"
			else WinchHelper.title(tostring(state.cable), pullStart, tonumber(state.left))
		reel.Text = if reeling then "REST (C)" else "REEL (C)"
		reel.BackgroundColor3 = if reeling
			then Color3.fromRGB(60, 110, 170)
			else Color3.fromRGB(50, 140, 80)
	end
	showHook()
end)
showHook()
