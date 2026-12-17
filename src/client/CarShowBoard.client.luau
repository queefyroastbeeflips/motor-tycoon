--!strict
-- C155: small Car Show board (top garages). Display only: reads the CarShowBoard attribute the server publishes
-- while the carShow flag is on; hidden otherwise. No tween, so reduced motion is respected.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "CarShowBoard"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -8, 0, 120)
label.Size = UDim2.fromOffset(190, 110)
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
	local board = ReplicatedStorage:GetAttribute("CarShowBoard")
	if type(board) == "string" and board ~= "" then
		label.Text = "Car Show" .. string.char(10) .. board
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
ReplicatedStorage:GetAttributeChangedSignal("CarShowBoard"):Connect(refresh)
