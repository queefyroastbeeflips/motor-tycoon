--!strict
-- C153: one-line banner for the weekly happening. Display only: reads the attributes HappeningsService publishes
-- on ReplicatedStorage; hidden while the happenings flag is off. No tween, so reduced motion is respected.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Helper = require(script.Parent:WaitForChild("HappeningHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local initPal = UiKit.PALETTE

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "HappeningBanner"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 4)
label.Size = UDim2.new(0.9, 0, 0, 40)
label.SizeConstraint = Enum.SizeConstraint.RelativeXY
label.BackgroundTransparency = 0.4
label.BackgroundColor3 = initPal.INK
label.TextColor3 = initPal.TEXT
label.Font = UiKit.FONTS.BODY
label.TextSize = 14
label.TextWrapped = true
label.Visible = false
label.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(520, 40)
limit.Parent = label
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.TEXT
end

UiKit.onPaletteChanged(applyPalette)

local function refresh()
	local text = Helper.bannerText(
		ReplicatedStorage:GetAttribute("HappeningName"),
		ReplicatedStorage:GetAttribute("HappeningLine"),
		ReplicatedStorage:GetAttribute("HappeningEndsAt"),
		os.time()
	)
	label.Text = text or ""
	label.Visible = text ~= nil
end

refresh()
for _, name in { "HappeningName", "HappeningLine", "HappeningEndsAt" } do
	ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
end
