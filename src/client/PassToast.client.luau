--!strict
-- C131 small "+N pass XP" toast. Display only: it watches the PassXp attribute the server publishes (nothing shows
-- while the seasonPass flag is off, and the value present at join is ignored). Gains within MERGE seconds add up
-- into one toast. No tween or movement, so reduced motion is respected by construction.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Helper = require(script.Parent:WaitForChild("PassHelper"))

type ToastTone = "GOLD" | "SUCCESS_TEXT" | "INFO_TEXT"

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
label.Font = UiKit.FONTS.BOLD
label.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
label.TextWrapped = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.AutomaticSize = Enum.AutomaticSize.Y
label.Active = false
label.Selectable = false
label.Visible = false
label.Parent = gui
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
textLimit.Parent = label
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label
local stroke = Instance.new("UIStroke")
stroke.Thickness = 1
stroke.Transparency = 0.45
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 4)
pad.PaddingBottom = UDim.new(0, 4)
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.Parent = label

local currentBannerWide = false

local function toastSize(wide: boolean): UDim2
	local camera = Workspace.CurrentCamera
	local vx = if camera and camera.ViewportSize.X > 100 then camera.ViewportSize.X else 1280
	local width: number
	if vx < 520 then
		local leftMargin = math.max(15, math.ceil(vx * 0.04))
		width = math.clamp(vx - leftMargin - 144, 160, 200)
	else
		local maxW = math.max(160, vx - 24)
		local baseW = if wide then 280 else 200
		width = math.min(baseW, maxW)
	end
	local height = math.max(28, math.round(28 * UiKit.textScale()))
	return UDim2.fromOffset(width, height)
end

local function applyTextScale()
	local camera = Workspace.CurrentCamera
	local vx = if camera and camera.ViewportSize.X > 100 then camera.ViewportSize.X else 1280
	local vy = if camera and camera.ViewportSize.Y > 100 then camera.ViewportSize.Y else 720
	local textPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
	textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	textLimit.MaxTextSize = textPx
	label.TextSize = textPx
	label.Size = toastSize(currentBannerWide)
	if vx < 520 then
		local leftMargin = math.max(15, math.ceil(vx * 0.04))
		label.AnchorPoint = Vector2.new(0, 0)
		label.Position = UDim2.fromOffset(leftMargin, 60)
	else
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 0, if vy < 500 then 106 else 108)
	end
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
do
	local camConn: RBXScriptConnection? = nil
	local function bindCam(cam: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(applyTextScale)
		end
		applyTextScale()
	end
	bindCam(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCam(Workspace.CurrentCamera)
	end)
end

local currentTone: ToastTone = "GOLD"

local function applyPalette()
	local pal = UiKit.PALETTE
	local accent = pal[currentTone] or pal.GOLD
	label.BackgroundColor3 = pal.CARD
	label.TextColor3 = accent
	stroke.Color = accent
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

local last: number? = nil
local pending = 0
local token = 0
local claimToken = 0

local function showBannerToast(text: string, tone: ToastTone)
	claimToken += 1
	local mine = claimToken
	token += 1 -- cancels a pending XP toast so the two never fight over the label
	currentTone = tone
	currentBannerWide = true
	applyPalette()
	applyTextScale()
	label.Text = text
	label.Visible = true
	task.delay(SHOW, function()
		if mine == claimToken then
			label.Visible = false
			currentBannerWide = false
			applyTextScale()
		end
	end)
end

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
		claimToken += 1
		currentTone = "GOLD"
		currentBannerWide = false
		applyPalette()
		applyTextScale()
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
	showBannerToast(text, "SUCCESS_TEXT")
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
	showBannerToast(text, "INFO_TEXT")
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
	showBannerToast(text, "SUCCESS_TEXT")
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
	showBannerToast(text, "INFO_TEXT")
end)

local initial = player:GetAttribute("PassXp")
if typeof(initial) == "number" then
	last = initial
end
