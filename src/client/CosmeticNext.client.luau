--!strict
-- C159: one-line next free paint goal (same pattern as CosmeticNext) under the HUD. Display only: reads the CosmeticNext attribute the server sets while
-- the cosmeticTrack flag is on; hidden when empty. No tween, so reduced motion is respected.
local Players = game:GetService("Players")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "CosmeticNext"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 62)
label.Size = UDim2.fromOffset(320, 24)
label.BackgroundTransparency = 0.25
label.BackgroundColor3 = P.INK
label.TextColor3 = P.INFO_TEXT
label.Font = UiKit.FONTS.BODY
label.TextSize = UiKit.fontSize(13)
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 6)
local stroke = Instance.new("UIStroke")
stroke.Color = P.BLUE
stroke.Thickness = 1
stroke.Transparency = 0.55
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = label

local function refresh()
	local v = player:GetAttribute("CosmeticNext")
	label.Visible = type(v) == "string" and v ~= ""
	label.Text = if type(v) == "string" then v else ""
end

refresh()
player:GetAttributeChangedSignal("CosmeticNext"):Connect(refresh)
