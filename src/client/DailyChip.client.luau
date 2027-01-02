--!strict
-- Small streak chip, top-left under the HUD: "Daily streak 3 (best 5) - next +$125". Display only: the server
-- sets the DailyStreak / DailyBest / DailyNext player attributes and pays the reward.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "DailyChip"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.Name = "DailyChipLabel"
label.AnchorPoint = Vector2.new(0, 0)
label.Position = UDim2.fromOffset(12, 205) -- under the chat buttons, clear of the bottom button row
label.Size = UDim2.fromOffset(230, 30)
label.BackgroundColor3 = UiKit.PALETTE.INK
label.BackgroundTransparency = 0.25
label.TextColor3 = UiKit.PALETTE.GOLD
label.Font = UiKit.FONTS.BODY
label.TextScaled = true
label.TextWrapped = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Active = false
label.Selectable = false
label.Visible = false
label.Parent = gui
local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = UiKit.PALETTE.GOLD
stroke.Thickness = 1
stroke.Transparency = 0.55
stroke.Parent = label
local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 8)
padding.PaddingRight = UDim.new(0, 8)
padding.PaddingTop = UDim.new(0, 3)
padding.PaddingBottom = UDim.new(0, 3)
padding.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.Parent = label
-- Responsive phone & PreferredTextSize layout: stays clear of right boards, RegionWelcome, DriveHud, and HudBar.
do
	local sizeConn: RBXScriptConnection? = nil
	local function layout()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local scale = math.clamp(UiKit.textScale(), 1, 1.4)
		local maxPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
		textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		textLimit.MaxTextSize = maxPx
		label.TextSize = maxPx
		if view.X < 520 then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local chipW = math.clamp(view.X - 200, 130, 158)
			local chipH = math.clamp(UiKit.fontSize(36), 38, 52)
			label.Size = UDim2.fromOffset(chipW, chipH)
			label.Position = UDim2.fromOffset(leftMargin, 205)
		elseif view.Y < 500 then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local chipW = math.clamp(view.X - leftMargin - 418, 180, 200)
			local chipH = math.clamp(UiKit.fontSize(32), 42, 46)
			label.Size = UDim2.fromOffset(chipW, chipH)
			label.Position = UDim2.fromOffset(leftMargin, 198)
		else
			local maxW = math.clamp(math.floor(230 * scale + 0.5), 230, 322)
			local chipW = if view.X < 700
				then math.clamp(view.X - 12 - 14 - 200 - 12, 180, maxW)
				else maxW
			local chipH = math.max(30, UiKit.fontSize(26))
			label.Size = UDim2.fromOffset(chipW, chipH)
			label.Position = UDim2.fromOffset(12, 205)
		end
	end
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		end
		layout()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(layout)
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
	stroke.Color = pal.GOLD
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

for _, name in { "DailyStreak", "DailyBest", "DailyNext" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
update()
