-- R1: small truck health bar (display only; the server owns Health). Reads the Health attribute of the
-- player's own truck model. Hidden while the player has no truck.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Damage =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Damage"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "DamageHud"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 1)
frame.Position = UDim2.new(0.5, 0, 1, -44)
frame.Size = UDim2.fromOffset(260, 22)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
frame.BackgroundTransparency = 0.25
frame.Visible = false
frame.Parent = gui
local frameCorner = Instance.new("UICorner")
frameCorner.CornerRadius = UDim.new(0, 6)
frameCorner.Parent = frame

local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = Color3.fromRGB(80, 200, 90)
fill.BorderSizePixel = 0
fill.Parent = frame
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 6)
fillCorner.Parent = fill

local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(1, 1)
label.BackgroundTransparency = 1
label.TextColor3 = Color3.new(1, 1, 1)
label.TextScaled = true
label.Font = Enum.Font.GothamMedium
label.Text = "Truck 100"
label.ZIndex = 2
label.Parent = frame

local suffix = "_" .. player.Name
local function findTruck(): Model?
	for _, child in Workspace:GetChildren() do
		if
			child:IsA("Model")
			and child.Name:sub(-#suffix) == suffix
			and child:GetAttribute("Health") ~= nil
		then
			return child
		end
	end
	return nil
end

while true do
	local truck = findTruck()
	local health = if truck then truck:GetAttribute("Health") else nil
	if truck and typeof(health) == "number" then
		frame.Visible = true
		fill.Size = UDim2.fromScale(math.clamp(health / 100, 0, 1), 1)
		fill.BackgroundColor3 = if health < Damage.LOW_HEALTH
			then Color3.fromRGB(220, 70, 60)
			elseif health < 60 then Color3.fromRGB(230, 180, 50)
			else Color3.fromRGB(80, 200, 90)
		label.Text = string.format(
			"Truck %d%s",
			math.floor(health + 0.5),
			if health < Damage.LOW_HEALTH then "  (damaged, repair at the garage)" else ""
		)
	else
		frame.Visible = false
	end
	task.wait(0.4)
end
