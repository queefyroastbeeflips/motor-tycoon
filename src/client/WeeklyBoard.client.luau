--!strict
-- C181: small weekly top earners board. Display only: reads the WeeklyBoard attribute the server publishes
-- while the weeklyBoard flag is on; hidden otherwise. No tween, so reduced motion is respected.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "WeeklyBoard"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -8, 0, 240)
label.Size = UDim2.fromOffset(190, 80)
label.BackgroundTransparency = 0.4
label.BackgroundColor3 = Color3.fromRGB(20, 24, 30)
label.TextColor3 = Color3.fromRGB(235, 235, 235)
label.Font = Enum.Font.Gotham
label.TextSize = 14
label.TextWrapped = true
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.Visible = false
label.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label

local function refresh()
	local board = ReplicatedStorage:GetAttribute("WeeklyBoard")
	if type(board) == "string" and board ~= "" then
		label.Text = "Top this week" .. string.char(10) .. board
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
ReplicatedStorage:GetAttributeChangedSignal("WeeklyBoard"):Connect(refresh)
