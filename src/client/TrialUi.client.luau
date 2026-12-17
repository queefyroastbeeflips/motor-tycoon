--!strict
-- C156: time trial prompt. Shows a Start button near a trial's start line and a Finish button once a run is on;
-- the server owns the clock and decides everything. Hidden while the timeTrials flag is off (no TrialLast, and the
-- buttons only act if the server accepts). No tween, so reduced motion is respected.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TrialRuns = require(ReplicatedStorage.Shared.Config.TrialRuns)

local player = Players.LocalPlayer
local action = Remotes.get("TrialAction")

local gui = Instance.new("ScreenGui")
gui.Name = "TrialUi"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -150)
button.Size = UDim2.fromOffset(220, 48)
button.BackgroundColor3 = Color3.fromRGB(40, 90, 60)
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.Font = Enum.Font.GothamBold
button.TextSize = 16
button.Visible = false
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = button

local result = Instance.new("TextLabel")
result.AnchorPoint = Vector2.new(0.5, 1)
result.Position = UDim2.new(0.5, 0, 1, -206)
result.Size = UDim2.fromOffset(260, 28)
result.BackgroundTransparency = 0.4
result.BackgroundColor3 = Color3.fromRGB(20, 24, 30)
result.TextColor3 = Color3.fromRGB(235, 235, 235)
result.Font = Enum.Font.Gotham
result.TextSize = 14
result.Visible = false
result.Parent = gui

local running: string? = nil
local current: string? = nil

local function near(): any
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	for _, t in TrialRuns.LIST do
		local dx, dz = root.Position.X - t.startX, root.Position.Z - t.startZ
		if math.sqrt(dx * dx + dz * dz) <= 50 then
			return t
		end
	end
	return nil
end

local function refresh()
	local last = player:GetAttribute("TrialLast")
	result.Visible = type(last) == "string" and last ~= ""
	result.Text = if type(last) == "string" then last else ""
	if type(last) == "string" and string.sub(last, -3) == "go!" then
		running = last
	elseif running ~= nil then
		running = nil
	end
	local t = near()
	current = if t then t.id else nil
	if running then
		button.Text = "Finish trial"
		button.Visible = true
	elseif t then
		button.Text = "Start: " .. t.name
		button.Visible = true
	else
		button.Visible = false
	end
end

button.Activated:Connect(function()
	if running then
		action:FireServer("finish")
	elseif current then
		action:FireServer("start", current)
	end
end)

player:GetAttributeChangedSignal("TrialLast"):Connect(refresh)
task.spawn(function()
	while true do
		task.wait(0.5)
		refresh()
	end
end)
