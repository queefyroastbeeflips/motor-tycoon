--!strict
-- C112 Season pass screen. Display only: reads Pass* player attributes (SeasonPassService, flag seasonPass) and sends
-- "claim" on remote PassAction. Press P, or fire PlayerGui.PassUi.TogglePass from a menu (AI_LANES). Premium cells show
-- "needs pass"; there is no purchase here. Reduced motion: instant progress bar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Helper = require(script.Parent:WaitForChild("PassHelper"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local SeasonPass = require(Shared:WaitForChild("Config"):WaitForChild("SeasonPass"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PassUi"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "TogglePass"
toggle.Parent = gui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(460, 400)
frame.BackgroundColor3 = P.INK
frame.BackgroundTransparency = 0.1
frame.Visible = false
frame.Parent = gui
UiKit.fit(frame, 460, 400)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local function label(y: number, h: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -76, 0, h)
	l.Font = UiKit.FONTS.BODY
	l.TextSize = size
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.Parent = frame
	return l
end

local title = label(8, 28, 20, P.GOLD)
local levelText = label(40, 20, 15, P.TEXT)
local countdown = label(60, 18, 13, P.TEXT)

local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(12, 84)
bar.Size = UDim2.new(1, -24, 0, 10)
bar.BackgroundColor3 = P.INK
bar.BorderSizePixel = 0
bar.Parent = frame
local fill = Instance.new("Frame")
fill.BackgroundColor3 = P.GOLD
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(0, 1)
fill.Parent = bar

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -52, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
close.Text = Strings.t("CLOSE")
close.Font = UiKit.FONTS.BODY
close.TextSize = 18
close.Parent = frame

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 104)
list.Size = UDim2.new(1, -24, 1, -116)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = list

-- Text and a symbol carry the state, never colour alone.
local STATE_TEXT = { claimed = "Done", locked = "Locked", premium = "Needs pass", ready = "" }

local function attr(name: string): any
	return player:GetAttribute(name)
end

local function cellButton(parent: Instance, x: number, level: number, track: string, c: Helper.Cell)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromScale(x, 0)
	b.Size = UDim2.new(0.5, -2, 1, 0)
	b.Font = UiKit.FONTS.BODY
	b.TextSize = 12
	b.TextWrapped = true
	b.BackgroundColor3 = P.INK
	b.TextColor3 = if c.state == "ready" then P.GOLD else P.TEXT
	local tag = STATE_TEXT[c.state]
	b.Text = (if track == "free" then "Free " else "Pass ")
		.. c.text
		.. (if tag ~= "" then " [" .. tag .. "]" else " [Claim]")
	b.Active = c.state == "ready"
	b.AutoButtonColor = c.state == "ready"
	b.Parent = parent
	b.Activated:Connect(function()
		if b.Active then
			Remotes.get("PassAction"):FireServer("claim", level, track)
		end
	end)
end

local function render()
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
	levelText.Text = "Level " .. SeasonPass.levelFor(xp) .. " of " .. SeasonPass.MAX_LEVEL
	countdown.Text = Helper.countdown(os.time(), ends)
	local size = UDim2.fromScale(Helper.progress(SeasonPass, xp), 1)
	if Motion.isReduced(player) then
		fill.Size = size
	else
		Motion.tween(fill, TweenInfo.new(0.3), { Size = size })
	end
	for _, row in Helper.rows(SeasonPass, xp, tier, attr("PassPremium") == true, attr("PassClaims")) do
		local item = Instance.new("Frame")
		item.LayoutOrder = row.level
		item.Size = UDim2.new(1, -8, 0, 44)
		item.BackgroundTransparency = 1
		item.Parent = list
		cellButton(item, 0, row.level, "free", row.free)
		cellButton(item, 0.5, row.level, "premium", row.premium)
		local num = Instance.new("TextLabel")
		num.BackgroundTransparency = 1
		num.Size = UDim2.fromOffset(24, 12)
		num.Font = UiKit.FONTS.BODY
		num.TextSize = 11
		num.TextColor3 = P.TEXT
		num.Text = tostring(row.level)
		num.ZIndex = 5
		num.Parent = item
	end
end

local function setOpen(open: boolean)
	frame.Visible = open
	if open then
		render()
	end
end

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
for _, k in { "PassOn", "PassXp", "PassClaims", "PassPremium" } do
	player:GetAttributeChangedSignal(k):Connect(function()
		if frame.Visible then
			render()
		end
	end)
end
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return close
end)
UiKit.enforce(gui)
