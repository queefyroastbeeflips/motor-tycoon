--!strict
-- C186: Town reputation perk list. Display only: reads the Rep_<town> player attributes that TownRepService sets
-- (only while the townRep flag is on). A small "Town" button opens the panel. No tweens (reduced motion safe).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local TownRep =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("TownRep"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "TownPerks"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "TownButton"
button.Position = UDim2.fromOffset(104, 236)
button.Size = UDim2.fromOffset(84, 28)
button.BackgroundColor3 = P.INK
button.BackgroundTransparency = 0.25
button.TextColor3 = P.GOLD
button.Font = UiKit.FONTS.BODY
button.TextSize = 14
button.Text = "Town"
button.Visible = false
button.Parent = gui
Instance.new("UICorner").Parent = button

local panel = Instance.new("TextLabel")
panel.Name = "TownPerksPanel"
panel.Position = UDim2.fromOffset(12, 268)
panel.Size = UDim2.fromOffset(300, 150)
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
	panel.Text = "TOWN REPUTATION\n" .. table.concat(TownRep.perkLines(levels), "\n\n")
end

button.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
for _, town in TownRep.TOWNS do
	player:GetAttributeChangedSignal("Rep_" .. town):Connect(refresh)
end
refresh()
