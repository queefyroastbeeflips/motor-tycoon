--!strict
-- C186: Town reputation perk list. Display only: reads the Rep_<town> player attributes that TownRepService sets
-- (only while the townRep flag is on). A small "Town" button opens the panel. No tweens (reduced motion safe).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local TownRep =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("TownRep"))
local initPal = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "TownPerks"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "TownButton"
button.Position = UDim2.fromOffset(104, 236)
button.Size = UDim2.fromOffset(88, 44)
button.BackgroundColor3 = initPal.INK
button.BackgroundTransparency = 0.2
button.TextColor3 = initPal.GOLD
button.Font = UiKit.FONTS.BOLD
button.TextSize = 14
button.Text = Strings.t("TOWN_BUTTON")
button.Visible = false
button.Parent = gui
Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
local btnStroke = Instance.new("UIStroke")
btnStroke.Color = initPal.GOLD
btnStroke.Thickness = 1
btnStroke.Transparency = 0.45
btnStroke.Parent = button
UiKit.wireFeedback(button, "click")

local panel = Instance.new("TextLabel")
panel.Name = "TownPerksPanel"
panel.Position = UDim2.fromOffset(12, 286)
panel.Size = UDim2.fromOffset(300, 156)
panel.BackgroundColor3 = initPal.INK
panel.BackgroundTransparency = 0.1
panel.TextColor3 = initPal.GOLD
panel.Font = UiKit.FONTS.BODY
panel.TextSize = 14
panel.TextWrapped = true
panel.TextXAlignment = Enum.TextXAlignment.Left
panel.TextYAlignment = Enum.TextYAlignment.Top
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = initPal.GOLD
panelStroke.Thickness = 1.5
panelStroke.Transparency = 0.35
panelStroke.Parent = panel
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingBottom = UDim.new(0, 8)
pad.Parent = panel
UiKit.enforce(gui)
UiKit.closeOnB(panel)

local function refresh()
	local levels: { [string]: number } = {}
	local any = false
	for _, town in TownRep.TOWNS do
		local v = player:GetAttribute("Rep_" .. town)
		if typeof(v) == "number" then
			levels[town] = v
			any = true
		end
	end
	button.Visible = any
	if not any then
		panel.Visible = false
		return
	end
	panel.Text = Strings.t("TOWN_PERKS_TITLE")
		.. "\n"
		.. table.concat(TownRep.perkLines(levels), "\n\n")
end

local function applyPalette()
	local pal = UiKit.PALETTE
	button.BackgroundColor3 = pal.INK
	button.TextColor3 = pal.GOLD
	btnStroke.Color = pal.GOLD
	panel.BackgroundColor3 = pal.INK
	panel.TextColor3 = pal.GOLD
	panelStroke.Color = pal.GOLD
end

UiKit.onPaletteChanged(applyPalette)

button.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if
		not panel.Visible
		and button.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
	then
		GuiService.SelectedObject = button
	end
end)
for _, town in TownRep.TOWNS do
	player:GetAttributeChangedSignal("Rep_" .. town):Connect(refresh)
end
refresh()
