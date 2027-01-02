--!strict
-- C156: time trial prompt. Shows a Start button near a trial's start line and a Finish button once a run is on;
-- the server owns the clock and decides everything. Hidden while the timeTrials flag is off (no TrialLast, and the
-- buttons only act if the server accepts). No tween, so reduced motion is respected.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TrialRuns = require(ReplicatedStorage.Shared.Config.TrialRuns)
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

local player = Players.LocalPlayer
local action = Remotes.get("TrialAction")

local gui = Instance.new("ScreenGui")
gui.Name = "TrialUi"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -150)
button.Size = UDim2.fromOffset(220, 48)
button.BackgroundColor3 = UiKit.PALETTE.GREEN
button.TextColor3 = UiKit.PALETTE.TEXT
button.Font = F.BOLD
button.TextSize = UiKit.fontSize(16)
button.TextWrapped = true
button.TextTruncate = Enum.TextTruncate.AtEnd
button.Visible = false
button.Parent = gui
local btnLimit = Instance.new("UITextSizeConstraint")
btnLimit.MinTextSize = UiKit.MIN_BODY_TEXT
btnLimit.MaxTextSize = math.clamp(UiKit.fontSize(16), UiKit.MIN_BODY_TEXT, 20)
btnLimit.Parent = button
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = button
local btnStroke = Instance.new("UIStroke")
btnStroke.Color = UiKit.PALETTE.GOLD
btnStroke.Thickness = 1.5
btnStroke.Transparency = 0.3
btnStroke.Parent = button
UiKit.wireFeedback(button, "click")

local result = Instance.new("TextLabel")
result.AnchorPoint = Vector2.new(0.5, 1)
result.Position = UDim2.new(0.5, 0, 1, -206)
result.Size = UDim2.fromOffset(260, 28)
result.BackgroundTransparency = 0.2
result.BackgroundColor3 = UiKit.PALETTE.CARD
result.TextColor3 = UiKit.PALETTE.TEXT
result.Font = F.BODY
result.TextSize = UiKit.fontSize(14)
result.TextWrapped = true
result.TextTruncate = Enum.TextTruncate.AtEnd
result.Visible = false
result.Parent = gui
local resLimit = Instance.new("UITextSizeConstraint")
resLimit.MinTextSize = UiKit.MIN_BODY_TEXT
resLimit.MaxTextSize = math.clamp(UiKit.fontSize(14), UiKit.MIN_BODY_TEXT, 18)
resLimit.Parent = result
Instance.new("UICorner", result).CornerRadius = UDim.new(0, 8)
local rPad = Instance.new("UIPadding")
rPad.PaddingLeft = UDim.new(0, 8)
rPad.PaddingRight = UDim.new(0, 8)
rPad.Parent = result
UiKit.enforce(gui)

local function applyLayout()
	local cam = Workspace.CurrentCamera
	local view = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
	local short = view.Y < 500
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	local btnPx = math.clamp(UiKit.fontSize(16), UiKit.MIN_BODY_TEXT, 20)
	local resPx = math.clamp(UiKit.fontSize(14), UiKit.MIN_BODY_TEXT, 18)
	btnLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	btnLimit.MaxTextSize = btnPx
	resLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	resLimit.MaxTextSize = resPx
	button.TextSize = btnPx
	result.TextSize = resPx
	local btnW = math.min(240, math.max(200, view.X - 32))
	local btnH = if scale > 1 then math.max(48, btnPx * 2 + 10) else 48
	local resW = math.min(280, math.max(220, view.X - 24))
	local resH = if scale > 1 then math.max(28, resPx * 2 + 8) else math.max(28, resPx + 12)
	-- On compact 640x360 landscape screens, lift TrialUi above DriveHud (-168) and Jobs/Auction row (y >= 202).
	local btnOffsetY = if short then -172 else -150
	button.Size = UDim2.fromOffset(btnW, btnH)
	button.Position = UDim2.new(0.5, 0, 1, btnOffsetY)
	result.Size = UDim2.fromOffset(resW, resH)
	result.Position = UDim2.new(0.5, 0, 1, btnOffsetY - btnH - 6)
end
do
	local camConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if camera then
			camConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
		end
		applyLayout()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyLayout)

local running: string? = nil
local current: string? = nil

local function near(): any
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	for _, t in TrialRuns.LIST do
		local dx, dz = root.Position.X - t.startX, root.Position.Z - t.startZ
		if math.sqrt(dx * dx + dz * dz) <= 50 then
			return t
		end
	end
	return nil
end

local function refresh()
	local last = player:GetAttribute("TrialLast")
	result.Visible = type(last) == "string" and last ~= ""
	result.Text = if type(last) == "string" then last else ""
	if type(last) == "string" and string.sub(last, -3) == "go!" then
		running = last
	elseif running ~= nil then
		running = nil
	end
	local t = near()
	current = if t then t.id else nil
	if running then
		button.Text = Strings.t("TRIAL_FINISH")
		button.Visible = true
	elseif t then
		button.Text = Strings.fmt("TRIAL_START_FMT", t.name)
		button.Visible = true
	else
		button.Visible = false
	end
end

button:GetPropertyChangedSignal("Visible"):Connect(function()
	if not button.Visible and GuiService.SelectedObject == button then
		GuiService.SelectedObject = nil
	end
end)

button.Activated:Connect(function()
	if running then
		action:FireServer("finish")
	elseif current then
		action:FireServer("start", current)
	end
end)

local function applyPalette()
	local pal = UiKit.PALETTE
	button.BackgroundColor3 = pal.GREEN
	button.TextColor3 = pal.TEXT
	btnStroke.Color = pal.GOLD
	result.BackgroundColor3 = pal.CARD
	result.TextColor3 = pal.TEXT
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

player:GetAttributeChangedSignal("TrialLast"):Connect(refresh)
task.spawn(function()
	while true do
		task.wait(0.5)
		refresh()
	end
end)
