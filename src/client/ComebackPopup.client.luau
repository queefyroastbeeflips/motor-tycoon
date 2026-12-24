--!strict
-- Comeback gift popup (C61). DailyService (flag retention) already pays the bonus and sets the player attribute
-- DailyComeback to the cash amount; this only tells the player and has a Thanks button. Display only, nothing to claim,
-- so closing it never changes money. Reduced motion: no fade-in. Shown once per attribute change.
local Players = game:GetService("Players")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "ComebackPopup"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Enabled = false
gui.Parent = playerGui

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.45)
card.Size = UDim2.fromOffset(340, 170)
card.BackgroundColor3 = P.INK
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = card
local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = P.GOLD
stroke.Thickness = 1.5
stroke.Transparency = 0.35
stroke.Parent = card
UiKit.fit(card, 340, 170)
UiKit.enforce(gui)

local function text(parent: Instance, y: number, h: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -24, 0, h)
	l.Font = UiKit.FONTS.BODY
	l.TextScaled = true
	l.TextWrapped = true
	l.TextColor3 = color
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.MinTextSize = 12
	limit.Parent = l
	l.Parent = parent
	return l
end

local title = text(card, 12, 34, 26, P.GOLD)
title.Text = Strings.t("COMEBACK_TITLE")
local body = text(card, 52, 60, 18, P.TEXT)
local ok = Instance.new("TextButton")
ok.Size = UDim2.fromOffset(140, 44)
ok.AnchorPoint = Vector2.new(0.5, 1)
ok.Position = UDim2.new(0.5, 0, 1, -12)
ok.BackgroundColor3 = P.GOLD
ok.TextColor3 = P.INK
ok.Font = UiKit.FONTS.BODY
ok.TextSize = 20
ok.Text = Strings.t("COMEBACK_OK")
ok.Parent = card
local okCorner = Instance.new("UICorner")
okCorner.CornerRadius = UDim.new(0, 8)
okCorner.Parent = ok
UiKit.wireFeedback(ok)

ok.Activated:Connect(function()
	gui.Enabled = false
end)

local function show()
	local amount = player:GetAttribute("DailyComeback")
	if typeof(amount) ~= "number" or amount <= 0 then
		return
	end
	body.Text = Strings.fmt("COMEBACK_BODY", UiKit.money(amount))
	gui.Enabled = true
	if Motion.isReduced(player) then
		card.Position = UDim2.fromScale(0.5, 0.45)
	else
		card.Position = UDim2.fromScale(0.5, 0.35)
		Motion.tween(card, TweenInfo.new(0.3), { Position = UDim2.fromScale(0.5, 0.45) })
	end
	UiKit.focusOnOpen(card, function()
		return ok
	end)
	UiKit.closeOnB(card)
end

player:GetAttributeChangedSignal("DailyComeback"):Connect(show)
show()
