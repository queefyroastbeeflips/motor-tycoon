--!strict
-- C158: one-line Legend quest goal under the HUD. Display only: reads the LegendGoal attribute the server sets while
-- the legendQuest flag is on and tier 3 is reached; hidden when empty. No tween, so reduced motion is respected.
local Players = game:GetService("Players")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local initPal = UiKit.PALETTE

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "LegendGoal"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 36)
label.Size = UDim2.fromOffset(320, 26)
label.BackgroundTransparency = 0.25
label.BackgroundColor3 = initPal.INK
label.TextColor3 = initPal.GOLD
label.Font = UiKit.FONTS.BODY
label.TextSize = UiKit.MIN_READABLE_TEXT
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 6)
local stroke = Instance.new("UIStroke")
stroke.Color = initPal.GOLD
stroke.Thickness = 1
stroke.Transparency = 0.55
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = label
UiKit.enforce(gui)

UiKit.onPaletteChanged(function()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.GOLD
	stroke.Color = pal.GOLD
end)

local function refresh()
	local v = player:GetAttribute("LegendGoal")
	label.Visible = type(v) == "string" and v ~= ""
	label.Text = if type(v) == "string" then v else ""
end

refresh()
player:GetAttributeChangedSignal("LegendGoal"):Connect(refresh)
