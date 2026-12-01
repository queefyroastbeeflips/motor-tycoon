--!strict
-- Client entry point: toast notifications and the shop menu.
-- All state-changing actions go to the server through remotes; the server validates everything.
-- Buttons are large (touch friendly). Input stays on ProximityPrompts, which already map to
-- keyboard (E), gamepad (X) and tap on mobile.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Config = Shared:WaitForChild("Config")
local Shops = require(Config:WaitForChild("Shops"))
local Machines = require(Config:WaitForChild("Machines"))
local Vehicles = require(Config:WaitForChild("Vehicles"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "MotorTycoonUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = playerGui

-- Toast ---------------------------------------------------------------------------------------
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 12)
toast.Size = UDim2.new(0.6, 0, 0, 44)
toast.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
toast.BackgroundTransparency = 0.2
toast.TextColor3 = Color3.new(1, 1, 1)
toast.TextScaled = true
toast.Font = Enum.Font.GothamMedium
toast.Visible = false
toast.Parent = gui
local toastCorner = Instance.new("UICorner")
toastCorner.CornerRadius = UDim.new(0, 8)
toastCorner.Parent = toast

local toastToken = 0
Remotes.get("Notify").OnClientEvent:Connect(function(text: unknown)
	if typeof(text) ~= "string" then
		return
	end
	toastToken += 1
	local mine = toastToken
	toast.Text = text
	toast.Visible = true
	task.delay(3, function()
		if toastToken == mine then
			toast.Visible = false
		end
	end)
end)

-- Shop menu -------------------------------------------------------------------------------------
local shopFrame = Instance.new("Frame")
shopFrame.AnchorPoint = Vector2.new(0.5, 0.5)
shopFrame.Position = UDim2.fromScale(0.5, 0.5)
shopFrame.Size = UDim2.new(0, 380, 0, 360)
shopFrame.BackgroundColor3 = Color3.fromRGB(32, 34, 40)
shopFrame.Visible = false
shopFrame.Parent = gui
local shopCorner = Instance.new("UICorner")
shopCorner.CornerRadius = UDim.new(0, 10)
shopCorner.Parent = shopFrame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 0, 44)
title.Position = UDim2.fromOffset(12, 4)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.TextScaled = true
title.Font = Enum.Font.GothamBold
title.Parent = shopFrame

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(44, 44)
closeButton.Position = UDim2.new(1, -50, 0, 4)
closeButton.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
closeButton.Text = "X"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextScaled = true
closeButton.Parent = shopFrame
closeButton.Activated:Connect(function()
	shopFrame.Visible = false
end)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(8, 56)
list.Size = UDim2.new(1, -16, 1, -64)
list.BackgroundTransparency = 1
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = shopFrame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = list

local function displayName(itemId: string): string
	local machine = Machines[itemId]
	if machine then
		return machine.displayName
	end
	local vehicle = Vehicles[itemId]
	if vehicle then
		return vehicle.displayName
	end
	return itemId
end

local function openShop(shopId: string)
	local shop = Shops[shopId]
	if not shop then
		return
	end
	title.Text = shop.displayName
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for _, item in shop.items do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, 52)
		row.BackgroundColor3 = Color3.fromRGB(46, 49, 58)
		row.Parent = list

		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, -120, 1, 0)
		name.Position = UDim2.fromOffset(8, 0)
		name.BackgroundTransparency = 1
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = Color3.new(1, 1, 1)
		name.TextScaled = true
		name.Font = Enum.Font.Gotham
		local suffix = if item.stock == "Restricted" then " (locked tier)" else ""
		name.Text = string.format("%s%s  -  $%d", displayName(item.itemId), suffix, item.price)
		name.Parent = row

		local buy = Instance.new("TextButton")
		buy.Size = UDim2.fromOffset(100, 40)
		buy.Position = UDim2.new(1, -108, 0, 6)
		buy.BackgroundColor3 = Color3.fromRGB(50, 140, 80)
		buy.Text = "Buy"
		buy.TextColor3 = Color3.new(1, 1, 1)
		buy.TextScaled = true
		buy.Parent = row
		buy.Activated:Connect(function()
			Remotes.get("Purchase"):FireServer(shopId, item.itemId)
		end)
	end
	shopFrame.Visible = true
end

Remotes.get("OpenShop").OnClientEvent:Connect(function(shopId: unknown)
	if typeof(shopId) == "string" then
		openShop(shopId)
	end
end)

print("[MotorTycoon] client started")
