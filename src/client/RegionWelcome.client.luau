--!strict
-- G63: a short "Welcome to <region>" banner the first time you drive into a place each session. Display only, no
-- server data and no tween (reduced motion safe). Checks twice a second, nothing per frame.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Regions")
) :: any
local Helper = require(script.Parent:WaitForChild("RegionWelcomeHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local initPal = UiKit.PALETTE

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "RegionWelcome"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 52)
label.Size = UDim2.new(0.8, 0, 0, 36)
label.BackgroundTransparency = 0.35
label.BackgroundColor3 = initPal.INK
label.TextColor3 = initPal.GOLD
label.Font = UiKit.FONTS.BOLD
label.TextSize = 18
label.Visible = false
label.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(420, 36)
limit.Parent = label
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.GOLD
end

UiKit.onPaletteChanged(applyPalette)

local seen: { [string]: boolean } = {}
local shownAt = 0

while true do
	task.wait(0.5)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local region = Regions.at(root.Position.X, root.Position.Z)
		local text = Helper.visit(seen, if region then region.name else nil)
		if text then
			label.Text = text
			label.Visible = true
			shownAt = os.clock()
		end
	end
	if label.Visible and os.clock() - shownAt > 4 then
		label.Visible = false
	end
end
