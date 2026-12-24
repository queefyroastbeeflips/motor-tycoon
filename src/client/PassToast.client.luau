--!strict
-- C131 small "+N pass XP" toast. Display only: it watches the PassXp attribute the server publishes (nothing shows
-- while the seasonPass flag is off, and the value present at join is ignored). Gains within MERGE seconds add up
-- into one toast. No tween or movement, so reduced motion is respected by construction.
local Players = game:GetService("Players")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Helper = require(script.Parent:WaitForChild("PassHelper"))
local P = UiKit.PALETTE

local MERGE = 1.2
local SHOW = 2.5

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PassToast"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 96)
label.Size = UDim2.fromOffset(200, 28)
label.BackgroundTransparency = 0.2
label.BackgroundColor3 = P.CARD
label.TextColor3 = P.GOLD
label.Font = UiKit.FONTS.BOLD
label.TextSize = 15
label.Visible = false
label.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label
local stroke = Instance.new("UIStroke")
stroke.Color = P.GOLD
stroke.Thickness = 1
stroke.Transparency = 0.45
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = label

local last: number? = nil
local pending = 0
local token = 0

player:GetAttributeChangedSignal("PassXp"):Connect(function()
	local v = player:GetAttribute("PassXp")
	if typeof(v) ~= "number" then
		return
	end
	local prev = last
	last = v
	if prev == nil or v <= prev then
		return
	end
	pending += v - prev
	token += 1
	local mine = token
	task.delay(MERGE, function()
		if mine ~= token then
			return
		end
		local text = Helper.toastText(pending)
		pending = 0
		if not text then
			return
		end
		label.Text = text
		label.Visible = true
		task.delay(SHOW, function()
			if mine == token then
				label.Visible = false
			end
		end)
	end)
end)

-- C147: reward name toast on claim. Same label, no tween; the value present at join is ignored.
local SeasonPass = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Config")
		:WaitForChild("SeasonPass")
)
local lastClaims = player:GetAttribute("PassClaims")
local claimToken = 0
player:GetAttributeChangedSignal("PassClaims"):Connect(function()
	local now = player:GetAttribute("PassClaims")
	local before = lastClaims
	lastClaims = now
	local tier = player:GetAttribute("PassTier")
	local text = Helper.claimToast(
		SeasonPass,
		if typeof(tier) == "number" then tier else 1,
		if typeof(before) == "string" then before else nil,
		if typeof(now) == "string" then now else nil
	)
	if not text then
		return
	end
	claimToken += 1
	local mine = claimToken
	token += 1 -- cancels a pending XP toast so the two never fight over the label
	label.Size = UDim2.fromOffset(280, 26)
	label.Text = text
	label.Visible = true
	task.delay(SHOW, function()
		if mine == claimToken then
			label.Visible = false
			label.Size = UDim2.fromOffset(180, 26)
		end
	end)
end)

-- C149: skill rank-up toast. Ranks present at join are only remembered, never shown.
local SkillRanks = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Config")
		:WaitForChild("SkillRanks")
)
local SkillsHelper = require(script.Parent:WaitForChild("SkillsHelper"))
local lastRank: { [string]: number } = {}
for name, value in player:GetAttributes() do
	if string.sub(name, 1, 10) == "SkillRank_" and typeof(value) == "number" then
		lastRank[name] = value
	end
end
player.AttributeChanged:Connect(function(name)
	if string.sub(name, 1, 10) ~= "SkillRank_" then
		return
	end
	local value = player:GetAttribute(name)
	local after = if typeof(value) == "number" then value else nil
	local before = lastRank[name]
	if after then
		lastRank[name] = after
	else
		lastRank[name] = nil
	end
	local text = SkillsHelper.rankUpText(SkillRanks, string.sub(name, 11), before, after)
	if not text then
		return
	end
	claimToken += 1
	local mine = claimToken
	token += 1
	label.Size = UDim2.fromOffset(280, 26)
	label.Text = text
	label.Visible = true
	task.delay(SHOW, function()
		if mine == claimToken then
			label.Visible = false
			label.Size = UDim2.fromOffset(180, 26)
		end
	end)
end)

-- C150 (manager): crew paid toast, driven by the CrewPaidSeq counter; the value at join is ignored.
local CrewHelper = require(script.Parent:WaitForChild("CrewHelper"))
local lastPaidSeq = player:GetAttribute("CrewPaidSeq")
player:GetAttributeChangedSignal("CrewPaidSeq"):Connect(function()
	local seq = player:GetAttribute("CrewPaidSeq")
	local before = lastPaidSeq
	lastPaidSeq = seq
	local wage = player:GetAttribute("CrewPaid")
	local crew = player:GetAttribute("CrewCount")
	if typeof(seq) ~= "number" or typeof(before) ~= "number" or seq <= before then
		return
	end
	local text = CrewHelper.paidText(
		if typeof(crew) == "number" then crew else 0,
		if typeof(wage) == "number" then wage else 0
	)
	if not text then
		return
	end
	claimToken += 1
	local mine = claimToken
	token += 1
	label.Size = UDim2.fromOffset(280, 26)
	label.Text = text
	label.Visible = true
	task.delay(SHOW, function()
		if mine == claimToken then
			label.Visible = false
			label.Size = UDim2.fromOffset(180, 26)
		end
	end)
end)

-- C151: quest step toast; the log present at join is only remembered.
local QuestHelper = require(script.Parent:WaitForChild("QuestHelper"))
local QuestStory = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Config")
		:WaitForChild("Story")
)
local lastQuestLog = player:GetAttribute("QuestLog")
player:GetAttributeChangedSignal("QuestLog"):Connect(function()
	local after = player:GetAttribute("QuestLog")
	local text = QuestHelper.stepToast(QuestStory, lastQuestLog, after)
	lastQuestLog = after
	if not text then
		return
	end
	claimToken += 1
	local mine = claimToken
	token += 1
	label.Size = UDim2.fromOffset(280, 26)
	label.Text = text
	label.Visible = true
	task.delay(SHOW, function()
		if mine == claimToken then
			label.Visible = false
			label.Size = UDim2.fromOffset(180, 26)
		end
	end)
end)

local initial = player:GetAttribute("PassXp")
if typeof(initial) == "number" then
	last = initial
end
