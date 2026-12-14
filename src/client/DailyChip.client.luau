--!strict
-- Small streak chip, top-left under the HUD: "Daily streak 3 (best 5) - next +$125". Display only: the server
-- sets the DailyStreak / DailyBest / DailyNext player attributes and pays the reward.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "DailyChip"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0, 0)
label.Position = UDim2.fromOffset(12, 205) -- under the chat buttons, clear of the bottom button row
label.Size = UDim2.fromOffset(252, 30)
label.BackgroundColor3 = UiTheme.COLOR.PanelBg
label.BackgroundTransparency = 0.08
label.TextColor3 = UiTheme.COLOR.Amber
label.Font = UiTheme.FONT.Heading
label.TextSize = 13
label.Visible = false
UiTheme.markStyled(label)
UiTheme.corner(label, 8)
UiTheme.stroke(label, UiTheme.COLOR.Amber, 1.1, 0.45)
label.Parent = gui
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.Parent = label
local showing = false
local function layout()
	local height = gui.AbsoluteSize.Y
	if height <= 0 then
		local camera = workspace.CurrentCamera
		height = if camera then camera.ViewportSize.Y else 600
	end
	-- Keep the detached chip off short touch layouts. Stats always carries the same streak information.
	local shortTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch and height < 500
	label.Visible = showing and not shortTouch
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
UiKit.watchViewport(layout)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label

local shownAt = 0

local function update()
	local streak = player:GetAttribute("DailyStreak")
	if typeof(streak) ~= "number" or streak <= 0 then
		showing = false
		layout()
		return
	end
	local best = player:GetAttribute("DailyBest")
	local nextCash = player:GetAttribute("DailyNext")
	label.Text = string.format(
		"Daily streak %d (best %d) - next +$%d",
		streak,
		if typeof(best) == "number" then best else streak,
		if typeof(nextCash) == "number" then nextCash else 0
	)
	showing = true
	layout()
	-- The Stats panel keeps the streak and next reward available after the chip clears.
	shownAt += 1
	local mine = shownAt
	task.delay(12, function()
		if shownAt == mine then
			showing = false
			layout()
		end
	end)
end

for _, name in { "DailyStreak", "DailyBest", "DailyNext" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
update()
