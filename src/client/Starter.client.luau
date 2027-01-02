--!strict
-- Starter: the first minute. A short welcome card for a brand new player, "+$" pops when money goes up, and the
-- extra side chip stays out of the way until the first truck. Display only.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LoadingHelper = require(script.Parent:WaitForChild("LoadingHelper"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "StarterUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = playerGui
UiKit.enforce(gui)

local activeWelcomePalette: (() -> ())? = nil
local activeDriveHintPalette: (() -> ())? = nil
local applyHelpPalette: (() -> ())? = nil

UiKit.onPaletteChanged(function()
	local helpFn = applyHelpPalette
	if helpFn then
		helpFn()
	end
	local welcomeFn = activeWelcomePalette
	if welcomeFn then
		welcomeFn()
	end
	local hintFn = activeDriveHintPalette
	if hintFn then
		hintFn()
	end
end)

local function currentViewport(): (number, number)
	local camera = Workspace.CurrentCamera
	if camera and camera.ViewportSize.X > 100 and camera.ViewportSize.Y > 100 then
		return camera.ViewportSize.X, camera.ViewportSize.Y
	end
	return 1280, 720
end

local function welcome(again: boolean?)
	if gui:FindFirstChild("Welcome") then
		return
	end

	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local pad = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
	local vw, vh = currentViewport()
	local initialLayout = LoadingHelper.welcomeLayout(vw, vh, UiKit.textScale())

	local card = Instance.new("Frame")
	card.Name = "Welcome"
	card.Visible = false
	card.BackgroundTransparency = 0.04
	card.BorderSizePixel = 0
	card.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = card

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 14)
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.Parent = card

	-- Header: brand monogram + title
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 32)
	header.BackgroundTransparency = 1
	header.Parent = card

	local emblem = Instance.new("TextLabel")
	emblem.Name = "Badge"
	emblem.AnchorPoint = Vector2.new(0, 0.5)
	emblem.Position = UDim2.fromScale(0, 0.5)
	emblem.Size = UDim2.fromOffset(32, 26)
	emblem.Font = F.TITLE
	emblem.TextSize = UiKit.MIN_BODY_TEXT
	emblem.Text = "MT"
	emblem.Parent = header
	local emblemCorner = Instance.new("UICorner")
	emblemCorner.CornerRadius = UDim.new(0, 6)
	emblemCorner.Parent = emblem

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Position = UDim2.fromOffset(40, 0)
	title.Size = UDim2.new(1, -40, 1, 0)
	title.BackgroundTransparency = 1
	title.Font = F.TITLE
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.TextScaled = true
	title.Text = if again then Strings.t("STARTER_HOW_TO_PLAY") else Strings.t("STARTER_WELCOME")
	title.Parent = header
	local titleLimit = Instance.new("UITextSizeConstraint")
	titleLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	titleLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, initialLayout.titleSize)
	titleLimit.Parent = title

	-- Scrollable body keeps all 3 steps + controls hint readable across 360x640, 640x360, and 1920x1080.
	local initialBtnHeight = math.max(44, initialLayout.buttonHeight)
	local body = Instance.new("ScrollingFrame")
	body.Name = "Body"
	body.Selectable = false
	body.Position = UDim2.fromOffset(0, 38)
	body.Size = UDim2.new(1, 0, 1, -(38 + initialBtnHeight + 10))
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ScrollBarThickness = 4
	body.CanvasSize = UDim2.new()
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.Parent = card

	local bodyList = Instance.new("UIListLayout")
	bodyList.FillDirection = Enum.FillDirection.Vertical
	bodyList.SortOrder = Enum.SortOrder.LayoutOrder
	bodyList.Padding = UDim.new(0, 6)
	bodyList.Parent = body

	local tagline = Instance.new("TextLabel")
	tagline.LayoutOrder = 1
	tagline.Size = UDim2.new(1, -8, 0, 0)
	tagline.AutomaticSize = Enum.AutomaticSize.Y
	tagline.BackgroundTransparency = 1
	tagline.Font = F.BODY
	tagline.TextSize = UiKit.enforceMinBodyText(initialLayout.bodySize)
	tagline.TextXAlignment = Enum.TextXAlignment.Left
	tagline.TextWrapped = true
	tagline.Text = Strings.t("STARTER_TAGLINE")
	tagline.Parent = body

	local steps: { string } = if again
		then {
			"Take things apart, then sell at the Scrap Dealer",
			"Buy machines, then place them with the Yard button",
			"Free truck at the Starter Garage (again if stuck)",
		}
		else {
			"Take apart the crate in front of you (two holds)",
			"Sell the materials at the Local Scrap Dealer",
			"Buy machines and put them in your yard",
		}

	local stepRows: { Frame } = {}
	local stepNums: { TextLabel } = {}
	local stepLabels: { TextLabel } = {}
	for index, stepText in steps do
		local row = Instance.new("Frame")
		row.LayoutOrder = 1 + index
		row.Size = UDim2.new(1, -8, 0, 0)
		row.AutomaticSize = Enum.AutomaticSize.Y
		row.BorderSizePixel = 0
		row.Parent = body
		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 8)
		rowCorner.Parent = row
		local rowPad = Instance.new("UIPadding")
		rowPad.PaddingLeft = UDim.new(0, 8)
		rowPad.PaddingRight = UDim.new(0, 8)
		rowPad.PaddingTop = UDim.new(0, 6)
		rowPad.PaddingBottom = UDim.new(0, 6)
		rowPad.Parent = row

		local num = Instance.new("TextLabel")
		num.Size = UDim2.fromOffset(24, 24)
		num.Font = F.TITLE
		num.TextSize = UiKit.MIN_BODY_TEXT
		num.Text = tostring(index)
		num.Parent = row
		local numCorner = Instance.new("UICorner")
		numCorner.CornerRadius = UDim.new(0, 6)
		numCorner.Parent = num

		local line = Instance.new("TextLabel")
		line.Position = UDim2.fromOffset(32, 1)
		line.Size = UDim2.new(1, -32, 0, 0)
		line.AutomaticSize = Enum.AutomaticSize.Y
		line.BackgroundTransparency = 1
		line.Font = F.BODY
		line.TextSize = UiKit.enforceMinBodyText(initialLayout.bodySize)
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.TextWrapped = true
		line.Text = stepText
		line.Parent = row
		table.insert(stepRows, row)
		table.insert(stepNums, num)
		table.insert(stepLabels, line)
	end

	local hint = Instance.new("TextLabel")
	hint.LayoutOrder = 6
	hint.Size = UDim2.new(1, -8, 0, 0)
	hint.AutomaticSize = Enum.AutomaticSize.Y
	hint.BackgroundTransparency = 1
	hint.Font = F.REGULAR
	hint.TextSize = UiKit.enforceMinBodyText(initialLayout.hintSize)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.TextWrapped = true
	hint.Text = if touch
		then "Hold the on-screen button to take things apart. Follow the yellow marker."
		elseif pad then "Hold X to take things apart. Follow the yellow marker. Press B to close."
		else "Hold E to take things apart. Hold Shift to sprint. Follow the yellow marker."
	hint.Parent = body

	local go = Instance.new("TextButton")
	go.Name = "Go"
	go.AnchorPoint = Vector2.new(0.5, 1)
	go.Position = UDim2.fromScale(0.5, 1)
	go.Size = UDim2.new(1, 0, 0, initialBtnHeight)
	go.Font = F.TITLE
	go.TextSize = math.clamp(UiKit.fontSize(18), UiKit.MIN_BODY_TEXT, 22)
	go.TextWrapped = true
	go.Text = if again then Strings.t("STARTER_GOT_IT") else Strings.t("STARTER_LETS_GO")
	go.Parent = card
	local goCorner = Instance.new("UICorner")
	goCorner.CornerRadius = UDim.new(0, 10)
	goCorner.Parent = go
	local goPad = Instance.new("UIPadding")
	goPad.PaddingLeft = UDim.new(0, 8)
	goPad.PaddingRight = UDim.new(0, 8)
	goPad.Parent = go
	local goLimit = Instance.new("UISizeConstraint")
	goLimit.MaxSize = Vector2.new(240, 60)
	goLimit.MinSize = Vector2.new(140, 44)
	goLimit.Parent = go
	UiKit.wireFeedback(go, "click")

	local function applyWelcomePalette()
		local pal = UiKit.PALETTE
		card.BackgroundColor3 = pal.INK
		stroke.Color = pal.GOLD
		emblem.BackgroundColor3 = pal.GOLD
		emblem.TextColor3 = pal.ON_GOLD
		title.TextColor3 = pal.GOLD
		body.ScrollBarImageColor3 = pal.GOLD
		tagline.TextColor3 = pal.TEXT
		for _, row in stepRows do
			row.BackgroundColor3 = pal.CARD
		end
		for _, num in stepNums do
			num.BackgroundColor3 = pal.GOLD
			num.TextColor3 = pal.ON_GOLD
		end
		for _, label in stepLabels do
			label.TextColor3 = pal.TEXT
		end
		hint.TextColor3 = pal.MUTED
		go.BackgroundColor3 = pal.GREEN
		go.TextColor3 = pal.TEXT
	end
	applyWelcomePalette()
	activeWelcomePalette = applyWelcomePalette

	local function refreshLayout()
		local w, h = currentViewport()
		local layout = LoadingHelper.welcomeLayout(w, h, UiKit.textScale())
		local btnHeight = math.max(44, layout.buttonHeight)
		UiKit.fit(card, layout.maxW, layout.maxH)
		titleLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, layout.titleSize)
		tagline.TextSize = UiKit.enforceMinBodyText(layout.bodySize)
		for _, label in stepLabels do
			label.TextSize = UiKit.enforceMinBodyText(layout.bodySize)
		end
		hint.TextSize = UiKit.enforceMinBodyText(layout.hintSize)
		go.Size = UDim2.new(1, 0, 0, btnHeight)
		go.TextSize = math.clamp(UiKit.fontSize(18), UiKit.MIN_BODY_TEXT, 22)
		body.Size = UDim2.new(1, 0, 1, -(38 + btnHeight + 10))
	end

	refreshLayout()

	local priorFocus: GuiObject? = nil

	local function close()
		if card.Parent and card.Visible then
			card.Visible = false
		end
	end

	go.NextSelectionUp = go
	go.NextSelectionDown = go
	go.NextSelectionLeft = go
	go.NextSelectionRight = go

	UiKit.focusOnOpen(card, function(): GuiObject?
		return go
	end)
	UiKit.closeOnB(card)

	card:GetPropertyChangedSignal("Visible"):Connect(function()
		if card.Visible then
			if
				not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(card))
			then
				priorFocus = GuiService.SelectedObject
			end
		else
			local last = UserInputService:GetLastInputType()
			local isNav = UserInputService.GamepadEnabled
				or string.sub(last.Name, 1, 7) == "Gamepad"
				or last == Enum.UserInputType.Keyboard
			if isNav then
				task.defer(function()
					if
						not card.Visible
						and (
							GuiService.SelectedObject == nil
							or GuiService.SelectedObject:IsDescendantOf(card)
						)
					then
						if priorFocus and priorFocus:IsDescendantOf(playerGui) then
							GuiService.SelectedObject = priorFocus
						else
							local helpBtn = gui:FindFirstChild("HelpButton")
							if helpBtn and helpBtn:IsA("GuiObject") and helpBtn.Visible then
								GuiService.SelectedObject = helpBtn
							end
						end
					end
					priorFocus = nil
				end)
			else
				priorFocus = nil
			end
			task.defer(function()
				if card.Parent then
					card:Destroy()
				end
			end)
		end
	end)

	go.Activated:Connect(close)
	-- Someone who just starts playing should not have it in the way.
	local goalConn = player:GetAttributeChangedSignal("GoalIndex"):Connect(close)
	local prefConn = GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(refreshLayout)
	local camConn: RBXScriptConnection? = nil
	local function bindCam(camera: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if camera then
			camConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshLayout)
		end
	end
	bindCam(Workspace.CurrentCamera)
	local camWatchConn = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCam(Workspace.CurrentCamera)
		refreshLayout()
	end)

	card.Destroying:Connect(function()
		if activeWelcomePalette == applyWelcomePalette then
			activeWelcomePalette = nil
		end
		goalConn:Disconnect()
		prefConn:Disconnect()
		camWatchConn:Disconnect()
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
	end)

	card.Visible = true
end

task.spawn(function()
	for _ = 1, 60 do
		local index = player:GetAttribute("GoalIndex")
		if index then
			if index == 1 then
				welcome()
			end
			return
		end
		task.wait(0.25)
	end
end)

local function isCompactViewport(camera: Camera?): boolean
	return UserInputService.TouchEnabled
		and camera ~= nil
		and (camera.ViewportSize.Y < 500 or camera.ViewportSize.X < 500)
end

local function pop(amount: number)
	local camera = Workspace.CurrentCamera
	local compactTouch = isCompactViewport(camera)
	local startOffset = if compactTouch then -156 else -110
	local endOffset = startOffset - 70
	local popTextSize = UiKit.fontSize(30)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, startOffset)
	label.Size = UDim2.fromOffset(200, math.max(36, math.round(popTextSize * 1.25)))
	label.BackgroundTransparency = 1
	label.Font = F.TITLE
	label.TextSize = popTextSize
	label.TextColor3 = UiKit.PALETTE.SUCCESS_TEXT
	label.TextStrokeTransparency = 0.3
	label.Text = "+$" .. amount
	label.Parent = gui
	Motion.burst(function()
		Motion.tween(label, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 1, endOffset),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}, {
			onComplete = function()
				label:Destroy()
			end,
		})
	end, function()
		task.delay(1.1, function()
			if label.Parent then
				label:Destroy()
			end
		end)
	end, player)
end

task.spawn(function()
	local money = player:WaitForChild("leaderstats", 30)
	money = money and money:WaitForChild("Money", 30)
	if not money or not money:IsA("IntValue") then
		return
	end
	local value = money :: IntValue
	task.wait(3) -- the saved balance arriving is not a payment
	local last = value.Value
	value.Changed:Connect(function(now: number)
		if now > last then
			pop(now - last)
		end
		last = now
	end)
end)

-- "Explored 0/9" means nothing yet to someone who has not got a truck.
task.spawn(function()
	while true do
		local explore = playerGui:FindFirstChild("ExploreHud")
		if explore and explore:IsA("ScreenGui") then
			explore.Enabled = player:GetAttribute("NewDriver") ~= true
		end
		task.wait(1)
	end
end)

-- On a phone the button block sits over the middle of the view, right where the first prompts appear. Until the first
-- truck, keep only what the opening needs (Stats, Sound and Yard).
local LATER = {
	{ "MotorTycoonUI", "CodexButton" },
	{ "MotorTycoonUI", "PaintButton" },
	{ "MapScreen", "MapButton" },
}
task.spawn(function()
	while true do
		local camera = Workspace.CurrentCamera
		local compact = isCompactViewport(camera)
		local hide = compact and player:GetAttribute("NewDriver") == true
		-- Behind the wheel a phone also drops the menus you would not open while driving, and the RUN button.
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		local driving = seat ~= nil and seat:IsA("VehicleSeat")
		for _, entry in LATER do
			local screen = playerGui:FindFirstChild(entry[1])
			local button = screen and screen:FindFirstChild(entry[2])
			if button and button:IsA("GuiButton") then
				local parked = entry[2] == "MapButton" or not (compact and driving) -- the map stays
				button.Visible = not hide and parked
			end
		end
		local daily = playerGui:FindFirstChild("DailyChip")
		if daily and daily:IsA("ScreenGui") then
			daily.Enabled = not hide and not (compact and driving)
		end
		local sprint = playerGui:FindFirstChild("SprintUi")
		local run = sprint and sprint:FindFirstChild("RunButton")
		if run and run:IsA("GuiButton") then
			run.Visible = UserInputService.TouchEnabled and not driving
		end
		task.wait(0.5)
	end
end)

-- The first time someone sits behind a wheel: how to drive and how to get out.
local function driveHint()
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local pad = UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled
	local label = Instance.new("TextLabel")
	label.Name = "DriveHint"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 100)
	label.Size = UDim2.new(0.9, 0, 0, 36)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundTransparency = 0.15
	label.Font = F.BOLD
	label.TextSize = math.clamp(UiKit.fontSize(15), UiKit.MIN_BODY_TEXT, 19)
	label.TextWrapped = true
	label.Text = if touch
		then "Thumbstick drives and steers. Jump button gets you out."
		elseif pad then "Triggers drive, left stick steers. A gets you out."
		else "W / S drive    A / D steer    Space gets you out"
	label.Parent = gui
	local hintPad = Instance.new("UIPadding")
	hintPad.PaddingLeft = UDim.new(0, 10)
	hintPad.PaddingRight = UDim.new(0, 10)
	hintPad.PaddingTop = UDim.new(0, 6)
	hintPad.PaddingBottom = UDim.new(0, 6)
	hintPad.Parent = label
	local hintLimit = Instance.new("UISizeConstraint")
	hintLimit.MinSize = Vector2.new(200, 36)
	hintLimit.MaxSize = Vector2.new(440, 110)
	hintLimit.Parent = label
	Instance.new("UICorner").Parent = label
	local function syncHintMetrics()
		local vw = currentViewport()
		label.TextSize = math.clamp(UiKit.fontSize(15), UiKit.MIN_BODY_TEXT, 19)
		hintLimit.MaxSize = Vector2.new(math.min(440, math.max(200, vw - 24)), 110)
	end
	syncHintMetrics()
	local hintPrefConn = GuiService:GetPropertyChangedSignal("PreferredTextSize")
		:Connect(syncHintMetrics)
	local hintCamConn: RBXScriptConnection? = nil
	local function bindHintCam(cam: Camera?)
		if hintCamConn then
			hintCamConn:Disconnect()
			hintCamConn = nil
		end
		if cam then
			hintCamConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(syncHintMetrics)
		end
	end
	bindHintCam(Workspace.CurrentCamera)
	local hintCamWatchConn = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindHintCam(Workspace.CurrentCamera)
		syncHintMetrics()
	end)
	local function applyHintPalette()
		local pal = UiKit.PALETTE
		label.BackgroundColor3 = pal.INK
		label.TextColor3 = pal.GOLD
	end
	applyHintPalette()
	activeDriveHintPalette = applyHintPalette
	label.Destroying:Connect(function()
		if activeDriveHintPalette == applyHintPalette then
			activeDriveHintPalette = nil
		end
		hintPrefConn:Disconnect()
		hintCamWatchConn:Disconnect()
		if hintCamConn then
			hintCamConn:Disconnect()
			hintCamConn = nil
		end
	end)
	task.delay(9, function()
		label:Destroy()
	end)
end

local hinted = false
local function watchSeat(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 15)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Seated:Connect(function(active: boolean, seat: BasePart?)
		if active and not hinted and seat and seat:IsA("VehicleSeat") then
			hinted = true
			driveHint()
		end
	end)
end
player.CharacterAdded:Connect(watchSeat)
if player.Character then
	task.spawn(watchSeat, player.Character)
end

-- "?" brings the instructions back at any time; pressing it again puts them away.
local help = Instance.new("TextButton")
help.Name = "HelpButton"
help.Position = UDim2.fromOffset(12, 52)
help.Size = UDim2.fromOffset(44, 44)
help.BackgroundColor3 = UiKit.PALETTE.BLUE
help.Font = F.TITLE
help.TextSize = UiKit.fontSize(24)
help.Text = "?"
help.NextSelectionUp = help
help.Parent = gui
local helpLimit = Instance.new("UISizeConstraint")
helpLimit.MinSize = Vector2.new(44, 44)
helpLimit.Parent = help
Instance.new("UICorner").Parent = help
local function refreshHelpPalette()
	local pal = UiKit.PALETTE
	help.BackgroundColor3 = pal.BLUE
	help.TextColor3 = pal.TEXT
end
applyHelpPalette = refreshHelpPalette
refreshHelpPalette()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(function()
	help.TextSize = UiKit.fontSize(24)
end)
UiKit.wireFeedback(help, "click")
help.Activated:Connect(function()
	local open = gui:FindFirstChild("Welcome")
	if open and open:IsA("GuiObject") then
		open.Visible = false
	else
		welcome(true)
	end
end)
