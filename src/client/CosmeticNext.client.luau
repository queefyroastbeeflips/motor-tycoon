--!strict
-- C159: one-line next free paint goal (same pattern as CosmeticNext) under the HUD. Display only: reads the CosmeticNext attribute the server sets while
-- the cosmeticTrack flag is on; hidden when empty. No tween, so reduced motion is respected.
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "CosmeticNext"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 62)
label.Size = UDim2.fromOffset(320, 24)
label.BackgroundTransparency = 0.5
label.BackgroundColor3 = Color3.fromRGB(20, 24, 30)
label.TextColor3 = Color3.fromRGB(170, 220, 255)
label.Font = Enum.Font.Gotham
label.TextSize = 13
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Visible = false
label.Parent = gui

local function refresh()
	local v = player:GetAttribute("CosmeticNext")
	label.Visible = type(v) == "string" and v ~= ""
	label.Text = if type(v) == "string" then v else ""
end

refresh()
player:GetAttributeChangedSignal("CosmeticNext"):Connect(refresh)
