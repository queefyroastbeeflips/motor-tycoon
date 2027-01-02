--!strict
-- Stats, titles, and badges panel (button "Stats"). Display only: choosing a title goes to the server through
-- TitleAction and the server checks it is earned. State arrives in TitleState.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Remotes = require(Shared:WaitForChild("Remotes"))
local LapRun = require(Config:WaitForChild("LapRun"))
local SkillRanks = require(Config:WaitForChild("SkillRanks"))
local Legacy = require(Config:WaitForChild("Legacy"))
local Motion = require(script.Parent:WaitForChild("Motion"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "StatsUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(0, 0)
button.Position = UDim2.fromOffset(12, 240)
button.Size = UDim2.fromOffset(110, 44)
button.Font = Enum.Font.GothamBold
button.TextSize = 18
button.Parent = gui
-- Short phone screens: move up so this stays clear of the bottom button row (planner Q29).
do
	local camera = Workspace.CurrentCamera
	if camera then
		local function layout()
			button.Position = UDim2.fromOffset(12, if camera.ViewportSize.Y < 500 then 100 else 240)
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end
local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 8)
buttonCorner.Parent = button

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local BadgeHelper = require(script.Parent:WaitForChild("BadgeHelper"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local F = UiKit.FONTS
button.Text = Strings.t("STATS_BUTTON")
button.BackgroundColor3 = UiKit.PALETTE.BLUE
button.TextColor3 = UiKit.PALETTE.TEXT
UiKit.wireFeedback(button, "click")

local function round(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
end

local function addStroke(
	parent: Instance,
	color: Color3,
	thickness: number?,
	transparency: number?
): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness or 1.5
	stroke.Transparency = transparency or 0.25
	stroke.Parent = parent
	return stroke
end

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
frame.Position = UDim2.new(0.5, 0, 0.5, 40) -- below the goal banner
frame.Size = UDim2.fromOffset(480, 440)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.Visible = false
frame.ZIndex = 5
-- While open, draw above the main HUD's bottom buttons (short phones, QA 51). Closed, leave the order alone so the
-- Stats button never sits on top of the Yard panel.
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if frame.Visible then 1 else 0
	backdrop.Visible = frame.Visible
end)
frame.Parent = gui
round(frame, 10)
local frameStroke = addStroke(frame, UiKit.PALETTE.GOLD, 1.5, 0.35)
UiKit.fit(frame, 480, 440)
UiKit.enforce(gui)
UiKit.closeOnB(frame)

local function text(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	textSize: number,
	bold: boolean
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.TextColor3 = UiKit.PALETTE.TEXT
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Font = if bold then F.BOLD else F.REGULAR
	l.TextSize = UiKit.fontSize(textSize)
	l.Parent = parent
	return l
end

local titleLabel = text(frame, UDim2.new(0.48, -14, 0, 36), UDim2.fromOffset(14, 6), 22, true)
titleLabel.Text = Strings.t("STATS_TITLE")
titleLabel.TextScaled = true
titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = titleLabel
end

local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -50, 0, 4)
close.BackgroundColor3 = UiKit.PALETTE.RED
close.BackgroundTransparency = 0
close.BorderSizePixel = 0
close.TextColor3 = UiKit.PALETTE.TEXT
close.Font = Enum.Font.GothamBold
close.TextSize = 22
close.Text = Strings.t("CLOSE")
close.Parent = frame
round(close, 8)
UiKit.wireFeedback(close, "click")

-- This session's time sits in the title row; cards and titles scroll together so short phone screens keep both usable.
local stats = text(frame, UDim2.new(0.52, -56, 0, 32), UDim2.new(0.48, 4, 0, 10), 14, false)
stats.TextXAlignment = Enum.TextXAlignment.Right
stats.TextColor3 = UiKit.PALETTE.MUTED
stats.TextScaled = true
stats.TextWrapped = true
stats.TextTruncate = Enum.TextTruncate.AtEnd
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = stats
end

-- Tab bar ("Stats" | "Badges") with >= 44 px targets and clear gamepad focus links.
local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Position = UDim2.fromOffset(14, 48)
tabBar.Size = UDim2.new(1, -28, 0, 44)
tabBar.BackgroundTransparency = 1
tabBar.Parent = frame

local function makeTabButton(name: string, labelText: string, pos: UDim2): TextButton
	local pal = UiKit.PALETTE
	local tabBtn = Instance.new("TextButton")
	tabBtn.Name = name
	tabBtn.Size = UDim2.new(0.5, -4, 0, 44)
	tabBtn.Position = pos
	tabBtn.BackgroundColor3 = pal.CARD
	tabBtn.TextColor3 = pal.TEXT
	tabBtn.Font = F.BOLD
	tabBtn.TextScaled = true
	tabBtn.Text = labelText
	tabBtn.Parent = tabBar
	round(tabBtn, 8)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 16
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = tabBtn
	UiKit.wireFeedback(tabBtn, "toggle")
	return tabBtn
end

local statsTabBtn = makeTabButton("StatsTab", Strings.t("STATS_BUTTON"), UDim2.fromOffset(0, 0))
local statsTabStroke = addStroke(statsTabBtn, UiKit.PALETTE.GOLD, 1.5, 0.2)
local badgesTabBtn = makeTabButton("BadgesTab", Strings.t("BADGES_TAB"), UDim2.new(0.5, 4, 0, 0))
local badgesTabStroke = addStroke(badgesTabBtn, UiKit.PALETTE.MUTED, 1, 0.35)

statsTabBtn.NextSelectionLeft = statsTabBtn
statsTabBtn.NextSelectionRight = badgesTabBtn
statsTabBtn.NextSelectionUp = close
badgesTabBtn.NextSelectionLeft = statsTabBtn
badgesTabBtn.NextSelectionRight = close
badgesTabBtn.NextSelectionUp = close
close.NextSelectionLeft = badgesTabBtn
close.NextSelectionRight = close
close.NextSelectionUp = close
close.NextSelectionDown = badgesTabBtn

local activeTab: "Stats" | "Badges" = "Stats"

UiKit.focusOnOpen(frame, function()
	return if activeTab == "Badges" then badgesTabBtn else statsTabBtn
end)

-- Stats & Titles body
local bodyScroll = Instance.new("ScrollingFrame")
bodyScroll.Name = "StatsScroll"
bodyScroll.Position = UDim2.fromOffset(14, 98)
bodyScroll.Size = UDim2.new(1, -28, 1, -106)
bodyScroll.BackgroundTransparency = 1
bodyScroll.BorderSizePixel = 0
bodyScroll.ScrollBarThickness = 6
bodyScroll.Selectable = false
bodyScroll.CanvasSize = UDim2.new()
bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
bodyScroll.Parent = frame
ShopCardHelper.connectScrollIntoView(bodyScroll, false, 8)
local bodyLayout = Instance.new("UIListLayout")
bodyLayout.Padding = UDim.new(0, 8)
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Parent = bodyScroll
do
	local bodyPad = Instance.new("UIPadding")
	bodyPad.PaddingBottom = UDim.new(0, 12)
	bodyPad.Parent = bodyScroll
end

local cards = Instance.new("Frame")
cards.LayoutOrder = 1
cards.Size = UDim2.new(1, -8, 0, 196)
cards.BackgroundTransparency = 1
cards.Parent = bodyScroll
local cardGrid = Instance.new("UIGridLayout")
cardGrid.CellSize = UDim2.new(0.333, -6, 0, 60)
cardGrid.CellPadding = UDim2.fromOffset(6, 8)
cardGrid.SortOrder = Enum.SortOrder.LayoutOrder
cardGrid.Parent = cards
local cardFrames: { Frame } = {}
local cardValues: { TextLabel } = {}
local cardCaptions: { TextLabel } = {}
for index, caption in
	{
		Strings.t("STATS_CARD_EARNED"),
		Strings.t("STATS_CARD_STRIPPED"),
		Strings.t("STATS_CARD_CONTRACTS"),
		Strings.t("STATS_CARD_CODEX"),
		Strings.t("STATS_CARD_TIER"),
		Strings.t("STATS_CARD_STREAK"),
		Strings.t("STATS_CARD_LAP"),
		Strings.t("STATS_CARD_JUMP"),
		Strings.t("STATS_CARD_SALE"),
	}
do
	local pal = UiKit.PALETTE
	local card = Instance.new("Frame")
	card.LayoutOrder = index
	card.BackgroundColor3 = pal.CARD
	card.Parent = cards
	round(card, 8)
	local cardPad = Instance.new("UIPadding")
	cardPad.PaddingLeft = UDim.new(0, 6)
	cardPad.PaddingRight = UDim.new(0, 6)
	cardPad.Parent = card
	local value = Instance.new("TextLabel")
	value.Position = UDim2.fromOffset(0, 4)
	value.Size = UDim2.new(1, 0, 0, 28)
	value.BackgroundTransparency = 1
	value.Font = F.TITLE
	value.TextColor3 = pal.GOLD
	value.TextScaled = true
	value.TextTruncate = Enum.TextTruncate.AtEnd
	value.Text = "-"
	value.Parent = card
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 24
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = value
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(0, 34)
	label.Size = UDim2.new(1, 0, 0, 22)
	label.BackgroundTransparency = 1
	label.Font = F.BODY
	label.TextColor3 = pal.MUTED
	label.TextScaled = true
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = caption
	label.Parent = card
	local captionLimit = Instance.new("UITextSizeConstraint")
	captionLimit.MaxTextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
	captionLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	captionLimit.Parent = label
	table.insert(cardFrames, card)
	table.insert(cardValues, value)
	table.insert(cardCaptions, label)
end

local seasonSection = Instance.new("Frame")
seasonSection.Name = "SeasonSection"
seasonSection.LayoutOrder = 2
seasonSection.Size = UDim2.new(1, -8, 0, 0)
seasonSection.AutomaticSize = Enum.AutomaticSize.Y
seasonSection.BackgroundTransparency = 1
seasonSection.Visible = false
seasonSection.Parent = bodyScroll
local seasonLayout = Instance.new("UIListLayout")
seasonLayout.Padding = UDim.new(0, 6)
seasonLayout.SortOrder = Enum.SortOrder.LayoutOrder
seasonLayout.Parent = seasonSection

local seasonHeader = Instance.new("Frame")
seasonHeader.Name = "SeasonHeader"
seasonHeader.LayoutOrder = 0
seasonHeader.Size = UDim2.new(1, 0, 0, 52)
seasonHeader.BackgroundColor3 = UiKit.PALETTE.CARD
seasonHeader.BorderSizePixel = 0
seasonHeader.Parent = seasonSection
round(seasonHeader, 8)
local seasonHeaderStroke = addStroke(seasonHeader, UiKit.PALETTE.GOLD, 1, 0.35)

local seasonHeaderLabel =
	text(seasonHeader, UDim2.new(1, -172, 1, -8), UDim2.fromOffset(10, 4), 14, true)
seasonHeaderLabel.TextColor3 = UiKit.PALETTE.GOLD
seasonHeaderLabel.TextWrapped = true
seasonHeaderLabel.TextScaled = true
seasonHeaderLabel.TextTruncate = Enum.TextTruncate.AtEnd
do
	local hdrLimit = Instance.new("UITextSizeConstraint")
	hdrLimit.MaxTextSize = 14
	hdrLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	hdrLimit.Parent = seasonHeaderLabel
end

local function makeSeasonQuickBtn(
	name: string,
	labelText: string,
	pos: UDim2,
	guiName: string,
	eventName: string
): TextButton
	local pal = UiKit.PALETTE
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(0, 0.5)
	btn.Position = pos
	btn.Size = UDim2.fromOffset(72, 44)
	btn.BackgroundColor3 = pal.BLUE
	btn.BorderSizePixel = 0
	btn.TextColor3 = pal.TEXT
	btn.Font = F.BOLD
	btn.TextSize = 14
	btn.TextScaled = true
	btn.TextWrapped = true
	btn.TextTruncate = Enum.TextTruncate.AtEnd
	btn.Text = labelText
	btn.Parent = seasonHeader
	round(btn, 8)
	local qPad = Instance.new("UIPadding")
	qPad.PaddingLeft = UDim.new(0, 4)
	qPad.PaddingRight = UDim.new(0, 4)
	qPad.Parent = btn
	local qLim = Instance.new("UITextSizeConstraint")
	qLim.MaxTextSize = 18
	qLim.MinTextSize = UiKit.MIN_BODY_TEXT
	qLim.Parent = btn
	UiKit.wireFeedback(btn, "click")
	btn.Activated:Connect(function()
		local targetGui = playerGui:FindFirstChild(guiName)
		local ev = if targetGui then targetGui:FindFirstChild(eventName) else nil
		if ev and ev:IsA("BindableEvent") then
			ev:Fire()
		end
	end)
	return btn
end

local skillsQuickBtn = makeSeasonQuickBtn(
	"SkillsQuickBtn",
	Strings.t("STATS_QUICK_SKILLS"),
	UDim2.new(1, -150, 0.5, 0),
	"SkillsUi",
	"ToggleSkills"
)
local legacyQuickBtn = makeSeasonQuickBtn(
	"LegacyQuickBtn",
	Strings.t("STATS_QUICK_LEGACY"),
	UDim2.new(1, -74, 0.5, 0),
	"LegacyUi",
	"ToggleLegacy"
)
skillsQuickBtn.NextSelectionRight = legacyQuickBtn
skillsQuickBtn.NextSelectionLeft = skillsQuickBtn
legacyQuickBtn.NextSelectionLeft = skillsQuickBtn
legacyQuickBtn.NextSelectionRight = legacyQuickBtn
skillsQuickBtn.NextSelectionUp = statsTabBtn
legacyQuickBtn.NextSelectionUp = badgesTabBtn

type SkillRowRefs = {
	skill: SkillRanks.Skill,
	row: Frame,
	stroke: UIStroke,
	titleLabel: TextLabel,
	countLabel: TextLabel,
	track: Frame,
	fill: Frame,
}
local skillRows: { SkillRowRefs } = {}
for idx, skill in SkillRanks.SKILLS do
	local pal = UiKit.PALETTE
	local row = Instance.new("Frame")
	row.Name = "SkillRow_" .. skill.id
	row.LayoutOrder = idx
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = pal.CARD
	row.BorderSizePixel = 0
	row.Parent = seasonSection
	round(row, 8)
	local rowStroke = addStroke(row, pal.MUTED, 1, 0.35)

	local sTitle = text(row, UDim2.new(0.55, -12, 0, 20), UDim2.fromOffset(10, 4), 14, true)
	sTitle.TextTruncate = Enum.TextTruncate.AtEnd
	sTitle.Text = skill.name

	local sCount =
		text(row, UDim2.new(0.45, -12, 0, 20), UDim2.new(0.55, 2, 0, 4), UiKit.MIN_BODY_TEXT, false)
	sCount.TextXAlignment = Enum.TextXAlignment.Right
	sCount.TextColor3 = pal.MUTED
	sCount.TextTruncate = Enum.TextTruncate.AtEnd
	sCount.Text = "0"

	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(10, 28)
	track.Size = UDim2.new(1, -20, 0, 8)
	track.BackgroundColor3 = pal.TRACK
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = row
	round(track, 4)

	local sFill = Instance.new("Frame")
	sFill.Size = UDim2.fromScale(0, 1)
	sFill.BackgroundColor3 = pal.GOLD
	sFill.BorderSizePixel = 0
	sFill.Parent = track
	round(sFill, 4)

	table.insert(skillRows, {
		skill = skill,
		row = row,
		stroke = rowStroke,
		titleLabel = sTitle,
		countLabel = sCount,
		track = track,
		fill = sFill,
	})
end

local function formatCount(n: number): string
	local s = tostring(math.floor(n))
	local out = ""
	for i = 1, #s do
		out ..= string.sub(s, i, i)
		local left = #s - i
		if left > 0 and left % 3 == 0 then
			out ..= ","
		end
	end
	return out
end

local function hasSeason1Attributes(): boolean
	if typeof(player:GetAttribute("LegacyStars")) == "number" then
		return true
	end
	for _, skill in SkillRanks.SKILLS do
		if
			typeof(player:GetAttribute("SkillRank_" .. skill.id)) == "number"
			or typeof(player:GetAttribute("SkillCount_" .. skill.id)) == "number"
		then
			return true
		end
	end
	return false
end

local function refreshSeasonSection()
	local visible = hasSeason1Attributes()
	seasonSection.Visible = visible
	if not visible then
		return
	end
	local starsRaw = player:GetAttribute("LegacyStars")
	local starsCount = if typeof(starsRaw) == "number"
			and starsRaw == starsRaw
			and starsRaw > 0
		then math.floor(starsRaw)
		else 0
	local milestone = Legacy.milestone(starsCount)
	seasonHeaderLabel.Text = if milestone > 0
		then Strings.fmt("STATS_SEASON_MILESTONE_FMT", starsCount, milestone)
		else Strings.fmt("STATS_SEASON_PROGRESS_FMT", starsCount)

	for _, entry in skillRows do
		local rawCount = player:GetAttribute("SkillCount_" .. entry.skill.id)
		local count = if typeof(rawCount) == "number"
				and rawCount == rawCount
				and rawCount >= 0
			then math.floor(rawCount)
			else 0
		local rawRank = player:GetAttribute("SkillRank_" .. entry.skill.id)
		local rank = if typeof(rawRank) == "number"
				and rawRank == rawRank
				and rawRank >= 0
			then math.floor(rawRank)
			else SkillRanks.rank(entry.skill, count)
		local prog = SkillRanks.progress(entry.skill, count)
		local pal = UiKit.PALETTE
		local maxed = entry.skill.thresholds[rank + 1] == nil
		entry.row.BackgroundColor3 = pal.CARD
		entry.titleLabel.Text = SkillRanks.title(entry.skill, rank)
		entry.titleLabel.TextColor3 = if maxed then pal.GOLD else pal.TEXT
		entry.countLabel.Text = if maxed
			then Strings.fmt("STATS_SKILL_MAX_FMT", formatCount(count))
			else string.format(
				"%s / %s",
				formatCount(count),
				formatCount(entry.skill.thresholds[rank + 1])
			)
		entry.countLabel.TextColor3 = pal.MUTED
		entry.track.BackgroundColor3 = pal.TRACK
		entry.fill.BackgroundColor3 = pal.GOLD
		entry.fill.Size = UDim2.fromScale(prog, 1)
		entry.stroke.Color = if maxed then pal.GOLD else pal.MUTED
		entry.stroke.Transparency = if maxed then 0.2 else 0.35
	end
end

player:GetAttributeChangedSignal("LegacyStars"):Connect(refreshSeasonSection)
for _, skill in SkillRanks.SKILLS do
	player:GetAttributeChangedSignal("SkillCount_" .. skill.id):Connect(refreshSeasonSection)
	player:GetAttributeChangedSignal("SkillRank_" .. skill.id):Connect(refreshSeasonSection)
end
refreshSeasonSection()

local list = Instance.new("Frame")
list.LayoutOrder = 3
list.Size = UDim2.new(1, -8, 0, 0)
list.AutomaticSize = Enum.AutomaticSize.Y
list.BackgroundTransparency = 1
list.Parent = bodyScroll
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = list

-- Badges body
local badgeScroll = Instance.new("ScrollingFrame")
badgeScroll.Name = "BadgesScroll"
badgeScroll.Position = UDim2.fromOffset(14, 98)
badgeScroll.Size = UDim2.new(1, -28, 1, -106)
badgeScroll.BackgroundTransparency = 1
badgeScroll.BorderSizePixel = 0
badgeScroll.ScrollBarThickness = 6
badgeScroll.Selectable = false
badgeScroll.CanvasSize = UDim2.new()
badgeScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
badgeScroll.Visible = false
badgeScroll.Parent = frame
ShopCardHelper.connectScrollIntoView(badgeScroll, false, 8)
local badgeScrollLayout = Instance.new("UIListLayout")
badgeScrollLayout.Padding = UDim.new(0, 8)
badgeScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
badgeScrollLayout.Parent = badgeScroll
do
	local badgePad = Instance.new("UIPadding")
	badgePad.PaddingBottom = UDim.new(0, 12)
	badgePad.Parent = badgeScroll
end

local badgeSummary = Instance.new("Frame")
badgeSummary.Name = "BadgeSummary"
badgeSummary.LayoutOrder = 1
badgeSummary.Size = UDim2.new(1, -8, 0, 40)
badgeSummary.BackgroundColor3 = UiKit.PALETTE.CARD
badgeSummary.Parent = badgeScroll
round(badgeSummary, 8)
local badgeSummaryStroke = addStroke(badgeSummary, UiKit.PALETTE.MUTED, 1, 0.35)

local badgeSummaryText =
	text(badgeSummary, UDim2.new(0.55, -10, 1, 0), UDim2.fromOffset(10, 0), 14, true)
badgeSummaryText.TextColor3 = UiKit.PALETTE.GOLD
badgeSummaryText.TextScaled = true
badgeSummaryText.TextWrapped = true
badgeSummaryText.TextTruncate = Enum.TextTruncate.AtEnd
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = badgeSummaryText
end

local summaryTrack = Instance.new("Frame")
summaryTrack.AnchorPoint = Vector2.new(1, 0.5)
summaryTrack.Position = UDim2.new(1, -10, 0.5, 0)
summaryTrack.Size = UDim2.new(0.42, -10, 0, 10)
summaryTrack.BackgroundColor3 = UiKit.PALETTE.TRACK
summaryTrack.BorderSizePixel = 0
summaryTrack.Parent = badgeSummary
round(summaryTrack, 5)
local summaryFill = Instance.new("Frame")
summaryFill.Size = UDim2.fromScale(0, 1)
summaryFill.BackgroundColor3 = UiKit.PALETTE.GOLD
summaryFill.BorderSizePixel = 0
summaryFill.Parent = summaryTrack
round(summaryFill, 5)

local badgeGridHost = Instance.new("Frame")
badgeGridHost.Name = "BadgeGrid"
badgeGridHost.LayoutOrder = 2
badgeGridHost.Size = UDim2.new(1, -8, 0, 0)
badgeGridHost.AutomaticSize = Enum.AutomaticSize.Y
badgeGridHost.BackgroundTransparency = 1
badgeGridHost.Parent = badgeScroll

local badgeGrid = Instance.new("UIGridLayout")
badgeGrid.SortOrder = Enum.SortOrder.LayoutOrder
badgeGrid.Parent = badgeGridHost

local badgeStateHost = Instance.new("Frame")
badgeStateHost.Name = "BadgeState"
badgeStateHost.LayoutOrder = 3
badgeStateHost.Size = UDim2.new(1, -8, 0, 0)
badgeStateHost.AutomaticSize = Enum.AutomaticSize.Y
badgeStateHost.BackgroundTransparency = 1
badgeStateHost.Parent = badgeScroll
do
	local stateLayout = Instance.new("UIListLayout")
	stateLayout.Padding = UDim.new(0, 6)
	stateLayout.Parent = badgeStateHost
end

local function applyStatsGridMetrics()
	local camera = Workspace.CurrentCamera
	local viewportWidth = if camera then camera.ViewportSize.X else 1280
	local cols = if viewportWidth < 460 then 2 else 3
	local tScale = math.clamp(UiKit.textScale(), 1, 1.6)
	local valH = math.max(28, math.floor(28 * tScale + 0.5))
	local capH = math.max(22, math.floor(24 * tScale + 0.5))
	local cardCellH = valH + capH + 12
	local rowCount = math.ceil(#cardFrames / cols)
	for _, value in cardValues do
		value.Position = UDim2.fromOffset(0, 4)
		value.Size = UDim2.new(1, 0, 0, valH)
	end
	for _, caption in cardCaptions do
		caption.Position = UDim2.fromOffset(0, valH + 6)
		caption.Size = UDim2.new(1, 0, 0, capH)
	end
	cardGrid.CellSize = UDim2.new(1 / cols, -6, 0, cardCellH)
	cards.Size = UDim2.new(1, -8, 0, math.max(196, (cardCellH + 8) * rowCount - 8))
end

local function applyBadgeGridMetrics()
	local camera = Workspace.CurrentCamera
	local viewportWidth = if camera then camera.ViewportSize.X else 1280
	local metrics = BadgeHelper.gridMetrics(viewportWidth)
	local scaledCellH = math.max(
		metrics.cellHeight + 16,
		math.floor((metrics.cellHeight + 12) * math.max(1, UiKit.textScale()) + 0.5)
	)
	badgeGrid.CellPadding = UDim2.fromOffset(metrics.padding, metrics.padding)
	badgeGrid.CellSize = UDim2.new(1 / metrics.columns, -metrics.padding, 0, scaledCellH)
end

do
	local gridConn: RBXScriptConnection? = nil
	local function onViewportChanged()
		applyStatsGridMetrics()
		applyBadgeGridMetrics()
	end
	local function bindGridCamera(camera: Camera?)
		if gridConn then
			gridConn:Disconnect()
			gridConn = nil
		end
		if camera then
			gridConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(onViewportChanged)
		end
		onViewportChanged()
	end
	bindGridCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindGridCamera(Workspace.CurrentCamera)
	end)
end

local function money(n: number): string
	local s = tostring(math.floor(n))
	local out = ""
	for i = 1, #s do
		out ..= string.sub(s, i, i)
		local left = #s - i
		if left > 0 and left % 3 == 0 then
			out ..= ","
		end
	end
	return "$" .. out
end

local function minutes(seconds: number): string
	return string.format("%d min", math.floor(seconds / 60))
end

local lastState: any = nil
local isLoading = false
local errorText: string? = nil
local pendingToken = 0
local primaryControl: GuiObject? = nil
local retryControl: TextButton? = nil

local knownEarned: { [string]: boolean } = {}
local hasBaseline = false
local attrBadges: { [string]: boolean } = {}
local toastedSession: { [string]: boolean } = {}
local badgeToastQueue: { string } = {}
local toastShowing = false

local render: (state: any) -> ()

local pumpBadgeToasts: () -> ()

local function showBadgeToast(key: string)
	local pal = UiKit.PALETTE
	local payload = BadgeHelper.earnedToast(key)
	local textScale = math.max(1, UiKit.textScale())
	local toastTitleH = math.max(20, math.floor(20 * textScale + 0.5))
	local toastSubH = math.max(24, math.floor(30 * textScale + 0.5))
	local bannerH = math.max(56, 12 + toastTitleH + toastSubH)
	toastShowing = true
	UiKit.playFeedback("success")

	local banner = Instance.new("Frame")
	banner.Name = "BadgeEarnedToast"
	banner.AnchorPoint = Vector2.new(0.5, 1)
	banner.Position = UDim2.new(0.5, 0, 1, -106)
	banner.Size = UDim2.new(0.86, 0, 0, bannerH)
	banner.BackgroundColor3 = pal.INK
	banner.BackgroundTransparency = 0.06
	banner.Active = false
	banner.ZIndex = 20
	banner.Parent = gui
	round(banner, 10)
	addStroke(banner, pal.GOLD, 2, 0.1)

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(340, bannerH)
	limit.MinSize = Vector2.new(220, 48)
	limit.Parent = banner

	local emblem = Instance.new("Frame")
	emblem.Position = UDim2.fromOffset(8, 8)
	emblem.Size = UDim2.fromOffset(40, 40)
	emblem.BackgroundColor3 = pal.CARD
	emblem.Parent = banner
	round(emblem, 8)
	addStroke(emblem, pal.GOLD, 1.5, 0.15)

	if payload.rbxassetid ~= "" then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(0.85, 0.85)
		img.Image = payload.rbxassetid
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = emblem
	else
		local tagLbl = Instance.new("TextLabel")
		tagLbl.BackgroundTransparency = 1
		tagLbl.Size = UDim2.fromScale(1, 1)
		tagLbl.Font = F.TITLE
		tagLbl.TextColor3 = pal.GOLD
		tagLbl.TextScaled = true
		tagLbl.Text = payload.tag
		tagLbl.Parent = emblem
		local tagLim = Instance.new("UITextSizeConstraint")
		tagLim.MaxTextSize = 15
		tagLim.MinTextSize = UiKit.MIN_BODY_TEXT
		tagLim.Parent = tagLbl
	end

	local toastTitle =
		text(banner, UDim2.new(1, -64, 0, toastTitleH), UDim2.fromOffset(56, 6), 14, true)
	toastTitle.TextColor3 = pal.GOLD
	toastTitle.TextScaled = true
	toastTitle.Text = payload.title
	local ttLim = Instance.new("UITextSizeConstraint")
	ttLim.MaxTextSize = math.max(14, UiKit.fontSize(14))
	ttLim.MinTextSize = UiKit.MIN_BODY_TEXT
	ttLim.Parent = toastTitle

	local toastSub = text(
		banner,
		UDim2.new(1, -64, 0, toastSubH),
		UDim2.fromOffset(56, 6 + toastTitleH),
		UiKit.MIN_BODY_TEXT,
		false
	)
	toastSub.TextColor3 = pal.TEXT
	toastSub.TextScaled = true
	toastSub.TextWrapped = true
	toastSub.TextTruncate = Enum.TextTruncate.AtEnd
	toastSub.Text = payload.subtitle
	local tsLim = Instance.new("UITextSizeConstraint")
	tsLim.MaxTextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
	tsLim.MinTextSize = UiKit.MIN_BODY_TEXT
	tsLim.Parent = toastSub

	if not Motion.isReduced(player) then
		banner.Position = UDim2.new(0.5, 0, 1, -86)
		Motion.tween(
			banner,
			TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, 1, -106) },
			{ player = player }
		)
	end

	task.delay(3.2, function()
		if not banner.Parent then
			toastShowing = false
			pumpBadgeToasts()
			return
		end
		if not Motion.isReduced(player) then
			Motion.tween(
				banner,
				TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.new(0.5, 0, 1, -86), BackgroundTransparency = 1 },
				{
					player = player,
					onComplete = function()
						if banner.Parent then
							banner:Destroy()
						end
						toastShowing = false
						pumpBadgeToasts()
					end,
				}
			)
			Debris:AddItem(banner, 0.35)
			return
		end
		banner:Destroy()
		toastShowing = false
		pumpBadgeToasts()
	end)
end

pumpBadgeToasts = function()
	if toastShowing or #badgeToastQueue == 0 then
		return
	end
	local nextKey = table.remove(badgeToastQueue, 1)
	if nextKey then
		showBadgeToast(nextKey)
	end
end

local function enqueueBadgeToast(key: string)
	if typeof(key) ~= "string" or key == "" or toastedSession[key] then
		return
	end
	toastedSession[key] = true
	if #badgeToastQueue >= 6 then
		table.remove(badgeToastQueue, 1)
	end
	table.insert(badgeToastQueue, key)
	pumpBadgeToasts()
end

local function currentBadgeStats(): { [string]: any }
	local goalRaw = player:GetAttribute("GoalIndex")
	local goalIndex = if typeof(goalRaw) == "number" then goalRaw else nil
	return BadgeHelper.buildStats(lastState, attrBadges, goalIndex)
end

local function syncEarnedBadges(allowToast: boolean)
	local statsTable = currentBadgeStats()
	if not hasBaseline and lastState == nil and not allowToast then
		return
	end
	local gained = BadgeHelper.newlyEarned(knownEarned, statsTable)
	for _, key in gained do
		knownEarned[key] = true
		if allowToast and hasBaseline then
			enqueueBadgeToast(key)
		end
	end
	if not hasBaseline and lastState ~= nil then
		hasBaseline = true
	end
end

local function ingestBadgeAttribute(attrName: string, value: any): boolean
	local changed = false
	if
		(attrName == "LastEarnedBadge" or attrName == "BadgeEarned")
		and typeof(value) == "string"
	then
		if value ~= "" and BadgeHelper.get(value) ~= nil then
			if not attrBadges[value] then
				attrBadges[value] = true
				changed = true
			end
			if not knownEarned[value] then
				knownEarned[value] = true
				enqueueBadgeToast(value)
			end
		end
	elseif attrName == "BadgesEarned" and typeof(value) == "string" then
		for token in string.gmatch(value, "[^,%s]+") do
			if BadgeHelper.get(token) ~= nil and not attrBadges[token] then
				attrBadges[token] = true
				changed = true
			end
		end
	elseif string.sub(attrName, 1, 6) == "Badge_" and value == true then
		local key = string.sub(attrName, 7)
		if BadgeHelper.get(key) ~= nil and not attrBadges[key] then
			attrBadges[key] = true
			changed = true
		end
	elseif attrName == "GoalIndex" then
		changed = true
	end
	return changed
end

do
	for attrName, value in player:GetAttributes() do
		ingestBadgeAttribute(attrName, value)
	end
	player.AttributeChanged:Connect(function(attrName: string)
		if ingestBadgeAttribute(attrName, player:GetAttribute(attrName)) then
			syncEarnedBadges(true)
			if frame.Visible and activeTab == "Badges" then
				render(lastState)
			end
		end
	end)
end

local function requestOpen()
	pendingToken += 1
	local token = pendingToken
	isLoading = true
	errorText = nil
	Remotes.get("TitleAction"):FireServer("open")
	task.delay(4, function()
		if pendingToken == token and isLoading then
			isLoading = false
			errorText = Strings.t("STATS_LOAD_ERROR")
			if frame.Visible then
				render(lastState)
			end
		end
	end)
end

local function clearContainer(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function addMessageRow(message: string, color: Color3, showRetry: boolean)
	local pal = UiKit.PALETTE
	local msgH = math.max(44, UiKit.fontSize(14) * 3 + 12)
	local box = Instance.new("Frame")
	box.Size = UDim2.new(1, 0, 0, if showRetry then msgH + 60 else msgH + 14)
	box.BackgroundColor3 = pal.ROW
	box.Parent = list
	round(box, 6)

	local msg = text(box, UDim2.new(1, -16, 0, msgH), UDim2.fromOffset(8, 6), 14, false)
	msg.TextXAlignment = Enum.TextXAlignment.Center
	msg.TextColor3 = color
	msg.TextScaled = true
	msg.TextWrapped = true
	msg.TextTruncate = Enum.TextTruncate.AtEnd
	msg.Text = message
	local msgLim = Instance.new("UITextSizeConstraint")
	msgLim.MaxTextSize = math.max(14, UiKit.fontSize(14))
	msgLim.MinTextSize = UiKit.MIN_BODY_TEXT
	msgLim.Parent = msg

	if showRetry then
		local retry = Instance.new("TextButton")
		retry.Size = UDim2.fromOffset(140, 44)
		retry.Position = UDim2.new(0.5, -70, 0, msgH + 10)
		retry.BackgroundColor3 = pal.BLUE
		retry.TextColor3 = pal.TEXT
		retry.Font = F.BOLD
		retry.TextSize = 15
		retry.Text = Strings.t("RETRY")
		retry.Parent = box
		round(retry, 8)
		UiKit.wireFeedback(retry, "click")
		retry.Activated:Connect(function()
			requestOpen()
			render(lastState)
		end)
		retryControl = retry
		primaryControl = retry
	end
end

local function addBadgeStateCard(descriptor: BadgeHelper.StateDescriptor)
	local pal = UiKit.PALETTE
	local detailH = math.max(40, UiKit.fontSize(14) * 3 + 8)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, if descriptor.showRetry then detailH + 88 else detailH + 42)
	card.BackgroundColor3 = if descriptor.tone == "error" then pal.ROW else pal.CARD
	card.Parent = badgeStateHost
	round(card, 8)
	addStroke(
		card,
		if descriptor.tone == "error" then pal.ERROR else pal.MUTED,
		1.5,
		if descriptor.tone == "error" then 0.2 else 0.35
	)

	local heading = text(card, UDim2.new(1, -16, 0, 24), UDim2.fromOffset(8, 8), 15, true)
	heading.TextXAlignment = Enum.TextXAlignment.Center
	heading.TextColor3 = if descriptor.tone == "error" then pal.ERROR else pal.TEXT
	heading.TextScaled = true
	heading.TextTruncate = Enum.TextTruncate.AtEnd
	heading.Text = descriptor.title
	local hLim = Instance.new("UITextSizeConstraint")
	hLim.MaxTextSize = math.max(15, UiKit.fontSize(15))
	hLim.MinTextSize = UiKit.MIN_BODY_TEXT
	hLim.Parent = heading

	local detail = text(
		card,
		UDim2.new(1, -20, 0, detailH),
		UDim2.fromOffset(10, 34),
		UiKit.MIN_BODY_TEXT,
		false
	)
	detail.TextXAlignment = Enum.TextXAlignment.Center
	detail.TextColor3 = pal.MUTED
	detail.TextScaled = true
	detail.TextWrapped = true
	detail.TextTruncate = Enum.TextTruncate.AtEnd
	detail.Text = descriptor.detail
	local dLim = Instance.new("UITextSizeConstraint")
	dLim.MaxTextSize = math.max(14, UiKit.fontSize(14))
	dLim.MinTextSize = UiKit.MIN_BODY_TEXT
	dLim.Parent = detail

	if descriptor.showRetry then
		local retry = Instance.new("TextButton")
		retry.Name = "Retry"
		retry.Size = UDim2.fromOffset(140, 44)
		retry.Position = UDim2.new(0.5, -70, 0, detailH + 38)
		retry.BackgroundColor3 = pal.BLUE
		retry.TextColor3 = pal.TEXT
		retry.Font = F.BOLD
		retry.TextSize = 15
		retry.Text = descriptor.retryLabel
		retry.Parent = card
		round(retry, 8)
		UiKit.wireFeedback(retry, "click")
		retry.Activated:Connect(function()
			requestOpen()
			render(lastState)
		end)
		retryControl = retry
		primaryControl = retry
	end
end

local function createBadgeCard(meta: BadgeHelper.BadgeMeta, badgeStats: { [string]: any })
	local pal = UiKit.PALETTE
	local detail = BadgeHelper.progressDetail(meta.key, badgeStats)
	local vis = BadgeHelper.visualFor(detail.earned)

	local card = Instance.new("Frame")
	card.Name = "Badge_" .. meta.key
	card.LayoutOrder = meta.order
	card.BackgroundColor3 = vis.cardColor
	card.Selectable = false
	card.Parent = badgeGridHost
	round(card, 8)
	local cardStrokeColor = if UiKit.meetsChromeContrast(vis.frameColor, vis.cardColor)
		then vis.frameColor
		else pal.MUTED
	addStroke(
		card,
		cardStrokeColor,
		vis.borderThickness,
		if detail.earned then vis.borderTransparency else 0.35
	)

	local iconBox = Instance.new("Frame")
	if vis.showLock then
		iconBox.AnchorPoint = Vector2.new(0, 0)
		iconBox.Position = UDim2.fromOffset(8, 8)
	else
		iconBox.AnchorPoint = Vector2.new(0.5, 0)
		iconBox.Position = UDim2.new(0.5, 0, 0, 8)
	end
	iconBox.Size = UDim2.fromOffset(44, 44)
	iconBox.BackgroundColor3 = if detail.earned then pal.CARD else pal.TRACK
	iconBox.Parent = card
	round(iconBox, 8)
	addStroke(
		iconBox,
		cardStrokeColor,
		if detail.earned then 1.5 else 1,
		if detail.earned then 0.15 else 0.4
	)

	local iconImg = Instance.new("ImageLabel")
	iconImg.Name = "Art"
	iconImg.BackgroundTransparency = 1
	iconImg.AnchorPoint = Vector2.new(0.5, 0.5)
	iconImg.Position = UDim2.fromScale(0.5, 0.5)
	iconImg.Size = UDim2.fromScale(0.84, 0.84)
	iconImg.ScaleType = Enum.ScaleType.Fit
	iconImg:SetAttribute("AssetFile", meta.assetFile)
	iconImg.Parent = iconBox

	if meta.rbxassetid ~= "" then
		iconImg.Image = meta.rbxassetid
		iconImg.ImageColor3 = vis.imageColor
		iconImg.ImageTransparency = vis.imageTransparency
		iconImg.Visible = true
	else
		iconImg.Visible = false
		local emblem = Instance.new("TextLabel")
		emblem.BackgroundTransparency = 1
		emblem.Size = UDim2.fromScale(1, 1)
		emblem.Font = F.TITLE
		emblem.TextScaled = true
		emblem.Text = meta.tag
		emblem.TextColor3 = if detail.earned then pal.GOLD else pal.MUTED
		emblem.TextTransparency = if detail.earned then 0 else 0.15
		emblem.Parent = iconBox
		local embLim = Instance.new("UITextSizeConstraint")
		embLim.MaxTextSize = math.max(16, UiKit.fontSize(16))
		embLim.MinTextSize = UiKit.MIN_BODY_TEXT
		embLim.Parent = emblem
	end

	local textScale = math.max(1, UiKit.textScale())
	local nameH = math.max(20, math.floor(26 * textScale + 0.5))
	local progH = math.max(18, math.floor(20 * textScale + 0.5))
	local descTop = 55 + nameH + 2
	local descReserve = descTop + progH + 14

	if vis.showLock then
		local lockPill = Instance.new("TextLabel")
		lockPill.Name = "LockIndicator"
		lockPill.AnchorPoint = Vector2.new(1, 0)
		lockPill.Position = UDim2.new(1, -6, 0, 8)
		lockPill.Size = UDim2.fromOffset(
			math.clamp(math.floor(56 * textScale + 0.5), 58, 76),
			math.max(20, math.floor(18 * textScale + 0.5))
		)
		lockPill.BackgroundColor3 = pal.INK
		lockPill.BackgroundTransparency = 0.08
		lockPill.Font = F.BOLD
		lockPill.TextColor3 = pal.MUTED
		lockPill.TextScaled = true
		lockPill.TextTruncate = Enum.TextTruncate.AtEnd
		lockPill.Text = vis.lockText
		lockPill.ZIndex = 3
		lockPill.Parent = card
		round(lockPill, 4)
		addStroke(
			lockPill,
			if UiKit.meetsChromeContrast(vis.frameColor, pal.INK) then vis.frameColor else pal.MUTED,
			1,
			0.35
		)
		local lockPad = Instance.new("UIPadding")
		lockPad.PaddingLeft = UDim.new(0, 3)
		lockPad.PaddingRight = UDim.new(0, 3)
		lockPad.Parent = lockPill
		local lockLim = Instance.new("UITextSizeConstraint")
		lockLim.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.MIN_BODY_TEXT))
		lockLim.MinTextSize = UiKit.MIN_BODY_TEXT
		lockLim.Parent = lockPill
	end

	local nameLbl =
		text(card, UDim2.new(1, -10, 0, nameH), UDim2.fromOffset(5, 55), UiKit.MIN_BODY_TEXT, true)
	nameLbl.TextXAlignment = Enum.TextXAlignment.Center
	nameLbl.TextColor3 = vis.titleColor
	nameLbl.TextWrapped = true
	nameLbl.TextScaled = true
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.Text = meta.title
	local nameLim = Instance.new("UITextSizeConstraint")
	nameLim.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.MIN_BODY_TEXT))
	nameLim.MinTextSize = UiKit.MIN_BODY_TEXT
	nameLim.Parent = nameLbl

	local descLbl = text(
		card,
		UDim2.new(1, -10, 1, -descReserve),
		UDim2.fromOffset(5, descTop),
		UiKit.MIN_BODY_TEXT,
		false
	)
	descLbl.TextXAlignment = Enum.TextXAlignment.Center
	descLbl.TextColor3 = pal.MUTED
	descLbl.TextWrapped = true
	descLbl.TextScaled = true
	descLbl.TextTruncate = Enum.TextTruncate.AtEnd
	descLbl.Text = meta.description
	local descLim = Instance.new("UITextSizeConstraint")
	descLim.MaxTextSize =
		math.max(UiKit.MIN_BODY_TEXT, math.min(18, UiKit.fontSize(UiKit.MIN_BODY_TEXT)))
	descLim.MinTextSize = UiKit.MIN_BODY_TEXT
	descLim.Parent = descLbl

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0, 1)
	track.Position = UDim2.new(0, 8, 1, -(progH + 8))
	track.Size = UDim2.new(1, -16, 0, 6)
	track.BackgroundColor3 = pal.TRACK
	track.BorderSizePixel = 0
	track.Parent = card
	round(track, 3)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(detail.progress, 1)
	fill.BackgroundColor3 = vis.barColor
	fill.BorderSizePixel = 0
	fill.Parent = track
	round(fill, 3)

	local progLbl = text(
		card,
		UDim2.new(1, -12, 0, progH),
		UDim2.new(0, 6, 1, -(progH + 2)),
		UiKit.MIN_BODY_TEXT,
		detail.earned
	)
	progLbl.TextXAlignment = Enum.TextXAlignment.Center
	progLbl.TextColor3 = if detail.earned then pal.GOLD else pal.MUTED
	progLbl.TextScaled = true
	progLbl.Text = detail.label
	local progLim = Instance.new("UITextSizeConstraint")
	progLim.MaxTextSize =
		math.max(UiKit.MIN_BODY_TEXT, math.min(18, UiKit.fontSize(UiKit.MIN_BODY_TEXT)))
	progLim.MinTextSize = UiKit.MIN_BODY_TEXT
	progLim.Parent = progLbl
end

local function updateTabChrome(badgeStats: { [string]: any }?)
	local pal = UiKit.PALETTE
	local onStats = activeTab == "Stats"
	bodyScroll.Visible = onStats
	badgeScroll.Visible = not onStats

	titleLabel.Text = if onStats then Strings.t("STATS_TITLE") else Strings.t("BADGES_TAB")

	statsTabBtn.BackgroundColor3 = if onStats then pal.ROW_ACTIVE else pal.CARD
	statsTabBtn.TextColor3 = if onStats then pal.TEXT else pal.MUTED
	statsTabStroke.Color = if onStats then pal.GOLD else pal.MUTED
	statsTabStroke.Thickness = if onStats then 1.5 else 1
	statsTabStroke.Transparency = if onStats then 0.2 else 0.35

	badgesTabBtn.BackgroundColor3 = if not onStats then pal.ROW_ACTIVE else pal.CARD
	badgesTabBtn.TextColor3 = if not onStats then pal.TEXT else pal.MUTED
	badgesTabStroke.Color = if not onStats then pal.GOLD else pal.MUTED
	badgesTabStroke.Thickness = if not onStats then 1.5 else 1
	badgesTabStroke.Transparency = if not onStats then 0.2 else 0.35

	if badgeStats then
		local earnedCount, totalCount = BadgeHelper.countEarned(badgeStats)
		badgesTabBtn.Text = Strings.fmt("BADGES_TAB_COUNT_FMT", earnedCount, totalCount)
	else
		badgesTabBtn.Text = Strings.t("BADGES_TAB")
	end
end

render = function(state: any)
	local prevSelectedTitleId: string? = nil
	local currentSelection = GuiService.SelectedObject
	if currentSelection and currentSelection:IsDescendantOf(list) then
		local tid = currentSelection:GetAttribute("TitleId")
		if typeof(tid) == "string" then
			prevSelectedTitleId = tid
		end
	end

	clearContainer(list)
	clearContainer(badgeGridHost)
	clearContainer(badgeStateHost)
	primaryControl = nil
	retryControl = nil
	local titleRows: { TextButton } = {}
	local restoredRow: TextButton? = nil

	local badgeStats = if state then currentBadgeStats() else nil
	updateTabChrome(badgeStats)
	refreshSeasonSection()

	local pal = UiKit.PALETTE
	if activeTab == "Stats" then
		if errorText then
			stats.Text = Strings.t("UNAVAILABLE")
			addMessageRow(Strings.fmt("STATS_ERROR_PREFIX_FMT", errorText), pal.ERROR, true)
		elseif isLoading and not state then
			stats.Text = Strings.t("LOADING")
			addMessageRow(Strings.t("STATS_LOADING_LIST"), pal.MUTED, false)
		elseif not state then
			stats.Text = "-"
			addMessageRow(Strings.t("STATS_EMPTY"), pal.MUTED, true)
		else
			stats.Text = Strings.fmt("STATS_SESSION_FMT", minutes(state.session or 0))
			local numbers = {
				money(state.earned or 0),
				tostring(state.stripped or 0),
				tostring(state.contracts or 0),
				tostring(state.codex or 0),
				tostring(state.tier or 0),
				tostring(state.bestStreak or 0),
				if typeof(state.bestLap) == "number" then LapRun.format(state.bestLap) else "-",
				if typeof(state.bestJump) == "number"
					then Strings.fmt("STATS_BEST_JUMP_FMT", state.bestJump)
					else "-",
				if typeof(state.bestSale) == "number" then money(state.bestSale) else "-",
			}
			for index, value in cardValues do
				value.Text = numbers[index]
			end
			local titles = if typeof(state.titles) == "table" then state.titles else {}
			if #titles == 0 then
				addMessageRow(Strings.t("TITLES_EMPTY"), pal.MUTED, false)
			else
				local titleRowH = math.max(52, UiKit.fontSize(36) + 18)
				for i, title in titles do
					local row = Instance.new("TextButton")
					row.LayoutOrder = i
					row.Size = UDim2.new(1, 0, 0, titleRowH)
					row.AutoButtonColor = title.earned
					row.BackgroundColor3 = if title.id == state.selected
						then pal.GREEN
						elseif title.earned then pal.ROW
						else pal.CARD
					row.TextColor3 = if title.earned then pal.TEXT else pal.MUTED
					row.Font = F.BODY
					row.TextScaled = true
					row.TextWrapped = true
					row.TextTruncate = Enum.TextTruncate.AtEnd
					row.TextXAlignment = Enum.TextXAlignment.Left
					local tag = if title.id == state.selected
						then Strings.t("STATS_TITLE_WORN")
						elseif title.earned then Strings.t("STATS_TITLE_EARNED")
						else Strings.t("STATS_TITLE_LOCKED")
					row.Text = string.format(
						"%s %s  -  %s",
						tag,
						title.name,
						if title.id == state.selected
							then Strings.t("STATS_TITLE_EQUIPPED")
							elseif title.earned then Strings.t("STATS_TITLE_TAP_WEAR")
							else title.how
					)
					row:SetAttribute("TitleId", title.id)
					row.Parent = list
					local rowPad = Instance.new("UIPadding")
					rowPad.PaddingLeft = UDim.new(0, 8)
					rowPad.PaddingRight = UDim.new(0, 8)
					rowPad.PaddingTop = UDim.new(0, 4)
					rowPad.PaddingBottom = UDim.new(0, 4)
					rowPad.Parent = row
					local rowLimit = Instance.new("UITextSizeConstraint")
					rowLimit.MaxTextSize = math.max(15, UiKit.fontSize(15))
					rowLimit.MinTextSize = UiKit.MIN_BODY_TEXT
					rowLimit.Parent = row
					round(row, 6)
					if title.id == state.selected then
						addStroke(row, pal.GOLD, 1.5, 0.2)
					elseif not title.earned then
						addStroke(row, pal.MUTED, 1, 0.45)
					end
					if title.earned then
						UiKit.wireFeedback(row, "click")
					end
					row.Activated:Connect(function()
						if title.earned then
							Remotes.get("TitleAction"):FireServer("select", title.id)
						end
					end)
					table.insert(titleRows, row)
					if prevSelectedTitleId and title.id == prevSelectedTitleId then
						restoredRow = row
					end
					if not primaryControl and title.earned then
						primaryControl = row
					end
				end
			end
		end
	else
		if errorText then
			stats.Text = Strings.t("UNAVAILABLE")
			badgeSummary.Visible = false
			badgeGridHost.Visible = false
			addBadgeStateCard(BadgeHelper.errorState(errorText))
		elseif isLoading and not state then
			stats.Text = Strings.t("LOADING")
			badgeSummary.Visible = false
			badgeGridHost.Visible = false
			addBadgeStateCard(BadgeHelper.emptyState("loading"))
		elseif not state then
			stats.Text = "-"
			badgeSummary.Visible = false
			badgeGridHost.Visible = false
			addBadgeStateCard(BadgeHelper.emptyState("empty"))
		else
			stats.Text = Strings.fmt("STATS_SESSION_FMT", minutes(state.session or 0))
			local entries = BadgeHelper.list()
			if #entries == 0 then
				badgeSummary.Visible = false
				badgeGridHost.Visible = false
				addBadgeStateCard(BadgeHelper.emptyState("empty"))
			else
				badgeSummary.Visible = true
				badgeGridHost.Visible = true
				local resolved = badgeStats :: { [string]: any }
				local earnedCount, totalCount = BadgeHelper.countEarned(resolved)
				badgeSummaryText.Text = Strings.fmt("BADGES_UNLOCKED_FMT", earnedCount, totalCount)
				summaryFill.Size =
					UDim2.fromScale(math.clamp(earnedCount / math.max(1, totalCount), 0, 1), 1)
				applyBadgeGridMetrics()
				for _, meta in entries do
					createBadgeCard(meta, resolved)
				end
			end
		end
	end

	local activeTabBtn: GuiObject = if activeTab == "Badges" then badgesTabBtn else statsTabBtn
	close.NextSelectionDown = activeTabBtn
	local hasSeasonBtns = activeTab == "Stats" and seasonSection.Visible
	local firstListControl: GuiObject? = if #titleRows > 0 then titleRows[1] else retryControl
	local firstTarget: GuiObject? = primaryControl or firstListControl

	if #titleRows > 0 then
		local topLink: GuiObject = if hasSeasonBtns then skillsQuickBtn else activeTabBtn
		for i, rowBtn in titleRows do
			rowBtn.NextSelectionLeft = rowBtn
			rowBtn.NextSelectionRight = rowBtn
			rowBtn.NextSelectionUp = if i > 1 then titleRows[i - 1] else topLink
			rowBtn.NextSelectionDown = if i < #titleRows then titleRows[i + 1] else rowBtn
		end
	elseif retryControl then
		local topLink: GuiObject = if hasSeasonBtns then skillsQuickBtn else activeTabBtn
		retryControl.NextSelectionUp = topLink
		retryControl.NextSelectionDown = retryControl
		retryControl.NextSelectionLeft = retryControl
		retryControl.NextSelectionRight = retryControl
	end

	if hasSeasonBtns then
		statsTabBtn.NextSelectionDown = skillsQuickBtn
		badgesTabBtn.NextSelectionDown = legacyQuickBtn
		skillsQuickBtn.NextSelectionDown = (firstListControl or skillsQuickBtn) :: GuiObject
		legacyQuickBtn.NextSelectionDown = (firstListControl or legacyQuickBtn) :: GuiObject
	elseif firstListControl then
		statsTabBtn.NextSelectionDown = firstListControl
		badgesTabBtn.NextSelectionDown = firstListControl
	else
		statsTabBtn.NextSelectionDown = statsTabBtn
		badgesTabBtn.NextSelectionDown = badgesTabBtn
	end

	local inputName = UserInputService:GetLastInputType().Name
	local isNav = UserInputService.GamepadEnabled
		or string.sub(inputName, 1, 7) == "Gamepad"
		or inputName == "Keyboard"
	if
		frame.Visible
		and isNav
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = restoredRow
			or firstTarget
			or (if hasSeasonBtns then skillsQuickBtn else nil)
			or activeTabBtn
			or close
	end
end

statsTabBtn.Activated:Connect(function()
	if activeTab ~= "Stats" then
		activeTab = "Stats"
		render(lastState)
	end
end)

badgesTabBtn.Activated:Connect(function()
	if activeTab ~= "Badges" then
		activeTab = "Badges"
		render(lastState)
	end
end)

Remotes.get("TitleState").OnClientEvent:Connect(function(state: any)
	pendingToken += 1
	isLoading = false
	if typeof(state) ~= "table" then
		errorText = "Invalid stats data received."
		if frame.Visible then
			render(lastState)
		end
		return
	end
	if typeof(state.error) == "string" and state.error ~= "" then
		errorText = state.error
		if frame.Visible then
			render(lastState)
		end
		return
	end
	errorText = nil
	local allowToast = hasBaseline
	lastState = state
	syncEarnedBadges(allowToast)
	if state.open then
		frame.Visible = true
	end
	render(state)
end)

button.Activated:Connect(function()
	if frame.Visible then
		frame.Visible = false
	else
		frame.Visible = true
		requestOpen()
		render(lastState)
	end
end)
close.Activated:Connect(function()
	frame.Visible = false
end)

local function applyPalette()
	local pal = UiKit.PALETTE
	button.BackgroundColor3 = pal.BLUE
	button.TextColor3 = pal.TEXT
	backdrop.BackgroundColor3 = pal.INK
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	titleLabel.TextColor3 = pal.TEXT
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	stats.TextColor3 = pal.MUTED
	for _, card in cardFrames do
		card.BackgroundColor3 = pal.CARD
	end
	for _, value in cardValues do
		value.TextColor3 = pal.GOLD
	end
	for _, caption in cardCaptions do
		caption.TextColor3 = pal.MUTED
	end
	seasonHeader.BackgroundColor3 = pal.CARD
	seasonHeaderStroke.Color = pal.GOLD
	seasonHeaderLabel.TextColor3 = pal.GOLD
	skillsQuickBtn.BackgroundColor3 = pal.BLUE
	skillsQuickBtn.TextColor3 = pal.TEXT
	legacyQuickBtn.BackgroundColor3 = pal.BLUE
	legacyQuickBtn.TextColor3 = pal.TEXT
	badgeSummary.BackgroundColor3 = pal.CARD
	badgeSummaryStroke.Color = pal.MUTED
	badgeSummaryText.TextColor3 = pal.GOLD
	summaryTrack.BackgroundColor3 = pal.TRACK
	summaryFill.BackgroundColor3 = pal.GOLD
	if frame.Visible then
		render(lastState)
	else
		updateTabChrome(if lastState then currentBadgeStats() else nil)
		refreshSeasonSection()
	end
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function setMax(inst: GuiObject, basePx: number)
	local lim = inst:FindFirstChildOfClass("UITextSizeConstraint")
	if lim then
		lim.MaxTextSize = math.max(basePx, UiKit.fontSize(basePx))
	end
end

local function applyTextScale()
	button.TextSize = math.clamp(UiKit.fontSize(18), UiKit.MIN_BODY_TEXT, 22)
	close.TextSize = math.clamp(UiKit.fontSize(22), UiKit.MIN_BODY_TEXT, 26)
	setMax(titleLabel, 22)
	setMax(stats, 14)
	setMax(statsTabBtn, 16)
	setMax(badgesTabBtn, 16)
	setMax(badgeSummaryText, 14)
	badgeSummary.Size = UDim2.new(1, -8, 0, math.max(40, UiKit.fontSize(14) * 2 + 12))
	setMax(seasonHeaderLabel, 14)
	seasonHeader.Size = UDim2.new(1, 0, 0, math.max(52, UiKit.fontSize(42) + 12))
	for _, value in cardValues do
		setMax(value, 24)
	end
	for _, caption in cardCaptions do
		setMax(caption, UiKit.MIN_BODY_TEXT)
	end
	applyStatsGridMetrics()
	local quickPx = math.clamp(UiKit.fontSize(14), UiKit.MIN_BODY_TEXT, 18)
	skillsQuickBtn.TextSize = quickPx
	legacyQuickBtn.TextSize = quickPx
	setMax(skillsQuickBtn, 18)
	setMax(legacyQuickBtn, 18)
	local skillLabelH = math.max(20, UiKit.fontSize(14) + 4)
	local skillPx = math.clamp(UiKit.fontSize(14), UiKit.MIN_BODY_TEXT, 20)
	for _, entry in skillRows do
		entry.row.Size = UDim2.new(1, 0, 0, math.max(44, skillLabelH + 22))
		entry.titleLabel.Size = UDim2.new(0.58, -12, 0, skillLabelH)
		entry.titleLabel.TextSize = skillPx
		entry.countLabel.Position = UDim2.new(0.58, 2, 0, 4)
		entry.countLabel.Size = UDim2.new(0.42, -12, 0, skillLabelH)
		entry.countLabel.TextSize = skillPx
		entry.track.Position = UDim2.fromOffset(10, skillLabelH + 8)
	end
	applyBadgeGridMetrics()
	if frame.Visible then
		render(lastState)
	end
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
