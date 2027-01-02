--!strict
-- Winch screen (flag winch): a HOOK button when something can be winched, then a tension meter with REEL and LET GO.
-- Keys: Z hook or let go, C reel or rest. Gamepad: D-pad up and down. Display only: the server decides everything.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local WinchHelper = require(script.Parent:WaitForChild("WinchHelper"))
local F = UiKit.FONTS
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local action = Remotes.get("WinchAction")

local gui = Instance.new("ScreenGui")
gui.Name = "WinchUi"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
UiKit.enforce(gui)

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = color
	stroke.Transparency = transparency or 0.15
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function button(parent: Instance, text: string, color: Color3): TextButton
	local made = Instance.new("TextButton")
	made.BackgroundColor3 = color
	made.TextColor3 = UiKit.PALETTE.TEXT
	made.Font = F.BOLD
	made.TextSize = UiKit.fontSize(18)
	made.Text = text
	made.Parent = parent
	round(made)
	addStroke(made, UiKit.PALETTE.TEXT, 0.15)
	UiKit.wireFeedback(made, "click")
	return made
end

local hook = button(gui, Strings.t("WINCH_HOOK_BTN"), UiKit.PALETTE.GOLD)
hook.TextColor3 = UiKit.PALETTE.ON_GOLD
do
	local hs = hook:FindFirstChildOfClass("UIStroke")
	if hs then
		hs.Color = UiKit.PALETTE.INK
	end
end
hook.AnchorPoint = Vector2.new(0.5, 1)
hook.Position = UDim2.new(0.5, 0, 1, -150)
hook.Size = UDim2.fromOffset(150, 48)
hook.Visible = false

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -110)
panel.Size = UDim2.fromOffset(260, 106)
panel.BackgroundColor3 = UiKit.PALETTE.INK
panel.BackgroundTransparency = 0.15
panel.Visible = false
panel.Parent = gui
round(panel)
local panelStroke = addStroke(panel, UiKit.PALETTE.GOLD, 0.2)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(8, 4)
title.Size = UDim2.new(1, -16, 0, 22)
title.TextColor3 = UiKit.PALETTE.TEXT
title.Font = Enum.Font.GothamMedium
title.TextScaled = true
title.TextTruncate = Enum.TextTruncate.AtEnd
title.Text = ""
title.Parent = panel
local titleLimit: UITextSizeConstraint
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = UiKit.fontSize(15)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = title
	titleLimit = limit
end

local bar = Instance.new("Frame")
bar.Position = UDim2.fromOffset(10, 30)
bar.Size = UDim2.new(1, -20, 0, 14)
bar.BackgroundColor3 = UiKit.PALETTE.TRACK
bar.BorderSizePixel = 0
bar.Parent = panel
local barStroke = addStroke(bar, UiKit.PALETTE.ROW, 0.15)
barStroke.Thickness = 1
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0, 1)
fill.BorderSizePixel = 0
fill.Parent = bar

local reel = button(panel, Strings.t("WINCH_REEL_BTN"), UiKit.PALETTE.GREEN)
reel.Position = UDim2.fromOffset(10, 52)
reel.Size = UDim2.fromOffset(150, 46)
reel.TextTruncate = Enum.TextTruncate.AtEnd
local drop = button(panel, Strings.t("WINCH_DROP_BTN"), UiKit.PALETTE.RED)
drop.Position = UDim2.fromOffset(168, 52)
drop.Size = UDim2.fromOffset(82, 46)
drop.TextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
drop.TextTruncate = Enum.TextTruncate.AtEnd

local function layoutWinch()
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	local narrow = viewport.X < 1530
	local compactTouch = UserInputService.TouchEnabled and viewport.Y < 500
	local panelW = if compactTouch
		then math.clamp(math.floor(248 * (0.75 + 0.25 * scale) + 0.5), 248, 272)
		else math.clamp(math.floor(260 * (0.65 + 0.35 * scale) + 0.5), 260, 296)
	local titleH = math.clamp(math.floor(22 * (0.65 + 0.35 * scale) + 0.5), 22, 28)
	local btnH = math.clamp(math.floor(46 * (0.75 + 0.25 * scale) + 0.5), 46, 52)
	local barY = 4 + titleH + 4
	local btnY = barY + 14 + 8
	local panelH = btnY + btnH + 8
	local innerW = panelW - 20
	local gap = 8
	local reelW = math.floor((innerW - gap) * 0.62 + 0.5)
	local dropW = innerW - gap - reelW

	title.Size = UDim2.new(1, -16, 0, titleH)
	bar.Position = UDim2.fromOffset(10, barY)
	reel.Position = UDim2.fromOffset(10, btnY)
	reel.Size = UDim2.fromOffset(reelW, btnH)
	drop.Position = UDim2.fromOffset(10 + reelW + gap, btnY)
	drop.Size = UDim2.fromOffset(dropW, btnH)
	panel.Size = UDim2.fromOffset(panelW, panelH)
	panel.Position = UDim2.new(0.5, 0, 1, if narrow then -124 else -110)

	local hookW = math.clamp(math.floor(150 * (0.6 + 0.4 * scale) + 0.5), 150, 184)
	local hookH = math.clamp(math.floor(48 * (0.75 + 0.25 * scale) + 0.5), 48, 54)
	hook.Size = UDim2.fromOffset(hookW, hookH)
	hook.Position = UDim2.new(0.5, 0, 1, -150)
end
do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutWinch)
		end
		layoutWinch()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

local active = false
local pullStart: number? = nil
local reeling = false
local lastTension = 0

local function syncMeters()
	local pal = UiKit.PALETTE
	fill.BackgroundColor3 = if lastTension < 0.6
		then pal.GREEN
		elseif lastTension < 0.85 then pal.AMBER
		else pal.RED
	reel.BackgroundColor3 = if reeling then pal.BLUE else pal.GREEN
	reel.TextColor3 = pal.TEXT
	local reelStroke = reel:FindFirstChildOfClass("UIStroke")
	if reelStroke then
		reelStroke.Color = pal.TEXT
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	hook.BackgroundColor3 = pal.GOLD
	hook.TextColor3 = pal.ON_GOLD
	local hookStroke = hook:FindFirstChildOfClass("UIStroke")
	if hookStroke then
		hookStroke.Color = pal.INK
	end
	panel.BackgroundColor3 = pal.INK
	panelStroke.Color = pal.GOLD
	title.TextColor3 = pal.TEXT
	bar.BackgroundColor3 = pal.TRACK
	barStroke.Color = pal.MUTED
	drop.BackgroundColor3 = pal.RED
	drop.TextColor3 = pal.TEXT
	local dropStroke = drop:FindFirstChildOfClass("UIStroke")
	if dropStroke then
		dropStroke.Color = pal.TEXT
	end
	syncMeters()
end

local function applyTextScale()
	local minText = UiKit.MIN_BODY_TEXT
	hook.TextSize = math.clamp(UiKit.fontSize(18), minText, 24)
	reel.TextSize = math.clamp(UiKit.fontSize(18), minText, 23)
	drop.TextSize = math.clamp(UiKit.fontSize(minText), minText, 19)
	titleLimit.MinTextSize = minText
	titleLimit.MaxTextSize = math.max(minText, UiKit.fontSize(15))
	layoutWinch()
end

applyPalette()
applyTextScale()
UiKit.onPaletteChanged(function()
	applyPalette()
end)
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function toggleHook()
	if active then
		action:FireServer("release")
	elseif hook.Visible then
		action:FireServer("hook")
	end
end

local function toggleReel()
	if active then
		action:FireServer("reel", not reeling)
	end
end

hook.Activated:Connect(toggleHook)
drop.Activated:Connect(toggleHook)
reel.Activated:Connect(toggleReel)
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.Z or input.KeyCode == Enum.KeyCode.DPadUp then
		toggleHook()
	elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.DPadDown then
		toggleReel()
	end
end)

local function showHook()
	hook.Visible = not active
		and ReplicatedStorage:GetAttribute("WinchActive") == true
		and player:GetAttribute("WinchCanHook") ~= nil
end
player:GetAttributeChangedSignal("WinchCanHook"):Connect(showHook)
ReplicatedStorage:GetAttributeChangedSignal("WinchActive"):Connect(showHook)

Remotes.get("WinchState").OnClientEvent:Connect(function(state: any)
	if typeof(state) ~= "table" then
		return
	end
	local wasActive = active
	active = state.active == true
	if active and (not wasActive or pullStart == nil) then
		pullStart = tonumber(state.left)
	elseif not active then
		pullStart = nil
	end
	reeling = active and state.reeling == true
	panel.Visible = active
	if active then
		local tension = math.clamp((tonumber(state.tension) or 0) / 100, 0, 1)
		lastTension = tension
		fill.Size = UDim2.fromScale(tension, 1)
		title.Text = if state.overload == true
			then Strings.fmt("WINCH_OVERLOAD_FMT", tostring(state.cable))
			elseif tension >= 0.85 then Strings.t("WINCH_GROANING")
			else WinchHelper.title(tostring(state.cable), pullStart, tonumber(state.left))
		reel.Text = if reeling then Strings.t("WINCH_REST_BTN") else Strings.t("WINCH_REEL_BTN")
		syncMeters()
	end
	showHook()
end)
showHook()
