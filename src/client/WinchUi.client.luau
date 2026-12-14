--!strict
-- Winch screen (flag winch): a HOOK button when something can be winched, then a tension meter with REEL and LET GO.
-- Keys: Z hook or let go, C reel or rest. Gamepad: D-pad up and down. Display only: the server decides everything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer
local action = Remotes.get("WinchAction")

local gui = Instance.new("ScreenGui")
gui.Name = "WinchUi"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function button(
	parent: Instance,
	text: string,
	variant: "primary" | "secondary" | "danger" | "amber"
): TextButton
	local made = Instance.new("TextButton")
	made.TextSize = 16
	made.Text = text
	UiTheme.styleButton(made, variant)
	made.Parent = parent
	return made
end

local hook = button(gui, "Winch", "amber")
hook.AnchorPoint = Vector2.new(0.5, 1)
hook.Position = UDim2.new(0.5, 0, 1, -150)
hook.Size = UDim2.fromOffset(156, 48)
hook.Visible = false

local panel = Instance.new("Frame")
panel.Name = "WinchPanel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -110)
panel.Size = UDim2.new(0.94, 0, 0, 112)
local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MaxSize = Vector2.new(274, 112)
panelLimit.Parent = panel
panel.Visible = false
UiTheme.stylePanel(panel, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.06 })
panel.Parent = gui

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(10, 7)
title.Size = UDim2.new(1, -20, 0, 22)
title.TextColor3 = UiTheme.COLOR.TextPrimary
title.Font = UiTheme.FONT.Heading
title.TextSize = 14
title.TextWrapped = true
title.Text = ""
UiTheme.markStyled(title)
title.Parent = panel

local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(12, 33)
bar.Size = UDim2.new(1, -24, 0, 14)
bar.BackgroundColor3 = UiTheme.COLOR.TrackBg
bar.BorderSizePixel = 0
bar.ClipsDescendants = true
UiTheme.markStyled(bar)
UiTheme.corner(bar, 6)
bar.Parent = panel
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BorderSizePixel = 0
UiTheme.markStyled(fill)
UiTheme.corner(fill, 6)
fill.Parent = bar

local reel = button(panel, "Reel", "primary")
reel.Position = UDim2.fromOffset(12, 56)
reel.Size = UDim2.new(0.6, -14, 0, 44)
local drop = button(panel, "Let go", "danger")
drop.AnchorPoint = Vector2.new(1, 0)
drop.Position = UDim2.new(1, -12, 0, 56)
drop.Size = UDim2.new(0.4, -14, 0, 44)
drop.TextSize = 13
drop.TextWrapped = true

local function layout()
	local height = gui.AbsoluteSize.Y
	if height <= 0 then
		return
	end
	hook.Position = UDim2.new(0.5, 0, 1, -math.clamp(height - 60, 10, 150))
	panel.Position = UDim2.new(0.5, 0, 1, -math.clamp(height - 118, 4, 110))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local active = false
local reeling = false

local function updateLabels()
	local mode = UiKit.inputMode()
	local hookKey = if mode == "keyboard" then " (Z)" elseif mode == "gamepad" then " (Up)" else ""
	local reelKey = if mode == "keyboard" then " (C)" elseif mode == "gamepad" then " (Down)" else ""
	hook.Text = "Winch" .. hookKey
	drop.Text = "Let go" .. hookKey
	reel.Text = (if reeling then "Rest" else "Reel") .. reelKey
end
UserInputService.LastInputTypeChanged:Connect(updateLabels)
updateLabels()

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
	if
		processed
		or UserInputService:GetFocusedTextBox()
		or UiKit.hasOpenPanel()
		or player:GetAttribute("PlacingMachine") == true
		or player:GetAttribute("BuildingYard") == true
	then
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
	active = state.active == true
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
			then "Too heavy for your " .. tostring(state.cable)
			elseif tension >= 0.85 then "Groaning! Rest the winch"
			else string.format(
				"%s  -  %d studs to go",
				tostring(state.cable),
				tonumber(state.left) or 0
			)
		reel.BackgroundColor3 = if reeling
			then Color3.fromRGB(60, 110, 170)
			else Color3.fromRGB(50, 140, 80)
	end
	updateLabels()
	showHook()
end)
showHook()
