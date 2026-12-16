--!strict
-- C110 Skill Ranks screen. Display only: the server (SkillService, flag skillRanks) publishes SkillRank_<id> and
-- SkillCount_<id> player attributes; nothing is shown while the flag is off. Press K, or call the "ToggleSkills"
-- BindableEvent in PlayerGui from the garage menu (request in AI_LANES).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Helper = require(script.Parent:WaitForChild("SkillsHelper"))
local SkillRanks = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkillRanks")
)
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "SkillsUi"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local toggle = Instance.new("BindableEvent")
toggle.Name = "ToggleSkills"
toggle.Parent = gui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.Size = UDim2.fromOffset(420, 330)
frame.BackgroundColor3 = P.INK
frame.BackgroundTransparency = 0.1
frame.Visible = false
frame.Parent = gui
UiKit.fit(frame, 420, 330)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 8)
title.Size = UDim2.new(1, -64, 0, 28)
title.Font = UiKit.FONTS.BODY
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = P.GOLD
title.Text = Strings.t("SKILLS_TITLE")
title.Parent = frame

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -52, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
close.Text = Strings.t("CLOSE")
close.Font = UiKit.FONTS.BODY
close.TextSize = 18
close.Parent = frame

local list = Instance.new("Frame")
list.BackgroundTransparency = 1
list.Position = UDim2.fromOffset(12, 56)
list.Size = UDim2.new(1, -24, 1, -64)
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.Parent = list

local function read(): ({ [string]: number }, boolean)
	local counts: { [string]: number } = {}
	local any = false
	for _, skill in SkillRanks.SKILLS do
		local c = player:GetAttribute("SkillCount_" .. skill.id)
		if typeof(c) == "number" then
			counts[skill.id] = c
			any = true
		end
	end
	return counts, any
end

local function render()
	for _, c in list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local counts, any = read()
	if not any then
		title.Text = Strings.t("SKILLS_LOCKED")
		return
	end
	title.Text = Strings.t("SKILLS_TITLE")
	local rows = Helper.rows(SkillRanks, counts)
	local topText = Helper.topLine(SkillRanks, rows)
	if topText ~= "" then
		local topItem = Instance.new("Frame")
		topItem.LayoutOrder = 99
		topItem.Size = UDim2.new(1, 0, 0, 22)
		topItem.BackgroundTransparency = 1
		topItem.Parent = list
		local topLabel = Instance.new("TextLabel")
		topLabel.BackgroundTransparency = 1
		topLabel.Size = UDim2.fromScale(1, 1)
		topLabel.Font = UiKit.FONTS.BODY
		topLabel.TextSize = 14
		topLabel.TextXAlignment = Enum.TextXAlignment.Left
		topLabel.TextColor3 = P.GOLD
		topLabel.Text = topText
		topLabel.Parent = topItem
	end
	for i, row in rows do
		local item = Instance.new("Frame")
		item.LayoutOrder = i
		item.Size = UDim2.new(1, 0, 0, 60)
		item.BackgroundTransparency = 1
		item.Parent = list
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Size = UDim2.new(1, 0, 0, 20)
		name.Font = UiKit.FONTS.BODY
		name.TextSize = 16
		name.TextXAlignment = Enum.TextXAlignment.Left
		-- text and a number, never colour alone (colorblind-safe)
		name.TextColor3 = P.TEXT
		name.Text = row.title .. "  -  " .. row.nextText
		name.Parent = item
		local bar = Instance.new("Frame")
		bar.Position = UDim2.fromOffset(0, 24)
		bar.Size = UDim2.new(1, 0, 0, 10)
		bar.BackgroundColor3 = P.INK
		bar.BorderSizePixel = 0
		bar.Parent = item
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(row.progress, 1)
		fill.BackgroundColor3 = if row.maxed then P.GOLD else P.TEXT
		fill.BorderSizePixel = 0
		fill.Parent = bar
		local perk = Instance.new("TextLabel")
		perk.BackgroundTransparency = 1
		perk.Position = UDim2.fromOffset(0, 38)
		perk.Size = UDim2.new(1, 0, 0, 18)
		perk.Font = UiKit.FONTS.BODY
		perk.TextSize = 13
		perk.TextXAlignment = Enum.TextXAlignment.Left
		perk.TextColor3 = P.GOLD
		perk.Text = row.perkText
		perk.Parent = item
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
	if not processed and input.KeyCode == Enum.KeyCode.K then
		setOpen(not frame.Visible)
	end
end)
for _, skill in SkillRanks.SKILLS do
	player:GetAttributeChangedSignal("SkillCount_" .. skill.id):Connect(function()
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
