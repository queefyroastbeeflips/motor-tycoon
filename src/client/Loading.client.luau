--!strict
-- Branded loading screen and respawn transition (G17).
-- Features a Motor Tycoon badge/mark, progress bar driven by ContentProvider:PreloadAsync,
-- rotating tips from Config/Guide + fallback tips, bounded MAX_SECONDS safety cap,
-- and a reduced-motion-aware fade overlay for player.CharacterRemoving / CharacterAdded.
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Audio = require(Config:WaitForChild("Audio"))
local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local LoadingHelper = require(script.Parent:WaitForChild("LoadingHelper"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local F = UiKit.FONTS

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function currentViewport(): (number, number)
	local camera = Workspace.CurrentCamera
	if camera and camera.ViewportSize.X > 100 and camera.ViewportSize.Y > 100 then
		return camera.ViewportSize.X, camera.ViewportSize.Y
	end
	return 1280, 720
end

local function fadeDescendants(root: Instance, duration: number, targetAlpha: number)
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, node in root:GetDescendants() do
		if node:IsA("TextLabel") then
			if node.BackgroundTransparency < 1 then
				Motion.tween(
					node,
					info,
					{ TextTransparency = targetAlpha, BackgroundTransparency = targetAlpha },
					{ player = player }
				)
			else
				Motion.tween(node, info, { TextTransparency = targetAlpha }, { player = player })
			end
		elseif node:IsA("UIStroke") then
			Motion.tween(node, info, { Transparency = targetAlpha }, { player = player })
		elseif node:IsA("Frame") and node.BackgroundTransparency < 1 then
			Motion.tween(node, info, { BackgroundTransparency = targetAlpha }, { player = player })
		end
	end
end

-- ---- Initial branded loading screen ----
local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.Parent = playerGui

local background = Instance.new("Frame")
background.Name = "Backdrop"
background.Size = UDim2.fromScale(1, 1)
background.BackgroundColor3 = UiKit.PALETTE.INK
background.BorderSizePixel = 0
background.Active = true
background.Selectable = false
background.Parent = gui

local container = Instance.new("Frame")
container.Name = "Card"
container.AnchorPoint = Vector2.new(0.5, 0.5)
container.Position = UDim2.fromScale(0.5, 0.5)
container.Size = UDim2.fromOffset(520, 0)
container.AutomaticSize = Enum.AutomaticSize.Y
container.BackgroundTransparency = 1
container.Parent = background

local stack = Instance.new("UIListLayout")
stack.FillDirection = Enum.FillDirection.Vertical
stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
stack.VerticalAlignment = Enum.VerticalAlignment.Center
stack.SortOrder = Enum.SortOrder.LayoutOrder
stack.Padding = UDim.new(0, 12)
stack.Parent = container

-- Motor Tycoon logo badge/mark (pure vector UI primitives so it always renders crisp).
local badge = Instance.new("Frame")
badge.Name = "LogoBadge"
badge.LayoutOrder = 1
badge.Size = UDim2.fromOffset(72, 72)
badge.BackgroundColor3 = UiKit.PALETTE.CARD
badge.BorderSizePixel = 0
badge.Parent = container
local badgeCorner = Instance.new("UICorner")
badgeCorner.CornerRadius = UDim.new(0, 14)
badgeCorner.Parent = badge
local badgeStroke = Instance.new("UIStroke")
badgeStroke.Color = UiKit.PALETTE.GOLD
badgeStroke.Thickness = 2.5
badgeStroke.Parent = badge

local badgeDiamond = Instance.new("Frame")
badgeDiamond.AnchorPoint = Vector2.new(0.5, 0.5)
badgeDiamond.Position = UDim2.fromScale(0.5, 0.48)
badgeDiamond.Size = UDim2.fromScale(0.62, 0.62)
badgeDiamond.Rotation = 45
badgeDiamond.BackgroundColor3 = UiKit.PALETTE.GOLD
badgeDiamond.BackgroundTransparency = 0.86
badgeDiamond.BorderSizePixel = 0
badgeDiamond.Parent = badge
local diamondCorner = Instance.new("UICorner")
diamondCorner.CornerRadius = UDim.new(0, 6)
diamondCorner.Parent = badgeDiamond

local badgeAccent = Instance.new("Frame")
badgeAccent.AnchorPoint = Vector2.new(0.5, 1)
badgeAccent.Position = UDim2.new(0.5, 0, 1, -6)
badgeAccent.Size = UDim2.new(0.66, 0, 0, 4)
badgeAccent.BackgroundColor3 = UiKit.PALETTE.GOLD
badgeAccent.BorderSizePixel = 0
badgeAccent.Parent = badge
local accentCorner = Instance.new("UICorner")
accentCorner.CornerRadius = UDim.new(1, 0)
accentCorner.Parent = badgeAccent

local badgeMark = Instance.new("TextLabel")
badgeMark.AnchorPoint = Vector2.new(0.5, 0.5)
badgeMark.Position = UDim2.fromScale(0.5, 0.45)
badgeMark.Size = UDim2.fromScale(0.84, 0.6)
badgeMark.BackgroundTransparency = 1
badgeMark.Font = F.TITLE
badgeMark.TextColor3 = UiKit.PALETTE.GOLD
badgeMark.TextScaled = true
badgeMark.Text = "MT"
badgeMark.Parent = badge

local title = Instance.new("TextLabel")
title.Name = "Title"
title.LayoutOrder = 2
title.Size = UDim2.new(1, 0, 0, 46)
title.AutomaticSize = Enum.AutomaticSize.Y
title.BackgroundTransparency = 1
title.Font = F.TITLE
title.TextSize = 40
title.TextColor3 = UiKit.PALETTE.GOLD
title.TextWrapped = true
title.Text = Strings.t("LOADING_TITLE")
title.Parent = container

local subtitle = Instance.new("TextLabel")
subtitle.Name = "Subtitle"
subtitle.LayoutOrder = 3
subtitle.Size = UDim2.new(1, 0, 0, 22)
subtitle.AutomaticSize = Enum.AutomaticSize.Y
subtitle.BackgroundTransparency = 1
subtitle.Font = F.BODY
subtitle.TextSize = 17
subtitle.TextColor3 = UiKit.PALETTE.MUTED
subtitle.TextWrapped = true
subtitle.Text = Strings.t("LOADING_SUBTITLE")
subtitle.Parent = container

local progressGroup = Instance.new("Frame")
progressGroup.Name = "ProgressGroup"
progressGroup.LayoutOrder = 4
progressGroup.Size = UDim2.new(1, 0, 0, 36)
progressGroup.AutomaticSize = Enum.AutomaticSize.Y
progressGroup.BackgroundTransparency = 1
progressGroup.Parent = container

local progressStack = Instance.new("UIListLayout")
progressStack.FillDirection = Enum.FillDirection.Vertical
progressStack.HorizontalAlignment = Enum.HorizontalAlignment.Center
progressStack.SortOrder = Enum.SortOrder.LayoutOrder
progressStack.Padding = UDim.new(0, 6)
progressStack.Parent = progressGroup

local track = Instance.new("Frame")
track.Name = "Track"
track.LayoutOrder = 1
track.Size = UDim2.new(1, 0, 0, 12)
track.BackgroundColor3 = UiKit.PALETTE.TRACK
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Parent = progressGroup
local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(1, 0)
trackCorner.Parent = track
local trackStroke = Instance.new("UIStroke")
trackStroke.Color = UiKit.PALETTE.ROW
trackStroke.Thickness = 1
trackStroke.Parent = track

local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = UiKit.PALETTE.GOLD
fill.BorderSizePixel = 0
fill.Parent = track
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = fill

local status = Instance.new("TextLabel")
status.Name = "Status"
status.LayoutOrder = 2
status.Size = UDim2.new(1, 0, 0, 20)
status.AutomaticSize = Enum.AutomaticSize.Y
status.BackgroundTransparency = 1
status.Font = F.BOLD
status.TextSize = 14
status.TextColor3 = UiKit.PALETTE.MUTED
status.Text = Strings.t("LOADING_STATUS") .. "  0%"
status.Parent = progressGroup

local tipCard = Instance.new("Frame")
tipCard.Name = "TipCard"
tipCard.LayoutOrder = 5
tipCard.Size = UDim2.fromScale(1, 0)
tipCard.AutomaticSize = Enum.AutomaticSize.Y
tipCard.BackgroundColor3 = UiKit.PALETTE.CARD
tipCard.BorderSizePixel = 0
tipCard.Parent = container
local tipCorner = Instance.new("UICorner")
tipCorner.CornerRadius = UDim.new(0, 10)
tipCorner.Parent = tipCard
local tipStroke = Instance.new("UIStroke")
tipStroke.Color = UiKit.PALETTE.ROW
tipStroke.Thickness = 1
tipStroke.Parent = tipCard
local tipPad = Instance.new("UIPadding")
tipPad.PaddingLeft = UDim.new(0, 12)
tipPad.PaddingRight = UDim.new(0, 12)
tipPad.PaddingTop = UDim.new(0, 10)
tipPad.PaddingBottom = UDim.new(0, 10)
tipPad.Parent = tipCard

local tipStack = Instance.new("UIListLayout")
tipStack.FillDirection = Enum.FillDirection.Vertical
tipStack.HorizontalAlignment = Enum.HorizontalAlignment.Center
tipStack.SortOrder = Enum.SortOrder.LayoutOrder
tipStack.Padding = UDim.new(0, 6)
tipStack.Parent = tipCard

local tipTag = Instance.new("TextLabel")
tipTag.Name = "TipTag"
tipTag.LayoutOrder = 1
tipTag.Size = UDim2.fromOffset(52, 24)
tipTag.AutomaticSize = Enum.AutomaticSize.X
tipTag.BackgroundColor3 = UiKit.PALETTE.GOLD
tipTag.Font = F.TITLE
tipTag.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(12))
tipTag.TextColor3 = UiKit.PALETTE.ON_GOLD
tipTag.Text = Strings.t("LOADING_TIP_TAG")
tipTag.Parent = tipCard
local tipTagPad = Instance.new("UIPadding")
tipTagPad.PaddingLeft = UDim.new(0, 6)
tipTagPad.PaddingRight = UDim.new(0, 6)
tipTagPad.Parent = tipTag
local tagCorner = Instance.new("UICorner")
tagCorner.CornerRadius = UDim.new(0, 6)
tagCorner.Parent = tipTag

local tipLabel = Instance.new("TextLabel")
tipLabel.Name = "Tip"
tipLabel.LayoutOrder = 2
tipLabel.Size = UDim2.new(1, 0, 0, 20)
tipLabel.AutomaticSize = Enum.AutomaticSize.Y
tipLabel.BackgroundTransparency = 1
tipLabel.Font = F.REGULAR
tipLabel.TextSize = 15
tipLabel.TextWrapped = true
tipLabel.TextColor3 = UiKit.PALETTE.TEXT
tipLabel.Parent = tipCard

local respawnCurtain: Frame? = nil
local respawnLabel: TextLabel? = nil

local function applyPalette()
	local pal = UiKit.PALETTE
	if gui.Parent then
		background.BackgroundColor3 = pal.INK
		badge.BackgroundColor3 = pal.CARD
		badgeStroke.Color = pal.GOLD
		badgeDiamond.BackgroundColor3 = pal.GOLD
		badgeAccent.BackgroundColor3 = pal.GOLD
		badgeMark.TextColor3 = pal.GOLD
		title.TextColor3 = pal.GOLD
		subtitle.TextColor3 = pal.MUTED
		track.BackgroundColor3 = pal.TRACK
		trackStroke.Color = pal.ROW
		fill.BackgroundColor3 = pal.GOLD
		status.TextColor3 = pal.MUTED
		tipCard.BackgroundColor3 = pal.CARD
		tipStroke.Color = pal.ROW
		tipTag.BackgroundColor3 = pal.GOLD
		tipTag.TextColor3 = pal.ON_GOLD
		tipLabel.TextColor3 = pal.TEXT
	end
	if respawnCurtain and respawnCurtain.Parent then
		respawnCurtain.BackgroundColor3 = pal.INK
	end
	if respawnLabel and respawnLabel.Parent then
		respawnLabel.TextColor3 = pal.GOLD
	end
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function applyLoadingLayout()
	local vw, vh = currentViewport()
	local layout = LoadingHelper.loadingCardLayout(vw, vh, UiKit.textScale())
	local subPx = math.max(UiKit.MIN_BODY_TEXT, layout.subtitleSize)
	local statusPx = math.max(UiKit.MIN_BODY_TEXT, layout.statusSize)
	local tipPx = math.max(UiKit.MIN_BODY_TEXT, layout.tipSize)
	local tipTagPx = math.clamp(UiKit.fontSize(12), UiKit.MIN_BODY_TEXT, 18)
	container.Size = UDim2.fromOffset(layout.cardWidth, 0)
	stack.Padding = UDim.new(0, if layout.compact then 8 else 12)
	badge.Size = UDim2.fromOffset(layout.badgeSize, layout.badgeSize)
	title.TextSize = layout.titleSize
	title.Size = UDim2.new(1, 0, 0, layout.titleSize + 4)
	subtitle.TextSize = subPx
	subtitle.Size = UDim2.new(1, 0, 0, subPx + 4)
	track.Size = UDim2.new(1, 0, 0, layout.barHeight)
	status.TextSize = statusPx
	tipTag.TextSize = tipTagPx
	tipTag.Size = UDim2.fromOffset(52, tipTagPx + 8)
	tipLabel.TextSize = tipPx
	tipPad.PaddingTop = UDim.new(0, if layout.compact then 8 else 10)
	tipPad.PaddingBottom = UDim.new(0, if layout.compact then 8 else 10)
end

applyLoadingLayout()

local layoutConns: { RBXScriptConnection } = {}
local camConn: RBXScriptConnection? = nil
local function watchCamera(camera: Camera?)
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	if camera then
		camConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLoadingLayout)
	end
	applyLoadingLayout()
end
watchCamera(Workspace.CurrentCamera)
table.insert(
	layoutConns,
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watchCamera(Workspace.CurrentCamera)
	end)
)
table.insert(
	layoutConns,
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyLoadingLayout)
)

gui.Destroying:Connect(function()
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	for _, conn in layoutConns do
		conn:Disconnect()
	end
end)

-- Tip rotator combining Config/Guide.STEPS tips with Strings.loadingTips().
local tips = LoadingHelper.buildTips()
local tipIndex = math.random(1, #tips)
local closed = false

task.spawn(function()
	while not closed do
		tipLabel.Text = LoadingHelper.tipAt(tips, tipIndex)
		tipIndex = LoadingHelper.nextTipIndex(tipIndex, #tips)
		task.wait(LoadingHelper.TIP_SECONDS)
	end
end)

-- Collect UI & configured game assets for ContentProvider:PreloadAsync.
-- Audio IDs must be wrapped in Sound instances so PreloadAsync requests AssetTypeId 3 (Audio)
-- instead of defaulting bare strings to Image ("Asset type does not match requested type").
local preloadTargets: { any } = { gui, Shared }
local tempPreloadInstances: { Instance } = {}
for _, child in playerGui:GetChildren() do
	if child ~= gui then
		table.insert(preloadTargets, child)
	end
end
for _, assetId in LoadingHelper.collectSoundIds(Audio.IDS :: any, Audio.UI_SOUNDS :: any) do
	local sound = Instance.new("Sound")
	sound.SoundId = assetId
	table.insert(preloadTargets, sound)
	table.insert(tempPreloadInstances, sound)
end
if typeof(IconSheet.SHEET_ID) == "string" and IconSheet.SHEET_ID ~= "" then
	local sheetImage = Instance.new("ImageLabel")
	sheetImage.Image = IconSheet.SHEET_ID
	table.insert(preloadTargets, sheetImage)
	table.insert(tempPreloadInstances, sheetImage)
end

local loadedAssets = 0
local totalAssets = #preloadTargets
local preloadDone = totalAssets == 0

if not preloadDone then
	task.spawn(function()
		local ok = pcall(function()
			ContentProvider:PreloadAsync(preloadTargets, function()
				loadedAssets += 1
			end)
		end)
		for _, temp in tempPreloadInstances do
			temp:Destroy()
		end
		if not ok then
			loadedAssets = totalAssets
		end
		preloadDone = true
	end)
end

local started = os.clock()
local shownProgress = 0

local function setProgress(ratio: number)
	local clamped = math.clamp(ratio, 0, 1)
	if clamped < shownProgress then
		clamped = shownProgress
	end
	shownProgress = clamped
	status.Text =
		string.format("%s  %d%%", Strings.t("LOADING_STATUS"), math.floor(clamped * 100 + 0.5))
	if Motion.isReduced(player) then
		Motion.cancel(fill)
		fill.Size = UDim2.fromScale(clamped, 1)
	else
		Motion.tween(
			fill,
			TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(clamped, 1) },
			{ player = player }
		)
	end
end

local function ready(): boolean
	return game:IsLoaded() and player.Character ~= nil
end

while true do
	local elapsed = os.clock() - started
	local isReady = ready()
	local assetsReady = preloadDone or elapsed >= LoadingHelper.PRELOAD_SOFT_CAP
	local progress = LoadingHelper.computeProgress(
		loadedAssets,
		totalAssets,
		elapsed,
		LoadingHelper.MIN_SECONDS,
		LoadingHelper.MAX_SECONDS,
		isReady and assetsReady
	)
	setProgress(progress)

	if
		LoadingHelper.shouldDismiss(
			elapsed,
			LoadingHelper.MIN_SECONDS,
			LoadingHelper.MAX_SECONDS,
			isReady,
			assetsReady
		)
	then
		break
	end
	task.wait(0.1)
end

closed = true
setProgress(1)
if not Motion.isReduced(player) then
	task.wait(0.08)
end

local durations = LoadingHelper.fadeDurations(Motion.isReduced(player))
local fadeInfo =
	TweenInfo.new(durations.loadingOut, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Motion.tween(background, fadeInfo, { BackgroundTransparency = 1 }, { player = player })
fadeDescendants(background, durations.loadingOut, 1)
task.wait(durations.loadingOut + 0.08)
gui:Destroy()

-- ---- Respawn fade transition (CharacterRemoving -> CharacterAdded) ----
local respawnGui = Instance.new("ScreenGui")
respawnGui.Name = "RespawnFade"
respawnGui.IgnoreGuiInset = true
respawnGui.ResetOnSpawn = false
respawnGui.DisplayOrder = 950
respawnGui.Enabled = false
respawnGui.Parent = playerGui

local curtain = Instance.new("Frame")
curtain.Name = "Curtain"
curtain.Size = UDim2.fromScale(1, 1)
curtain.BackgroundColor3 = UiKit.PALETTE.INK
curtain.BackgroundTransparency = 1
curtain.BorderSizePixel = 0
curtain.Active = false
curtain.Selectable = false
curtain.Parent = respawnGui
respawnCurtain = curtain

local rLabel = Instance.new("TextLabel")
rLabel.Name = "Status"
rLabel.AnchorPoint = Vector2.new(0.5, 0.5)
rLabel.Position = UDim2.fromScale(0.5, 0.5)
rLabel.Size = UDim2.fromOffset(280, 32)
rLabel.AutomaticSize = Enum.AutomaticSize.Y
rLabel.BackgroundTransparency = 1
rLabel.Font = F.BOLD
rLabel.TextSize = math.clamp(UiKit.fontSize(16), UiKit.MIN_BODY_TEXT, 24)
rLabel.TextWrapped = true
rLabel.TextColor3 = UiKit.PALETTE.GOLD
rLabel.TextTransparency = 1
rLabel.Text = Strings.t("LOADING_RESPAWN")
rLabel.Parent = curtain
respawnLabel = rLabel

local function syncRespawnScale()
	local vw = currentViewport()
	rLabel.Size = UDim2.fromOffset(math.min(320, math.max(200, vw - 32)), 32)
	rLabel.TextSize = math.clamp(UiKit.fontSize(16), UiKit.MIN_BODY_TEXT, 24)
end

syncRespawnScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(syncRespawnScale)
do
	local rCamConn: RBXScriptConnection? = nil
	local function bindRespawnCam(cam: Camera?)
		if rCamConn then
			rCamConn:Disconnect()
			rCamConn = nil
		end
		if cam then
			rCamConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(syncRespawnScale)
		end
		syncRespawnScale()
	end
	bindRespawnCam(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindRespawnCam(Workspace.CurrentCamera)
	end)
end

local respawnSeq = 0
local RESPAWN_SAFETY_TIMEOUT = 6

local function cleanupReducedMotion()
	if not Motion.isReduced(player) then
		return
	end
	if fill and fill.Parent then
		Motion.cancel(fill)
		fill.Size = UDim2.fromScale(shownProgress, 1)
	end
	if gui.Parent and closed then
		Motion.cancel(background)
		background.BackgroundTransparency = 1
		for _, node in background:GetDescendants() do
			if node:IsA("Frame") or node:IsA("TextLabel") or node:IsA("UIStroke") then
				Motion.cancel(node)
			end
		end
	end
	Motion.cancel(curtain)
	Motion.cancel(rLabel)
	if not respawnGui.Enabled then
		curtain.BackgroundTransparency = 1
		rLabel.TextTransparency = 1
	end
end

player:GetAttributeChangedSignal("Setting_reducedMotion"):Connect(cleanupReducedMotion)
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(cleanupReducedMotion)

local function fadeRespawnOut(seq: number)
	if respawnSeq ~= seq or not respawnGui.Enabled then
		return
	end
	local outTime = LoadingHelper.fadeDurations(Motion.isReduced(player)).respawnOut
	local outInfo = TweenInfo.new(outTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Motion.tween(curtain, outInfo, { BackgroundTransparency = 1 }, { player = player })
	Motion.tween(rLabel, outInfo, { TextTransparency = 1 }, { player = player })
	task.wait(outTime + 0.04)
	if respawnSeq == seq then
		respawnGui.Enabled = false
	end
end

player.CharacterRemoving:Connect(function()
	respawnSeq += 1
	local seq = respawnSeq
	syncRespawnScale()
	respawnGui.Enabled = true
	local inTime = LoadingHelper.fadeDurations(Motion.isReduced(player)).respawnIn
	local inInfo = TweenInfo.new(inTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Motion.tween(curtain, inInfo, { BackgroundTransparency = 0 }, { player = player })
	Motion.tween(rLabel, inInfo, { TextTransparency = 0 }, { player = player })

	task.delay(RESPAWN_SAFETY_TIMEOUT, function()
		if respawnSeq == seq and respawnGui.Enabled then
			fadeRespawnOut(seq)
		end
	end)
end)

player.CharacterAdded:Connect(function(character: Model)
	respawnSeq += 1
	local seq = respawnSeq
	if not respawnGui.Enabled then
		return
	end
	local waitStart = os.clock()
	while
		os.clock() - waitStart < 0.5
		and character.Parent
		and not character:FindFirstChild("HumanoidRootPart")
	do
		task.wait(0.05)
	end
	if respawnSeq ~= seq then
		return
	end
	fadeRespawnOut(seq)
end)
