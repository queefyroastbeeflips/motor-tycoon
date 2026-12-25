--!strict
-- C187: Goals board panel. Display only: the server publishes the GoalsDaily / GoalsWeekly / GoalsStreak player
-- attributes and pays finished goals. A small "Goals" button opens the panel. Nothing shows while the flag is off.
-- No tweens (reduced motion safe).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local initPal = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "GoalsBoard"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "GoalsButton"
button.Position = UDim2.fromOffset(12, 236)
button.Size = UDim2.fromOffset(84, 44)
button.BackgroundColor3 = initPal.INK
button.BackgroundTransparency = 0.2
button.TextColor3 = initPal.GOLD
button.Font = UiKit.FONTS.BOLD
button.TextSize = 14
button.Text = Strings.t("GOALS_BUTTON")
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
panel.Name = "GoalsPanel"
panel.Position = UDim2.fromOffset(12, 286)
panel.Size = UDim2.fromOffset(300, 220)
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
	local daily = player:GetAttribute("GoalsDaily")
	local weekly = player:GetAttribute("GoalsWeekly")
	if typeof(daily) ~= "string" or typeof(weekly) ~= "string" then
		button.Visible = false
		panel.Visible = false
		return
	end
	button.Visible = true
	local streak = player:GetAttribute("GoalsStreak")
	local dailyHeader =
		Strings.fmt("GOALS_DAILY_HEADER_FMT", if typeof(streak) == "number" then streak else 0)
	panel.Text = dailyHeader
		.. "\n"
		.. daily
		.. "\n\n"
		.. Strings.t("GOALS_WEEKLY_HEADER")
		.. "\n"
		.. weekly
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
for _, name in { "GoalsDaily", "GoalsWeekly", "GoalsStreak" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
refresh()
