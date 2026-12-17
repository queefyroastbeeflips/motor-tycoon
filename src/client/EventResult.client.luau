--!strict
-- C185: event results line (shown 8 s). Display only: reads the EventResult attribute the server publishes
-- while the eventTeamBonus flag is on; hidden otherwise. No tween, so reduced motion is respected.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "EventResult"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -8, 0, 330)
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

local shownAt = 0
local function refresh()
	local board = ReplicatedStorage:GetAttribute("EventResult")
	if type(board) == "string" and board ~= "" then
		label.Text = string.split(board, "|")[1] :: string
		label.Visible = true
		shownAt += 1
		local mine = shownAt
		task.delay(8, function()
			if mine == shownAt then
				label.Visible = false
			end
		end)
	else
		label.Visible = false
	end
end

refresh()
ReplicatedStorage:GetAttributeChangedSignal("EventResult"):Connect(refresh)
