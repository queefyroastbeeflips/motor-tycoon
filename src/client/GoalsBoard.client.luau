--!strict
-- C187: Goals board panel. Display only: the server publishes the GoalsDaily / GoalsWeekly / GoalsStreak player
-- attributes and pays finished goals. A small "Goals" button opens the panel. Nothing shows while the flag is off.
-- No tweens (reduced motion safe).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "GoalsBoard"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "GoalsButton"
button.Position = UDim2.fromOffset(12, 396)
button.Size = UDim2.fromOffset(84, 44)
button.BackgroundColor3 = UiKit.PALETTE.INK
button.BackgroundTransparency = 0.2
button.TextColor3 = UiKit.PALETTE.GOLD
button.Font = UiKit.FONTS.BOLD
button.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
button.TextScaled = true
button.TextWrapped = true
button.TextTruncate = Enum.TextTruncate.AtEnd
button.Text = Strings.t("GOALS_BUTTON")
button.Visible = false
button.Parent = gui
Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
local btnStroke = Instance.new("UIStroke")
btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
btnStroke.Color = UiKit.PALETTE.GOLD
btnStroke.Thickness = 1
btnStroke.Transparency = 0.45
btnStroke.Parent = button
local btnPad = Instance.new("UIPadding")
btnPad.PaddingLeft = UDim.new(0, 6)
btnPad.PaddingRight = UDim.new(0, 6)
btnPad.PaddingTop = UDim.new(0, 2)
btnPad.PaddingBottom = UDim.new(0, 2)
btnPad.Parent = button
local btnTextLimit = Instance.new("UITextSizeConstraint")
btnTextLimit.MinTextSize = UiKit.MIN_BODY_TEXT
btnTextLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
btnTextLimit.Parent = button
UiKit.wireFeedback(button, "click")

local panel = Instance.new("Frame")
panel.Name = "GoalsPanel"
panel.Position = UDim2.fromOffset(12, 446)
panel.Size = UDim2.fromOffset(300, 220)
panel.BackgroundColor3 = UiKit.PALETTE.INK
panel.BackgroundTransparency = 0.08
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
local panelStroke = Instance.new("UIStroke")
panelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
panelStroke.Color = UiKit.PALETTE.GOLD
panelStroke.Thickness = 1.5
panelStroke.Transparency = 0.35
panelStroke.Parent = panel

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "GoalsScroll"
scroll.Position = UDim2.fromOffset(6, 6)
scroll.Size = UDim2.new(1, -12, 1, -12)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.Selectable = false
scroll.ClipsDescendants = true
scroll.CanvasSize = UDim2.new()
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.ScrollBarThickness = 5
scroll.ScrollBarImageColor3 = UiKit.PALETTE.GOLD
scroll.Parent = panel
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 4)
pad.PaddingTop = UDim.new(0, 2)
pad.PaddingRight = UDim.new(0, 6)
pad.PaddingBottom = UDim.new(0, 10)
pad.Parent = scroll

local body = Instance.new("TextLabel")
body.Name = "GoalsText"
body.Size = UDim2.fromScale(1, 0)
body.AutomaticSize = Enum.AutomaticSize.Y
body.BackgroundTransparency = 1
body.TextColor3 = UiKit.PALETTE.GOLD
body.Font = UiKit.FONTS.BODY
body.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
body.TextWrapped = true
body.TextXAlignment = Enum.TextXAlignment.Left
body.TextYAlignment = Enum.TextYAlignment.Top
body.Active = false
body.Selectable = false
body.Parent = scroll

UiKit.enforce(gui)
UiKit.closeOnB(panel)

local function estimateBodyHeight(text: string, innerW: number, textPx: number): number
	local charsPerLine = math.max(12, math.floor(innerW / (textPx * 0.54)))
	local lines = 0
	for _, rawLine in string.split(text, "\n") do
		if rawLine == "" then
			lines += 1
		else
			lines += math.max(1, math.ceil(#rawLine / charsPerLine))
		end
	end
	local lineH = math.ceil(textPx * 1.25)
	return math.max(120, lines * lineH + 22)
end

local function layout()
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	local bodyPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
	local btnMaxPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
	btnTextLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	btnTextLimit.MaxTextSize = btnMaxPx
	button.TextSize = btnMaxPx
	body.TextSize = bodyPx

	local narrow = view.X < 500
	local short = view.Y < 500
	if narrow then
		local leftMargin = math.max(15, math.ceil(view.X * 0.04))
		local btnW = math.clamp(math.floor((174 - leftMargin - 6) / 2), 68, 76)
		button.AnchorPoint = Vector2.new(0, 0)
		button.Position = UDim2.fromOffset(leftMargin, 396)
		button.Size = UDim2.fromOffset(btnW, 44)

		local panelW = math.clamp(view.X - 2 * leftMargin, 260, 330)
		local maxH = math.max(160, 390 - 104)
		local wantH =
			math.max(estimateBodyHeight(body.Text, panelW - 22, bodyPx), body.TextBounds.Y + 20)
		local panelH = math.min(maxH, wantH)
		panel.AnchorPoint = Vector2.new(0.5, 1)
		panel.Position = UDim2.new(0.5, 0, 0, 390)
		panel.Size = UDim2.fromOffset(panelW, panelH)
	elseif short then
		local leftMargin = math.max(15, math.ceil(view.X * 0.04))
		local hudBarLeft = math.floor(view.X * 0.2)
		local btnW = math.clamp(hudBarLeft - leftMargin - 6, 76, 96)
		local goalsY = math.min(250, view.Y - 100)
		button.AnchorPoint = Vector2.new(0, 0)
		button.Position = UDim2.fromOffset(leftMargin, goalsY)
		button.Size = UDim2.fromOffset(btnW, 44)

		local panelLeft = leftMargin + btnW + 8
		local panelW = math.clamp(view.X - panelLeft - leftMargin, 260, 480)
		local maxH = math.max(160, view.Y - 58 - 16)
		local wantH =
			math.max(estimateBodyHeight(body.Text, panelW - 22, bodyPx), body.TextBounds.Y + 20)
		local panelH = math.min(maxH, wantH)
		panel.AnchorPoint = Vector2.new(0, 0)
		panel.Position = UDim2.fromOffset(panelLeft, 58)
		panel.Size = UDim2.fromOffset(panelW, panelH)
	else
		local btnW = math.clamp(math.round(84 * scale), 84, 118)
		button.AnchorPoint = Vector2.new(0, 0)
		button.Position = UDim2.fromOffset(12, 396)
		button.Size = UDim2.fromOffset(btnW, 44)

		local panelW = math.clamp(math.round(340 * (0.65 + 0.35 * scale)), 340, 440)
		local belowAvail = view.Y - 84 - 446
		local maxH = math.max(180, view.Y - 96 - 84)
		local wantH =
			math.max(estimateBodyHeight(body.Text, panelW - 22, bodyPx), body.TextBounds.Y + 20)
		local panelH = math.min(maxH, wantH)
		panel.AnchorPoint = Vector2.new(0, 0)
		if belowAvail >= panelH then
			panel.Position = UDim2.fromOffset(12, 446)
			panel.Size = UDim2.fromOffset(panelW, panelH)
		elseif view.X >= 700 then
			panel.Position = UDim2.fromOffset(264, math.max(96, view.Y - 84 - panelH))
			panel.Size = UDim2.fromOffset(panelW, panelH)
		else
			local compactW = math.clamp(view.X - 32, 260, panelW)
			local compactH = math.min(wantH, math.max(160, 390 - 96))
			panel.AnchorPoint = Vector2.new(0.5, 1)
			panel.Position = UDim2.new(0.5, 0, 0, 390)
			panel.Size = UDim2.fromOffset(compactW, compactH)
		end
	end
end

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		end
		layout()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(layout)
end

local function refresh()
	local daily = player:GetAttribute("GoalsDaily")
	local weekly = player:GetAttribute("GoalsWeekly")
	if typeof(daily) ~= "string" or typeof(weekly) ~= "string" then
		button.Visible = false
		panel.Visible = false
		return
	end
	button.Visible = true
	local streak = player:GetAttribute("GoalsStreak")
	local dailyHeader =
		Strings.fmt("GOALS_DAILY_HEADER_FMT", if typeof(streak) == "number" then streak else 0)
	body.Text = dailyHeader
		.. "\n"
		.. daily
		.. "\n\n"
		.. Strings.t("GOALS_WEEKLY_HEADER")
		.. "\n"
		.. weekly
	layout()
end

local function applyPalette()
	local pal = UiKit.PALETTE
	button.BackgroundColor3 = pal.INK
	button.TextColor3 = pal.GOLD
	btnStroke.Color = pal.GOLD
	panel.BackgroundColor3 = pal.INK
	panelStroke.Color = pal.GOLD
	body.TextColor3 = pal.GOLD
	scroll.ScrollBarImageColor3 = pal.GOLD
end

UiKit.onPaletteChanged(applyPalette)

button.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		layout()
	end
end)
local lastExternalFocus: GuiObject? = nil

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if panel.Visible then 2 else 0
	if panel.Visible then
		scroll.CanvasPosition = Vector2.zero
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(panel) then
			lastExternalFocus = currentSel
		end
	else
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		if
			string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
			or UserInputService.GamepadEnabled
		then
			task.defer(function()
				if
					not panel.Visible
					and (
						GuiService.SelectedObject == nil
						or GuiService.SelectedObject:IsDescendantOf(panel)
					)
				then
					if
						restoreTarget
						and restoreTarget.Parent
						and restoreTarget:IsDescendantOf(playerGui)
					then
						GuiService.SelectedObject = restoreTarget
					elseif button.Visible then
						GuiService.SelectedObject = button
					end
				end
			end)
		end
	end
end)
for _, name in { "GoalsDaily", "GoalsWeekly", "GoalsStreak" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
refresh()
