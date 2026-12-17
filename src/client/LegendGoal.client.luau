--!strict
-- C158: one-line Legend quest goal under the HUD. Display only: reads the LegendGoal attribute the server sets while
-- the legendQuest flag is on and tier 3 is reached; hidden when empty. No tween, so reduced motion is respected.
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "LegendGoal"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 36)
label.Size = UDim2.fromOffset(320, 24)
label.BackgroundTransparency = 0.5
label.BackgroundColor3 = Color3.fromRGB(20, 24, 30)
label.TextColor3 = Color3.fromRGB(255, 215, 120)
label.Font = Enum.Font.Gotham
label.TextSize = 13
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Visible = false
label.Parent = gui

local function refresh()
	local v = player:GetAttribute("LegendGoal")
	label.Visible = type(v) == "string" and v ~= ""
	label.Text = if type(v) == "string" then v else ""
end

refresh()
player:GetAttributeChangedSignal("LegendGoal"):Connect(refresh)
