--!strict
-- C184: small weather chip. Display only: reads the WeatherChip attribute the server sets while the weatherMud flag is
-- on; hidden otherwise. No tween, so reduced motion is respected.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local gui = Instance.new("ScreenGui")
gui.Name = "WeatherChip"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -8, 0, 60)
label.Size = UDim2.fromOffset(150, 24)
label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
label.BackgroundTransparency = 0.4
label.TextColor3 = Color3.fromRGB(235, 235, 235)
label.Font = Enum.Font.GothamMedium
label.TextSize = 13
label.Visible = false
label.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label

local function refresh()
	local text = Workspace:GetAttribute("WeatherChip")
	if type(text) == "string" and text ~= "" then
		label.Text = text
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
Workspace:GetAttributeChangedSignal("WeatherChip"):Connect(refresh)
