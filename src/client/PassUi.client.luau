--!strict
-- C112 Season pass screen. Display only: reads Pass* player attributes (SeasonPassService, flag seasonPass) and sends
-- "claim" on remote PassAction. Press P, or fire PlayerGui.PassUi.TogglePass from a menu (AI_LANES). Premium cells show
-- "needs pass"; there is no purchase here. Reduced motion: instant progress bar.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("PassHelper"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local SeasonPass = require(Shared:WaitForChild("Config"):WaitForChild("SeasonPass"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PassUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "TogglePass"
toggle.Parent = gui

local backdrop = Instance.new("Frame")
backdrop.Name = "ModalBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = UiKit.PALETTE.INK
backdrop.BackgroundTransparency = 0.45
backdrop.BorderSizePixel = 0
backdrop.Active = true
backdrop.Selectable = false
backdrop.Visible = false
backdrop.ZIndex = 4
backdrop.Parent = gui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(460, 400)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
UiKit.fit(frame, 460, 400)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame
local frameStroke = Instance.new("UIStroke")
frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
frameStroke.Color = UiKit.PALETTE.GOLD
frameStroke.Thickness = 1.5
frameStroke.Transparency = 0.35
frameStroke.Parent = frame
local panelScale = Instance.new("UIScale")
panelScale.Name = "PanelScale"
panelScale.Scale = 1
panelScale.Parent = frame

local function label(y: number, h: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -76, 0, h)
	l.Font = UiKit.FONTS.BODY
	l.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(size))
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.Parent = frame
	return l
end

local title = label(8, 28, 20, UiKit.PALETTE.GOLD)
local levelText = label(40, 20, 15, UiKit.PALETTE.TEXT)
local countdown = label(60, 20, 14, UiKit.PALETTE.MUTED)

local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(12, 84)
bar.Size = UDim2.new(1, -24, 0, 10)
bar.BackgroundColor3 = UiKit.PALETTE.TRACK
bar.BorderSizePixel = 0
bar.ClipsDescendants = true
bar.Parent = frame
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(1, 0)
barCorner.Parent = bar
local fill = Instance.new("Frame")
fill.BackgroundColor3 = UiKit.PALETTE.GOLD
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(0, 1)
fill.Parent = bar
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -52, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
close.BackgroundColor3 = UiKit.PALETTE.RED
close.TextColor3 = UiKit.PALETTE.TEXT
close.BorderSizePixel = 0
close.Text = Strings.t("CLOSE")
close.Font = UiKit.FONTS.BODY
close.TextSize = UiKit.fontSize(18)
close.Parent = frame
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = close
UiKit.wireFeedback(close, "click")

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 104)
list.Size = UDim2.new(1, -24, 1, -116)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Selectable = false
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
ShopCardHelper.connectScrollIntoView(list, false, 8)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingBottom = UDim.new(0, 12)
listPad.Parent = list

-- Text and a symbol carry the state, never colour alone.
local STATE_KEYS: { [string]: string } = {
	claimed = "PASS_CLAIMED",
	locked = "LOCKED",
	premium = "PASS_NEEDS_PASS",
	ready = "PASS_CLAIM",
}

local function attr(name: string): any
	return player:GetAttribute(name)
end

local firstReady: GuiButton? = nil
local readyButtons: { GuiObject } = {}

local function cellButton(
	parent: Instance,
	pos: UDim2,
	level: number,
	track: string,
	c: Helper.Cell
)
	local pal = UiKit.PALETTE
	local isPremium = track == "premium"
	local hasReward = IconSheet.hasSeasonReward(level, isPremium, c.bolts, c.coins)
	local iconKey = IconSheet.keyForSeasonReward(level, isPremium, c.bolts, c.coins)
	local locked = c.state == "locked" or c.state == "premium"

	local bodyPx = UiKit.enforceMinBodyText(UiKit.fontSize(14))
	local b = Instance.new("TextButton")
	b.Position = pos
	b.Size = UDim2.new(0.5, -3, 1, 0)
	b.Font = UiKit.FONTS.BODY
	b.TextSize = bodyPx
	b.Text = ""
	b.BorderSizePixel = 0
	b.BackgroundColor3 = if c.state == "ready"
		then pal.ROW_ACTIVE
		elseif c.state == "claimed" then pal.ROW
		else pal.INK
	local textColor = if c.state == "ready"
		then pal.GOLD
		elseif c.state == "claimed" then pal.TEXT
		else pal.MUTED
	b.TextColor3 = textColor
	b:SetAttribute("RewardIcon", if hasReward then iconKey else "")
	b.Active = c.state == "ready"
	b.Selectable = c.state == "ready"
	b.AutoButtonColor = c.state == "ready"
	b.Parent = parent
	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 6)
	bCorner.Parent = b
	local bStroke = Instance.new("UIStroke")
	bStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bStroke.Thickness = 1.5
	bStroke.Color = if c.state == "ready"
		then pal.GOLD
		elseif c.state == "claimed" then pal.GREEN
		else pal.ROW
	bStroke.Transparency = if c.state == "ready" then 0.1 else 0.3
	bStroke.Parent = b

	if hasReward then
		local iconAccent = if c.state == "ready"
			then pal.GOLD
			elseif c.state == "claimed" then pal.GREEN
			else pal.MUTED
		IconSheet.createIconBadge(b, iconKey, 30, UDim2.new(0, 5, 0.5, -15), iconAccent, locked)
	end

	local trackLabel = if track == "free"
		then Strings.t("PASS_TRACK_FREE")
		else Strings.t("PASS_TRACK_COSMETIC")
	local stateWord = Strings.t(STATE_KEYS[c.state] or "LOCKED")
	local textX = if hasReward then 40 else 8
	local rewardLabel = Instance.new("TextLabel")
	rewardLabel.Name = "RewardLabel"
	rewardLabel.BackgroundTransparency = 1
	rewardLabel.Position = UDim2.fromOffset(textX, 2)
	rewardLabel.Size = UDim2.new(1, -(textX + 4), 1, -4)
	rewardLabel.Font = UiKit.FONTS.BODY
	rewardLabel.TextSize = bodyPx
	rewardLabel.TextScaled = true
	rewardLabel.TextWrapped = true
	rewardLabel.TextTruncate = Enum.TextTruncate.AtEnd
	rewardLabel.TextXAlignment = Enum.TextXAlignment.Left
	rewardLabel.TextColor3 = textColor
	rewardLabel.Text = trackLabel .. " " .. c.text .. " [" .. stateWord .. "]"
	rewardLabel.Parent = b
	local rewardLimit = Instance.new("UITextSizeConstraint")
	rewardLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	rewardLimit.MaxTextSize = bodyPx
	rewardLimit.Parent = rewardLabel

	if c.state == "ready" then
		if not firstReady then
			firstReady = b
		end
		table.insert(readyButtons, b)
		UiKit.wireFeedback(b, "click")
		b.Activated:Connect(function()
			Remotes.get("PassAction"):FireServer("claim", level, track)
		end)
	end
end

local function render()
	firstReady = nil
	table.clear(readyButtons)
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if attr("PassOn") ~= true then
		title.Text = Strings.t("PASS_LOCKED")
		levelText.Text, countdown.Text = "", ""
		fill.Size = UDim2.fromScale(0, 1)
		return
	end
	title.Text = Strings.t("PASS_TITLE")
	local xp = if typeof(attr("PassXp")) == "number" then attr("PassXp") else 0
	local tier = if typeof(attr("PassTier")) == "number" then attr("PassTier") else 1
	local ends = if typeof(attr("PassWeekEnds")) == "number"
		then attr("PassWeekEnds")
		else os.time()
	levelText.Text = Strings.t("PASS_LEVEL")
		.. " "
		.. SeasonPass.levelFor(xp)
		.. " / "
		.. SeasonPass.MAX_LEVEL
	countdown.Text = Helper.countdown(os.time(), ends)
	local size = UDim2.fromScale(Helper.progress(SeasonPass, xp), 1)
	if Motion.isReduced(player) then
		fill.Size = size
	else
		Motion.tween(fill, TweenInfo.new(0.3), { Size = size }, { player = player })
	end
	local pal = UiKit.PALETTE
	local bodyPx = UiKit.enforceMinBodyText(UiKit.fontSize(14))
	local rowH = math.max(62, bodyPx * 4 + 16)
	local numW = math.max(26, bodyPx + 8)
	for _, row in Helper.rows(SeasonPass, xp, tier, attr("PassPremium") == true, attr("PassClaims")) do
		local item = Instance.new("Frame")
		item.LayoutOrder = row.level
		item.Size = UDim2.new(1, -8, 0, rowH)
		item.BackgroundColor3 = pal.CARD
		item.BorderSizePixel = 0
		item.Parent = list
		local itemCorner = Instance.new("UICorner")
		itemCorner.CornerRadius = UDim.new(0, 8)
		itemCorner.Parent = item
		local itemStroke = Instance.new("UIStroke")
		itemStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		itemStroke.Color = pal.ROW
		itemStroke.Thickness = 1
		itemStroke.Transparency = 0.35
		itemStroke.Parent = item

		local num = Instance.new("TextLabel")
		num.BackgroundTransparency = 1
		num.Position = UDim2.fromOffset(4, 4)
		num.Size = UDim2.new(0, numW, 1, -8)
		num.Font = UiKit.FONTS.BOLD
		num.TextSize = bodyPx
		num.TextColor3 = pal.GOLD
		num.Text = tostring(row.level)
		num.ZIndex = 5
		num.Parent = item

		local cells = Instance.new("Frame")
		cells.Position = UDim2.fromOffset(numW + 6, 4)
		cells.Size = UDim2.new(1, -(numW + 12), 1, -8)
		cells.BackgroundTransparency = 1
		cells.Parent = item
		cellButton(cells, UDim2.fromScale(0, 0), row.level, "free", row.free)
		cellButton(cells, UDim2.new(0.5, 3, 0, 0), row.level, "premium", row.premium)
	end
	UiKit.wireFocusOrder(readyButtons, 2, false)
	if #readyButtons > 0 then
		close.NextSelectionDown = readyButtons[1] :: any
		for idx = 1, math.min(2, #readyButtons) do
			readyButtons[idx].NextSelectionUp = close
		end
	else
		close.NextSelectionDown = close
	end
end

local lastExternalFocus: GuiObject? = nil

local function setOpen(open: boolean)
	if open then
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(frame) then
			lastExternalFocus = currentSel
		end
	end
	frame.Visible = open
	if open then
		list.CanvasPosition = Vector2.zero
		render()
		if not Motion.isReduced(player) then
			panelScale.Scale = 0.96
			Motion.tween(
				panelScale,
				TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Scale = 1 },
				{ player = player }
			)
		else
			panelScale.Scale = 1
		end
	else
		panelScale.Scale = 1
	end
end

frame:GetPropertyChangedSignal("Visible"):Connect(function()
	backdrop.Visible = frame.Visible
	if not frame.Visible then
		panelScale.Scale = 1
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		if restoreTarget then
			task.defer(function()
				if
					not frame.Visible
					and restoreTarget.Parent
					and restoreTarget:IsDescendantOf(playerGui)
					and (
						GuiService.SelectedObject == nil
						or GuiService.SelectedObject:IsDescendantOf(frame)
					)
				then
					GuiService.SelectedObject = restoreTarget
				end
			end)
		end
	end
end)

toggle.Event:Connect(function()
	setOpen(not frame.Visible)
end)
close.Activated:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.P then
		setOpen(not frame.Visible)
	end
end)
for _, k in { "PassOn", "PassXp", "PassClaims", "PassPremium", "PassWeekEnds" } do
	player:GetAttributeChangedSignal(k):Connect(function()
		if frame.Visible then
			render()
		end
	end)
end
local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	levelText.TextColor3 = pal.TEXT
	countdown.TextColor3 = pal.MUTED
	bar.BackgroundColor3 = pal.TRACK
	fill.BackgroundColor3 = pal.GOLD
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	if frame.Visible then
		render()
	end
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return if firstReady and firstReady.Parent and firstReady.Visible then firstReady else close
end)
UiKit.enforce(gui)

local function applyTextScale()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	title.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(20))
	levelText.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(15))
	countdown.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(14))
	close.TextSize = UiKit.enforceMinBodyText(UiKit.fontSize(18))
	local topPad = if short then 6 else 8
	local titleH = math.max(28, title.TextSize + 6)
	local lvlH = math.max(20, levelText.TextSize + 4)
	local cntH = math.max(20, countdown.TextSize + 4)
	title.Position = UDim2.fromOffset(12, topPad)
	title.Size = UDim2.new(1, -76, 0, titleH)
	close.Position = UDim2.new(1, -52, 0, topPad)
	levelText.Position = UDim2.fromOffset(12, topPad + titleH + 2)
	levelText.Size = UDim2.new(1, -76, 0, lvlH)
	countdown.Position = UDim2.fromOffset(12, topPad + titleH + 2 + lvlH)
	countdown.Size = UDim2.new(1, -24, 0, cntH)
	local barY = topPad + titleH + 2 + lvlH + cntH + (if short then 2 else 4)
	bar.Position = UDim2.fromOffset(12, barY)
	local listTop = math.max(if short then 96 else 104, barY + 18)
	list.Position = UDim2.fromOffset(12, listTop)
	list.Size = UDim2.new(1, -24, 1, -(listTop + (if short then 8 else 12)))
	if frame.Visible then
		render()
	end
end
do
	local viewConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if viewConn then
			viewConn:Disconnect()
			viewConn = nil
		end
		if camera then
			viewConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyTextScale)
		end
		applyTextScale()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
