--!strict
-- Comeback gift popup (C61). DailyService (flag retention) already pays the bonus and sets the player attribute
-- DailyComeback to the cash amount; this only tells the player and has a Thanks button. Display only, nothing to claim,
-- so closing it never changes money. Reduced motion: no fade-in. Shown once per attribute change.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "ComebackPopup"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Enabled = false
gui.Parent = playerGui

local backdrop = Instance.new("TextButton")
backdrop.Name = "ModalBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundTransparency = 0.45
backdrop.BorderSizePixel = 0
backdrop.AutoButtonColor = false
backdrop.Text = ""
backdrop.Active = true
backdrop.Selectable = false
backdrop.Visible = false
backdrop.ZIndex = 1
backdrop.Parent = gui

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.45)
card.Size = UDim2.fromOffset(340, 170)
card.Visible = false
card.ZIndex = 2
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = card
local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Thickness = 1.5
stroke.Transparency = 0.35
stroke.Parent = card
UiKit.fit(card, 340, 170)
UiKit.enforce(gui)

local function text(
	parent: Instance,
	y: number,
	h: number,
	size: number
): (TextLabel, UITextSizeConstraint)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -24, 0, h)
	l.Font = UiKit.FONTS.BODY
	l.TextScaled = true
	l.TextWrapped = true
	l.TextTruncate = Enum.TextTruncate.AtEnd
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, size)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = l
	l.Parent = parent
	return l, limit
end

local title, titleLimit = text(card, 12, 34, 26)
title.Text = Strings.t("COMEBACK_TITLE")
local body, bodyLimit = text(card, 52, 60, 18)
local ok = Instance.new("TextButton")
ok.Size = UDim2.fromOffset(140, 44)
ok.AnchorPoint = Vector2.new(0.5, 1)
ok.Position = UDim2.new(0.5, 0, 1, -12)
ok.Font = UiKit.FONTS.BODY
ok.TextSize = 20
ok.Text = Strings.t("COMEBACK_OK")
ok.Parent = card
local okCorner = Instance.new("UICorner")
okCorner.CornerRadius = UDim.new(0, 8)
okCorner.Parent = ok
UiKit.wireFeedback(ok)

local function applyTextScale()
	local scale = UiKit.textScale()
	local extraH = math.round((scale - 1) * 90)
	local titleH = math.max(34, UiKit.fontSize(26) + 2)
	titleLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	titleLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(26))
	title.Size = UDim2.new(1, -24, 0, titleH)
	bodyLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	bodyLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))
	body.Position = UDim2.fromOffset(12, 16 + titleH)
	body.Size = UDim2.new(1, -24, 0, 56 + math.round((scale - 1) * 56))
	ok.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(20))
	UiKit.fit(card, 340, 170 + extraH)
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	card.BackgroundColor3 = pal.INK
	stroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	body.TextColor3 = pal.TEXT
	ok.BackgroundColor3 = pal.GOLD
	ok.TextColor3 = pal.ON_GOLD
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

local activeSlideTween: Tween? = nil
local tweenToken = 0

local function cancelSlideTween()
	tweenToken += 1
	if activeSlideTween then
		activeSlideTween:Cancel()
		activeSlideTween = nil
	end
end

local lastExternalFocus: GuiObject? = nil

card:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.Enabled = card.Visible
	backdrop.Visible = card.Visible
	if card.Visible then
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(card) then
			lastExternalFocus = currentSel
		end
	else
		cancelSlideTween()
		card.Position = UDim2.fromScale(0.5, 0.45)
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		if restoreTarget then
			task.defer(function()
				if
					not card.Visible
					and restoreTarget.Parent
					and restoreTarget:IsDescendantOf(playerGui)
					and (
						GuiService.SelectedObject == nil
						or GuiService.SelectedObject:IsDescendantOf(card)
					)
				then
					GuiService.SelectedObject = restoreTarget
				end
			end)
		end
	end
end)

backdrop.Activated:Connect(function()
	card.Visible = false
end)

player:GetAttributeChangedSignal("Setting_reducedMotion"):Connect(function()
	if Motion.isReduced(player) then
		cancelSlideTween()
		card.Position = UDim2.fromScale(0.5, 0.45)
	end
end)

ok.Activated:Connect(function()
	card.Visible = false
end)

UiKit.focusOnOpen(card, function()
	return ok
end)
UiKit.closeOnB(card)

local function show()
	local amount = player:GetAttribute("DailyComeback")
	if typeof(amount) ~= "number" or amount <= 0 then
		return
	end
	cancelSlideTween()
	body.Text = Strings.fmt("COMEBACK_BODY", UiKit.money(amount))
	gui.Enabled = true
	card.Visible = true
	if Motion.isReduced(player) then
		card.Position = UDim2.fromScale(0.5, 0.45)
	else
		card.Position = UDim2.fromScale(0.5, 0.35)
		tweenToken += 1
		local myToken = tweenToken
		activeSlideTween = Motion.tween(
			card,
			TweenInfo.new(0.3),
			{ Position = UDim2.fromScale(0.5, 0.45) },
			{
				player = player,
				onComplete = function()
					if tweenToken == myToken then
						activeSlideTween = nil
					end
				end,
			}
		)
	end
end

player:GetAttributeChangedSignal("DailyComeback"):Connect(show)
show()
