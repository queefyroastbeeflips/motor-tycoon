--!strict
-- Goal marker: shows where the current objective is and how far. Off screen it sits at the edge, on the side to turn
-- to. Display only; GuideService picks the place.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Guide = require(Config:WaitForChild("Guide"))
local Objectives = require(Config:WaitForChild("Objectives"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local GuideHelper = require(script.Parent:WaitForChild("GuideHelper"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

local player = Players.LocalPlayer

local sessionStartedAt = os.clock()

local HIDE_WITHIN = 14 -- studs: close enough that the thing itself and its prompt are visible
local HIDE_YARD = 34
local HIDE_MACHINE = 22 -- a conveyor's prompt reaches this far from its middle
local MARGIN_X, MARGIN_TOP, MARGIN_BOTTOM = 80, 190, 150 -- top: clear of the goal banner

local gui = Instance.new("ScreenGui")
gui.Name = "GuideUi"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- under every panel and button
gui.Parent = player:WaitForChild("PlayerGui")

local marker = Instance.new("TextLabel")
marker.AnchorPoint = Vector2.new(0.5, 0.5)
marker.Size = UDim2.fromOffset(150, 50)
marker.BackgroundColor3 = UiKit.PALETTE.INK
marker.BackgroundTransparency = 0.08
marker.TextColor3 = UiKit.PALETTE.GOLD
marker.Font = F.BOLD
marker.TextScaled = true
marker.TextWrapped = true
marker.Visible = false
marker.Parent = gui
local markerStroke = Instance.new("UIStroke")
markerStroke.Name = "GuideHighlightStroke"
markerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
markerStroke.Color = UiKit.PALETTE.GOLD
markerStroke.Parent = marker
GuideHelper.highlightTarget(marker, Motion.isReduced(player), UiKit.PALETTE.GOLD, 0, 2)
local markerLimit = Instance.new("UITextSizeConstraint")
markerLimit.MaxTextSize = 14
markerLimit.MinTextSize = UiKit.MIN_BODY_TEXT
markerLimit.Parent = marker
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = marker

-- First-run step overlay (G11): wired to Config/Guide.STEPS, skippable, never blocks input.
UiKit.enforce(gui)

local overlay = Instance.new("Frame")
overlay.Name = "TutorialOverlay"
overlay.Active = false
overlay.AnchorPoint = Vector2.new(0.5, 0)
overlay.Position = UDim2.new(0.5, 0, 0, 62)
overlay.Size = UDim2.fromOffset(360, 94)
overlay.BackgroundColor3 = UiKit.PALETTE.INK
overlay.BackgroundTransparency = 0.08
overlay.Visible = false
overlay.Parent = gui

local oCorner = Instance.new("UICorner")
oCorner.CornerRadius = UDim.new(0, 10)
oCorner.Parent = overlay

local oStroke = Instance.new("UIStroke")
oStroke.Name = "GuideHighlightStroke"
oStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
oStroke.Color = UiKit.PALETTE.GOLD
oStroke.Parent = overlay
GuideHelper.highlightTarget(overlay, Motion.isReduced(player), UiKit.PALETTE.GOLD, 0, 1.5)

local overlayPaletteSync: (() -> ())? = nil

do
	local stepLabel = Instance.new("TextLabel")
	stepLabel.Size = UDim2.new(1, -112, 0, 22)
	stepLabel.Position = UDim2.fromOffset(10, 6)
	stepLabel.BackgroundTransparency = 1
	stepLabel.TextXAlignment = Enum.TextXAlignment.Left
	stepLabel.TextTruncate = Enum.TextTruncate.AtEnd
	stepLabel.Font = F.BOLD
	stepLabel.TextColor3 = UiKit.PALETTE.GOLD
	stepLabel.TextScaled = true
	stepLabel.Active = false
	stepLabel.Parent = overlay
	local sLimit = Instance.new("UITextSizeConstraint")
	sLimit.MaxTextSize = 15
	sLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	sLimit.Parent = stepLabel

	local bodyLabel = Instance.new("TextLabel")
	bodyLabel.Size = UDim2.new(1, -112, 1, -46)
	bodyLabel.Position = UDim2.fromOffset(10, 28)
	bodyLabel.BackgroundTransparency = 1
	bodyLabel.TextXAlignment = Enum.TextXAlignment.Left
	bodyLabel.TextYAlignment = Enum.TextYAlignment.Top
	bodyLabel.TextWrapped = true
	bodyLabel.TextTruncate = Enum.TextTruncate.AtEnd
	bodyLabel.Font = F.REGULAR
	bodyLabel.TextColor3 = UiKit.PALETTE.TEXT
	bodyLabel.TextScaled = true
	bodyLabel.Active = false
	bodyLabel.Parent = overlay
	local bLimit = Instance.new("UITextSizeConstraint")
	bLimit.MaxTextSize = UiKit.fontSize(14)
	bLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	bLimit.Parent = bodyLabel

	local dotsRow = Instance.new("Frame")
	dotsRow.Size = UDim2.new(1, -112, 0, 8)
	dotsRow.Position = UDim2.new(0, 10, 1, -14)
	dotsRow.BackgroundTransparency = 1
	dotsRow.Active = false
	dotsRow.Parent = overlay
	local dots: { Frame } = {}
	for i = 1, GuideHelper.stepCount() do
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(18, 5)
		dot.Position = UDim2.fromOffset((i - 1) * 24, 0)
		dot.BackgroundColor3 = UiKit.PALETTE.DISABLED
		dot.Active = false
		dot.Parent = dotsRow
		local dCorner = Instance.new("UICorner")
		dCorner.CornerRadius = UDim.new(1, 0)
		dCorner.Parent = dot
		dots[i] = dot
	end

	local nextBtn = Instance.new("TextButton")
	nextBtn.Name = "NextStep"
	nextBtn.AnchorPoint = Vector2.new(1, 0)
	nextBtn.Size = UDim2.fromOffset(92, 44)
	nextBtn.Position = UDim2.new(1, -6, 0, 4)
	nextBtn.BackgroundColor3 = UiKit.PALETTE.BLUE
	nextBtn.Font = F.BOLD
	nextBtn.TextColor3 = UiKit.PALETTE.TEXT
	nextBtn.TextScaled = true
	nextBtn.TextWrapped = true
	nextBtn.Text = Strings.t("NEXT")
	nextBtn.Parent = overlay
	local nCorner = Instance.new("UICorner")
	nCorner.CornerRadius = UDim.new(0, 8)
	nCorner.Parent = nextBtn
	local nLimit = Instance.new("UITextSizeConstraint")
	nLimit.MaxTextSize = UiKit.fontSize(14)
	nLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	nLimit.Parent = nextBtn

	local skipBtn = Instance.new("TextButton")
	skipBtn.Name = "SkipGuide"
	skipBtn.AnchorPoint = Vector2.new(1, 1)
	skipBtn.Size = UDim2.fromOffset(92, 44)
	skipBtn.Position = UDim2.new(1, -6, 1, -4)
	skipBtn.BackgroundColor3 = UiKit.PALETTE.ROW
	skipBtn.Font = F.BODY
	skipBtn.TextColor3 = UiKit.PALETTE.MUTED
	skipBtn.TextScaled = true
	skipBtn.TextWrapped = true
	skipBtn.Text = Strings.t("SKIP")
	skipBtn.Parent = overlay
	local kCorner = Instance.new("UICorner")
	kCorner.CornerRadius = UDim.new(0, 8)
	kCorner.Parent = skipBtn
	local kLimit = Instance.new("UITextSizeConstraint")
	kLimit.MaxTextSize = UiKit.fontSize(14)
	kLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	kLimit.Parent = skipBtn

	local currentStep = 1
	local manualStep = false
	local skipped = false
	local currentGoalId: string? = nil

	local function syncOverlayColors()
		local pal = UiKit.PALETTE
		overlay.BackgroundColor3 = pal.INK
		oStroke.Color = pal.GOLD
		stepLabel.TextColor3 = pal.GOLD
		bodyLabel.TextColor3 = pal.TEXT
		nextBtn.BackgroundColor3 = pal.BLUE
		nextBtn.TextColor3 = pal.TEXT
		skipBtn.BackgroundColor3 = pal.ROW
		skipBtn.TextColor3 = pal.MUTED
		for i, dot in dots do
			dot.BackgroundColor3 = if i == currentStep
				then pal.GOLD
				elseif i < currentStep then pal.GREEN
				else pal.DISABLED
		end
	end
	overlayPaletteSync = syncOverlayColors

	local function layoutOverlay()
		local cam = Workspace.CurrentCamera
		local view = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
		local narrow = view.X < 460
		local short = view.Y < 500
		local extraH = math.round((UiKit.textScale() - 1) * 56)
		local stepH = math.max(22, UiKit.fontSize(15) + 4)
		stepLabel.Size = UDim2.new(1, -112, 0, stepH)
		bodyLabel.Position = UDim2.fromOffset(10, 6 + stepH + 2)
		bodyLabel.Size = UDim2.new(1, -112, 1, -(24 + stepH))
		if narrow then
			overlay.AnchorPoint = Vector2.new(0, 0)
			overlay.Size = UDim2.fromOffset(math.clamp(view.X - 156, 164, 212), 100 + extraH)
			overlay.Position = UDim2.fromOffset(10, 100)
		elseif short then
			overlay.AnchorPoint = Vector2.new(0.5, 0)
			overlay.Size = UDim2.fromOffset(348, 96 + extraH)
			overlay.Position = UDim2.new(0.5, 0, 0, 98)
		else
			overlay.AnchorPoint = Vector2.new(0.5, 0)
			overlay.Size = UDim2.fromOffset(370, 96 + extraH)
			overlay.Position = UDim2.new(0.5, 0, 0, 62)
		end
	end

	local function applyTextScale()
		local sPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
		local bPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
		sLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		sLimit.MaxTextSize = sPx
		bLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		bLimit.MaxTextSize = bPx
		nLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		nLimit.MaxTextSize = bPx
		kLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		kLimit.MaxTextSize = bPx
		markerLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		markerLimit.MaxTextSize = bPx
		stepLabel.TextSize = sPx
		bodyLabel.TextSize = bPx
		nextBtn.TextSize = bPx
		skipBtn.TextSize = bPx
		layoutOverlay()
	end

	local function renderStep(index: number)
		local total = GuideHelper.stepCount()
		if total == 0 then
			overlay.Visible = false
			return
		end
		local step = GuideHelper.stepByIndex(index)
		if not step then
			overlay.Visible = false
			return
		end
		currentStep = GuideHelper.stepIndexById(step.id) or math.clamp(index, 1, total)
		local tierAttr = player:GetAttribute("Tier")
		local tier = if typeof(tierAttr) == "number" then tierAttr else 0
		local elapsed = math.max(0, os.clock() - sessionStartedAt)
		local sessionCard = if not manualStep
			then Guide.cardForSession(elapsed, currentGoalId, tier)
			else nil
		if sessionCard then
			stepLabel.Text = string.format("[%s] %s", sessionCard.timeLabel, sessionCard.title)
			bodyLabel.Text = sessionCard.body
		else
			stepLabel.Text = step.title
			bodyLabel.Text = step.body
		end
		nextBtn.Text = if GuideHelper.nextStepId(step.id) == nil
			then Strings.t("DONE")
			else Strings.t("NEXT")
		local pal = UiKit.PALETTE
		for i, dot in dots do
			dot.BackgroundColor3 = if i == currentStep
				then pal.GOLD
				elseif i < currentStep then pal.GREEN
				else pal.DISABLED
		end
		GuideHelper.highlightTarget(overlay, Motion.isReduced(player), pal.GOLD, elapsed, 1.5)
	end

	local function syncFromGuide()
		if skipped then
			overlay.Visible = false
			return
		end
		local tierAttr = player:GetAttribute("Tier")
		local tier = if typeof(tierAttr) == "number" then tierAttr else 0
		local guideName = player:GetAttribute("GuideName")
		local nameStr = if typeof(guideName) == "string" then guideName else nil
		local matched = Guide.stepForGoal(currentGoalId, nameStr)
		if tier >= 1 and player:GetAttribute("NewDriver") ~= true and not manualStep then
			overlay.Visible = false
			return
		end
		if matched and not manualStep then
			renderStep(matched)
			overlay.Visible = true
		elseif player:GetAttribute("NewDriver") == true then
			renderStep(currentStep)
			overlay.Visible = true
		elseif not manualStep then
			overlay.Visible = false
		end
	end

	nextBtn.Activated:Connect(function()
		local current = GuideHelper.stepByIndex(currentStep)
		local nextId = if current then GuideHelper.nextStepId(current.id) else nil
		if nextId == nil then
			skipped = true
			overlay.Visible = false
			return
		end
		local nextIndex = GuideHelper.stepIndexById(nextId)
		if nextIndex then
			manualStep = true
			renderStep(nextIndex)
			overlay.Visible = true
		else
			skipped = true
			overlay.Visible = false
		end
	end)

	skipBtn.Activated:Connect(function()
		skipped = true
		overlay.Visible = false
	end)

	overlay:GetPropertyChangedSignal("Visible"):Connect(function()
		if
			not overlay.Visible
			and GuiService.SelectedObject
			and GuiService.SelectedObject:IsDescendantOf(overlay)
		then
			GuiService.SelectedObject = nil
		end
	end)

	Remotes.get("Objective").OnClientEvent:Connect(function(payload: unknown)
		if typeof(payload) == "table" then
			local data = payload :: { index: unknown, upgrade: unknown }
			if typeof(data.upgrade) == "table" then
				currentGoalId = "upgrade"
			elseif typeof(data.index) == "number" and Objectives[data.index] then
				currentGoalId = Objectives[data.index].id
			end
			manualStep = false
			syncFromGuide()
		end
	end)

	player:GetAttributeChangedSignal("GuideName"):Connect(function()
		if not skipped then
			syncFromGuide()
		end
	end)
	player:GetAttributeChangedSignal("NewDriver"):Connect(function()
		if not skipped then
			syncFromGuide()
		end
	end)

	do
		local camConn: RBXScriptConnection? = nil
		local function bindCamera(cam: Camera?)
			if camConn then
				camConn:Disconnect()
				camConn = nil
			end
			if cam then
				camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(layoutOverlay)
			end
			layoutOverlay()
		end
		bindCamera(Workspace.CurrentCamera)
		Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
			bindCamera(Workspace.CurrentCamera)
		end)
	end
	applyTextScale()
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
	syncFromGuide()
end

-- Once, for a brand new player: turn the camera from the shop wall in front of the spawn towards the first crate.
task.spawn(function()
	for _ = 1, 40 do
		task.wait(0.25)
		local target = player:GetAttribute("GuideTarget")
		local camera = workspace.CurrentCamera
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if typeof(target) == "Vector3" and camera and root and root:IsA("BasePart") then
			if player:GetAttribute("GuideName") == "Crate" then
				local flat = (target - root.Position) * Vector3.new(1, 0, 1)
				if flat.Magnitude > 1 then
					local back = root.Position - flat.Unit * 16 + Vector3.new(0, 8, 0)
					camera.CFrame = CFrame.lookAt(back, root.Position + Vector3.new(0, 2, 0))
				end
			end
			return
		end
	end
end)

-- Until the first truck is collected, the garage shows only "Get your truck" (on this screen only).
task.spawn(function()
	while true do
		local field = workspace:FindFirstChild("WestfieldStarterField")
		local garage = field and field:FindFirstChild("StarterGarage")
		if garage then
			local show = player:GetAttribute("NewDriver") ~= true
			for _, name in { "SwapPrompt", "PartsPrompt" } do
				local prompt = garage:FindFirstChild(name)
				if prompt and prompt:IsA("ProximityPrompt") then
					prompt.Enabled = show
				end
			end
		end
		task.wait(1)
	end
end)

-- A bobbing arrow over the goal itself, so the exact crate or stand is obvious up close.
local spot = Instance.new("Part")
spot.Name = "GuideSpot"
spot.Anchored = true
spot.CanCollide = false
spot.CanQuery = false
spot.CanTouch = false
spot.Transparency = 1
spot.Size = Vector3.new(1, 1, 1)
spot.Parent = workspace

local beacon = Instance.new("BillboardGui")
beacon.Size = UDim2.fromOffset(60, 60)
beacon.AlwaysOnTop = true
beacon.MaxDistance = 90
beacon.Enabled = false
beacon.Parent = spot

local ringPart = Instance.new("Part")
ringPart.Name = "GuideHighlightRing"
ringPart.Shape = Enum.PartType.Cylinder
ringPart.Anchored = true
ringPart.CanCollide = false
ringPart.CanQuery = false
ringPart.CanTouch = false
ringPart.Material = Enum.Material.Neon
ringPart.Color = UiKit.PALETTE.GOLD
ringPart.Transparency = 1
ringPart.Size = Vector3.new(0.25, 8, 8)
ringPart.Parent = workspace

local pointer = Instance.new("TextLabel")
pointer.BackgroundTransparency = 1
pointer.Size = UDim2.fromScale(1, 1)
pointer.Font = Enum.Font.GothamBlack
pointer.TextSize = 52
pointer.TextColor3 = UiKit.PALETTE.GOLD
pointer.TextStrokeTransparency = 0
pointer.Text = "\u{25BC}"
pointer.Parent = beacon

local function applyPalette()
	local pal = UiKit.PALETTE
	marker.BackgroundColor3 = pal.INK
	marker.TextColor3 = pal.GOLD
	markerStroke.Color = pal.GOLD
	ringPart.Color = pal.GOLD
	pointer.TextColor3 = pal.GOLD
	if overlayPaletteSync then
		overlayPaletteSync()
	end
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local reduced = Motion.isReduced(player)
	local elapsed = math.max(0, now - sessionStartedAt)
	if overlay.Visible then
		GuideHelper.syncOutline(oStroke, elapsed, reduced, UiKit.PALETTE.GOLD, 1.5)
	end

	local goal = player:GetAttribute("GuideTarget")
	local goalName = player:GetAttribute("GuideName")
	local shown = typeof(goal) == "Vector3" and goalName ~= "Your yard"
	beacon.Enabled = shown
	if shown then
		-- Stands are taller than crates; both carry a name tag the arrow has to clear.
		local lift = if goalName == "Crate" or goalName == "Car wreck" then 8 else 9
		spot.Position = (goal :: Vector3)
			+ Vector3.new(0, lift + Guide.motionBobOffset(now, reduced), 0)
		local baseRadius = if goalName == "Car wreck"
			then 11
			elseif goalName == "Crate" then 6.5
			else 8.5
		local pulse = GuideHelper.outlinePulse(elapsed, reduced)
		local diameter = baseRadius * pulse.ringScale
		ringPart.Size = Vector3.new(0.22, diameter, diameter)
		ringPart.CFrame = CFrame.new((goal :: Vector3) + Vector3.new(0, 0.22, 0))
			* CFrame.Angles(0, 0, math.rad(90))
		ringPart.Transparency = if reduced
			then 0.35
			else math.clamp(pulse.transparency + 0.17, 0.23, 0.51)
	else
		ringPart.Transparency = 1
	end
end)

RunService.RenderStepped:Connect(function()
	local target = player:GetAttribute("GuideTarget")
	local name = player:GetAttribute("GuideName")
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if
		typeof(target) ~= "Vector3"
		or typeof(name) ~= "string"
		or not camera
		or not root
		or not root:IsA("BasePart")
	then
		marker.Visible = false
		return
	end
	local distance = ((target - root.Position) * Vector3.new(1, 0, 1)).Magnitude
	-- A yard is wide: once inside it the marker is in the way of placing.
	local near = if name == "Your yard"
		then HIDE_YARD
		elseif name == "Your machine" then HIDE_MACHINE
		else HIDE_WITHIN
	if distance < near then
		marker.Visible = false
		return
	end
	local size = camera.ViewportSize
	local point = camera:WorldToViewportPoint(target + Vector3.new(0, 9, 0))
	local x, y = point.X, point.Y
	local arrow = "\u{25BC}"
	if point.Z <= 0 or x < MARGIN_X or x > size.X - MARGIN_X then
		-- Behind or beside the view: sit on the side to turn towards.
		local offset = camera.CFrame:PointToObjectSpace(target)
		local right = offset.X >= 0
		x = if right then size.X - MARGIN_X else MARGIN_X
		y = size.Y * 0.36 -- between the goal banner and the side chips
		arrow = if right then "\u{25BA}" else "\u{25C4}"
	end
	local short = size.Y < 500
	local extraMarkerH = math.round((UiKit.textScale() - 1) * 20)
	marker.Size = if short
		then UDim2.fromOffset(118, 42 + extraMarkerH)
		else UDim2.fromOffset(132, 46 + extraMarkerH)
	marker.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.MIN_BODY_TEXT))
	if short then
		-- Phones: the banner is at the top, the carry line and thumbstick at the bottom.
		y = math.clamp(y, size.Y * 0.42, size.Y * 0.66)
	else
		y = math.clamp(y, MARGIN_TOP, math.max(MARGIN_TOP, size.Y - MARGIN_BOTTOM))
	end
	marker.Position = UDim2.fromOffset(x, y)
	marker.Text = string.format("%s\n%d m %s", name, math.floor(distance * 0.28 + 0.5), arrow)
	marker.Visible = true
	GuideHelper.syncOutline(
		markerStroke,
		math.max(0, os.clock() - sessionStartedAt),
		Motion.isReduced(player),
		UiKit.PALETTE.GOLD,
		2
	)
end)
