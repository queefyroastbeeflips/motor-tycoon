--- C112 Season pass screen UI (wrapper around PassUi for consistency)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Helper = require(script.Parent:WaitForChild("PassHelper"))

local player = Players.LocalPlayer
local playerGui = game:GetService("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "SeasonPassWrapper"
gui.ResetOnSpawn = false
gui.Parent = playerGui

UiKit.fit(gui, 450, 500)
local close = Instance.new("TextButton")
close.Text = "X"
close.Size = UDim2.fromOffset(24, 24)
close.Position = UDim2.fromScale(1, 1)
close.BackgroundColor3 = P.INK
close.BackgroundTransparency = 0.5
close.Font = UiKit.FONTS.BODY
close.TextSize = 14
close.FontColor3 = P.TEXT
close.Parent = gui

UiKit.focusOnOpen(gui, function()
	return closeBtn
end)

UiKit.closeOnB(gui)

local closeBtn = Instance.new("TextButton")
closeBtn.Text = "X"
closeBtn.Size = UDim2.fromOffset(24, 24)
closeBtn.Position = UDim2.fromScale(1, 1)
closeBtn.BackgroundColor3 = P.INK
closeBtn.BackgroundTransparency = 0.5
closeBtn.Font = UiKit.FONTS.BODY
closeBtn.TextSize = 14
closeBtn.FontColor3 = P.TEXT
closeBtn.Parent = gui

closeBtn.Activated:Connect(function()
	gui:SetVisible(false)
end)

local UserInputService = game:GetService("UserInputService")
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.Escape then
		gui:SetVisible(false)
	end
end)

UiKit.enforce(gui)

-- This is a wrapper panel that references PassUi for the actual content
-- The real Season pass logic is in PassUi.client.luau which has the full implementation
