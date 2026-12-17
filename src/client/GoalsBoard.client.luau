--!strict
-- C187: Goals board panel. Display only: the server publishes the GoalsDaily / GoalsWeekly / GoalsStreak player
-- attributes and pays finished goals. A small "Goals" button opens the panel. Nothing shows while the flag is off.
-- No tweens (reduced motion safe).
local Players = game:GetService("Players")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "GoalsBoard"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "GoalsButton"
button.Position = UDim2.fromOffset(12, 236)
button.Size = UDim2.fromOffset(84, 28)
button.BackgroundColor3 = P.INK
button.BackgroundTransparency = 0.25
button.TextColor3 = P.GOLD
button.Font = UiKit.FONTS.BODY
button.TextSize = 14
button.Text = "Goals"
button.Visible = false
button.Parent = gui
Instance.new("UICorner").Parent = button

local panel = Instance.new("TextLabel")
panel.Name = "GoalsPanel"
panel.Position = UDim2.fromOffset(12, 268)
panel.Size = UDim2.fromOffset(300, 220)
panel.BackgroundColor3 = P.INK
panel.BackgroundTransparency = 0.15
panel.TextColor3 = P.GOLD
panel.Font = UiKit.FONTS.BODY
panel.TextSize = 14
panel.TextWrapped = true
panel.TextXAlignment = Enum.TextXAlignment.Left
panel.TextYAlignment = Enum.TextYAlignment.Top
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner").Parent = panel
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = panel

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
	panel.Text = string.format(
		"DAILY (streak %d)\n%s\n\nWEEKLY\n%s",
		if typeof(streak) == "number" then streak else 0,
		daily,
		weekly
	)
end

button.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
for _, name in { "GoalsDaily", "GoalsWeekly", "GoalsStreak" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
refresh()
