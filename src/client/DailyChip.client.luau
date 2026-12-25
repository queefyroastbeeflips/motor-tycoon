--!strict
-- Small streak chip, top-left under the HUD: "Daily streak 3 (best 5) - next +$125". Display only: the server
-- sets the DailyStreak / DailyBest / DailyNext player attributes and pays the reward.
local Players = game:GetService("Players")

local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local initPal = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "DailyChip"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0, 0)
label.Position = UDim2.fromOffset(12, 205) -- under the chat buttons, clear of the bottom button row
label.Size = UDim2.fromOffset(230, 26)
label.BackgroundColor3 = initPal.INK
label.BackgroundTransparency = 0.25
label.TextColor3 = initPal.GOLD
label.Font = UiKit.FONTS.BODY
label.TextScaled = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Visible = false
label.Parent = gui
local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 6)
padding.PaddingRight = UDim.new(0, 6)
padding.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MaxTextSize = 14
textLimit.MinTextSize = UiKit.MIN_READABLE_TEXT
textLimit.Parent = label
-- Short phone screens: move up so this stays clear of the bottom button row (planner Q29).
do
	local Workspace = game:GetService("Workspace")
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if not camera then
			return
		end
		local function layout()
			local view = camera.ViewportSize
			local narrow = view.X < 520
			local chipW = if narrow then math.clamp(view.X - 200, 130, 230) else 230
			label.Size = UDim2.fromOffset(chipW, 26)
			label.Position = UDim2.fromOffset(12, if view.Y < 500 then 204 else 205)
		end
		sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label

local shownAt = 0

local function update()
	local streak = player:GetAttribute("DailyStreak")
	if typeof(streak) ~= "number" or streak <= 0 then
		label.Visible = false
		return
	end
	local best = player:GetAttribute("DailyBest")
	local nextCash = player:GetAttribute("DailyNext")
	label.Text = Strings.fmt(
		"DAILY_CHIP_FMT",
		streak,
		if typeof(best) == "number" then best else streak,
		if typeof(nextCash) == "number" then nextCash else 0
	)
	label.Visible = true
	-- Clean screen: the chip says its piece for a few seconds, then gets out of the way (the Stats panel has the numbers).
	shownAt += 1
	local mine = shownAt
	task.delay(12, function()
		if shownAt == mine then
			label.Visible = false
		end
	end)
end

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.GOLD
end

UiKit.onPaletteChanged(applyPalette)

for _, name in { "DailyStreak", "DailyBest", "DailyNext" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
update()
