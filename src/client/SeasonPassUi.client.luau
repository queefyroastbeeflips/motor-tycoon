--!strict
-- C112 Season pass 1 screen. Display only: the server (SeasonPassService, flag seasonPass) publishes the Pass*
-- player attributes and validates every claim; nothing is shown while the flag is off. Press J, or fire the
-- "ToggleSeasonPass" BindableEvent in PlayerGui from the garage menu (request in AI_LANES).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Helper = require(script.Parent:WaitForChild("PassHelper"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SeasonPass = require(Shared:WaitForChild("Config"):WaitForChild("SeasonPass"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "SeasonPassUi"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleSeasonPass"
toggle.Parent = gui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(440, 420)
frame.BackgroundColor3 = P.INK
frame.BackgroundTransparency = 0.1
frame.Visible = false
frame.Parent = gui
UiKit.fit(frame, 440, 420)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local function label(parent: Instance, y: number, h: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(12, y)
	l.Size = UDim2.new(1, -24, 0, h)
	l.Font = UiKit.FONTS.BODY
	l.TextSize = size
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.Parent = parent
	return l
end

local title = label(frame, 8, 28, 20, P.GOLD)
title.Size = UDim2.new(1, -64, 0, 28)
title.Text = Strings.t("PASS_TITLE")

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -52, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
close.Text = Strings.t("CLOSE")
close.Font = UiKit.FONTS.BODY
close.TextSize = 18
close.Parent = frame

local levelText = label(frame, 40, 20, 15, P.TEXT)
local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(12, 64)
bar.Size = UDim2.new(1, -24, 0, 10)
bar.BackgroundColor3 = P.INK
bar.BorderSizePixel = 0
bar.Parent = frame
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = P.GOLD
fill.BorderSizePixel = 0
fill.Parent = bar
local countdown = label(frame, 78, 18, 13, P.TEXT)

local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(12, 102)
list.Size = UDim2.new(1, -24, 1, -110)
list.CanvasSize = UDim2.fromOffset(0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 6
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = list

local function num(name: string): number
	local v = player:GetAttribute(name)
	return if typeof(v) == "number" then v else 0
end

-- One reward cell: reward text plus a state word, never colour alone (colorblind-safe).
local function cell(parent: Instance, x: number, track: string, level: number, c: Helper.Cell)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromScale(x, 0)
	b.Size = UDim2.new(0.5, -3, 1, 0)
	b.BackgroundColor3 = P.INK
	b.BackgroundTransparency = 0.3
	b.Font = UiKit.FONTS.BODY
	b.TextSize = 13
	b.TextColor3 = if c.state == "ready" then P.GOLD else P.TEXT
	local word = if c.state == "ready"
		then Strings.t("PASS_CLAIM")
		elseif c.state == "claimed" then Strings.t("PASS_CLAIMED")
		elseif c.state == "premium" then "Needs pass"
		else "Locked"
	b.Text = track .. ": " .. c.text .. "  [" .. word .. "]"
	b.Parent = parent
	if c.state == "ready" then
		b.Activated:Connect(function()
			Remotes.get("PassAction")
				:FireServer("claim", level, if track == "Free" then "free" else "premium")
		end)
	else
		b.AutoButtonColor = false
	end
end

local function render()
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if player:GetAttribute("PassOn") ~= true then
		title.Text = Strings.t("PASS_LOCKED")
		levelText.Text = ""
		countdown.Text = ""
		return
	end
	title.Text = Strings.t("PASS_TITLE")
	local xp = num("PassXp")
	local level = SeasonPass.levelFor(xp)
	local pct = Helper.progress(SeasonPass, xp)
	levelText.Text = Strings.t("PASS_LEVEL")
		.. " "
		.. level
		.. " / "
		.. SeasonPass.MAX_LEVEL
		.. "  -  "
		.. math.floor(pct * 100)
		.. "%"
	countdown.Text = Helper.countdown(os.time(), num("PassWeekEnds"))
	-- the bar snaps (no tween), so reduced motion is respected by construction
	fill.Size = UDim2.fromScale(pct, 1)
	local claims = player:GetAttribute("PassClaims")
	local rows = Helper.rows(
		SeasonPass,
		xp,
		num("PassTier"),
		player:GetAttribute("PassPremium") == true,
		claims :: any
	)
	for _, row in rows do
		local item = Instance.new("Frame")
		item.LayoutOrder = row.level
		item.Size = UDim2.new(1, 0, 0, 44)
		item.BackgroundTransparency = 1
		item.Parent = list
		cell(item, 0, "Free", row.level, row.free)
		cell(item, 0.5, "Cosmetic", row.level, row.premium)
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
	if not processed and input.KeyCode == Enum.KeyCode.J then
		setOpen(not frame.Visible)
	end
end)
for _, name in { "PassOn", "PassXp", "PassClaims", "PassPremium", "PassWeekEnds" } do
	player:GetAttributeChangedSignal(name):Connect(function()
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
