--!strict
-- Sprint input and stamina bar (V2-13). Hold Left Shift, click the left stick, or tap the RUN button on touch.
-- Shows nothing unless the server says sprint is on. The server decides the speed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Movement = require(Shared:WaitForChild("Config"):WaitForChild("Movement"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Settings = require(Shared:WaitForChild("Config"):WaitForChild("Settings"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local remote = Remotes.get("Sprint")

local gui = Instance.new("ScreenGui")
gui.Name = "SprintUi"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -90)
bar.Size = UDim2.fromOffset(160, 8)
bar.BackgroundColor3 = UiKit.PALETTE.INK
bar.BorderSizePixel = 0
bar.Visible = false
bar.Parent = gui
local fill = Instance.new("Frame")
fill.BackgroundColor3 = UiKit.PALETTE.GREEN
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(1, 1)
fill.Parent = bar

local button = Instance.new("TextButton")
button.Name = "RunButton"
button.AnchorPoint = Vector2.new(1, 1)
button.Position = UDim2.new(1, -30, 1, -170) -- above the jump button
button.Size = UDim2.fromOffset(64, 64)
button.BackgroundColor3 = UiKit.PALETTE.INK
button.BackgroundTransparency = 0.25
button.TextColor3 = UiKit.PALETTE.TEXT
button.Font = UiKit.FONTS.BOLD
button.TextSize = 16
button.Text = Strings.t("SPRINT_RUN")
button.Visible = UserInputService.TouchEnabled
button.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(1, 0)
round.Parent = button
UiKit.wireFeedback(button, "toggle")
UiKit.enforce(gui)

local down = false
local lowStamina = false

local function syncColors()
	local pal = UiKit.PALETTE
	bar.BackgroundColor3 = pal.INK
	fill.BackgroundColor3 = if lowStamina then pal.AMBER else pal.GREEN
	button.BackgroundColor3 = if down then pal.GREEN else pal.INK
	button.TextColor3 = pal.TEXT
end

UiKit.onPaletteChanged(function()
	syncColors()
end)

local function set(value: boolean)
	value = value and gui.Enabled
	if value ~= down then
		down = value
		syncColors()
		remote:FireServer(down)
	end
end

button.Activated:Connect(function()
	set(not down) -- a tap toggles; holding a thumb here while steering with the other is awkward
end)
-- gameProcessed is not checked for Shift: Roblox's own shift lock claims that key.
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		if not UserInputService:GetFocusedTextBox() then
			-- Settings "Sprint key toggles" (LAUNCH_SPECS L4): a press switches it instead of holding.
			set(if Settings.get(player, "sprintToggle") == true then not down else true)
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonL3 and not processed then
		set(not down)
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.LeftShift and Settings.get(player, "sprintToggle") ~= true then
		set(false)
	end
end)
player.CharacterAdded:Connect(function()
	set(false)
end)

local function showStamina()
	local stamina = player:GetAttribute("Stamina")
	if typeof(stamina) ~= "number" then
		return
	end
	local part = math.clamp(stamina / Movement.STAMINA, 0, 1)
	fill.Size = UDim2.fromScale(part, 1)
	lowStamina = stamina < Movement.RESTART_AT
	syncColors()
	bar.Visible = part < 1
end
player:GetAttributeChangedSignal("Stamina"):Connect(showStamina)

local function showActive()
	local on = ReplicatedStorage:GetAttribute("SprintActive") == true
	if not on then
		set(false)
	end
	gui.Enabled = on
end
ReplicatedStorage:GetAttributeChangedSignal("SprintActive"):Connect(showActive)
showActive()
showStamina()
