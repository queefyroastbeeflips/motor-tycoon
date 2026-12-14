--!strict
-- Sprint input and stamina bar (V2-13). Hold Left Shift, click the left stick, or tap the RUN button on touch.
-- Shows nothing unless the server says sprint is on. The server decides the speed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local DriveHudLayout = require(Config:WaitForChild("DriveHudLayout"))
local Minimap = require(Config:WaitForChild("Minimap"))
local Movement = require(Config:WaitForChild("Movement"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Settings = require(Config:WaitForChild("Settings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer
local remote = Remotes.get("Sprint")

local gui = Instance.new("ScreenGui")
gui.Name = "SprintUi"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local bar = Instance.new("Frame")
bar.Name = "Stamina"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -90)
bar.Size = UDim2.fromOffset(168, 10)
bar.BackgroundColor3 = UiTheme.COLOR.PanelBg
bar.BorderSizePixel = 0
bar.ClipsDescendants = true
bar.Visible = false
UiTheme.markStyled(bar)
UiTheme.corner(bar, 5)
UiTheme.stroke(bar, UiTheme.COLOR.BorderSubtle, 1.0, 0.45)
bar.Parent = gui
local fill = Instance.new("Frame")
fill.BackgroundColor3 = UiTheme.COLOR.Green
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(1, 1)
UiTheme.markStyled(fill)
UiTheme.corner(fill, 5)
fill.Parent = bar

local button = Instance.new("TextButton")
button.Name = "RunButton"
button.AnchorPoint = Vector2.new(1, 1)
button.Position = UDim2.new(1, -30, 1, -170) -- above the jump button
button.Size = UDim2.fromOffset(64, 64)
button.BackgroundColor3 = UiTheme.COLOR.PanelBg
button.BackgroundTransparency = 0.12
button.TextColor3 = UiTheme.COLOR.TextPrimary
button.Font = UiTheme.FONT.Heading
button.TextSize = 15
button.Text = "Run"
button.Selectable = false
button.Visible = false
UiTheme.markStyled(button)
UiTheme.stroke(button, UiTheme.COLOR.Amber, 1.2, 0.45)
button.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(1, 0)
round.Parent = button

local function layout()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local safe = gui.AbsoluteSize
	local width = if safe.X > 0 then safe.X else viewport.X
	local height = if safe.Y > 0 then safe.Y else viewport.Y
	local touch = UserInputService.TouchEnabled and UiKit.inputMode() == "touch"
	if touch and height < DriveHudLayout.SHORT_HEIGHT then
		local x, y = DriveHudLayout.shortControl(
			width,
			height,
			Minimap.diameter(viewport.X, viewport.Y, true)
		)
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Position = UDim2.fromOffset(x, y)
		button.Size = UDim2.fromOffset(DriveHudLayout.SHORT_WIDTH, 44)
		bar.Position = UDim2.new(0.5, 0, 1, -4)
		bar.Size = UDim2.new(1, -20, 0, 4)
		bar.ZIndex = button.ZIndex + 1
		fill.ZIndex = bar.ZIndex
		bar.Parent = button
	else
		button.AnchorPoint = Vector2.new(1, 1)
		button.Position = UDim2.new(1, -30, 1, -170)
		button.Size = UDim2.fromOffset(64, 64)
		bar.Position = UDim2.new(0.5, 0, 1, if touch then -110 else -90)
		bar.Size = UDim2.fromOffset(160, 8)
		bar.ZIndex = 1
		fill.ZIndex = 1
		bar.Parent = gui
	end
end

local humanoid: Humanoid? = nil
local down = false
local function onFoot(): boolean
	local current = humanoid
	return current ~= nil
		and current.Parent ~= nil
		and current.Parent == player.Character
		and current.Health > 0
		and current.SeatPart == nil
end

local function set(value: boolean)
	if value and UiKit.hasOpenPanel() then
		return
	end
	value = value and gui.Enabled and onFoot()
	if value ~= down then
		down = value
		button.Text = if down then "Walk" else "Run"
		button.BackgroundColor3 = if down
			then Color3.fromRGB(60, 140, 80)
			else Color3.fromRGB(28, 30, 36)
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
UserInputService.WindowFocusReleased:Connect(function()
	set(false)
end)

local function showStamina()
	local stamina = player:GetAttribute("Stamina")
	if typeof(stamina) ~= "number" then
		return
	end
	local part = math.clamp(stamina / Movement.STAMINA, 0, 1)
	fill.Size = UDim2.fromScale(part, 1)
	fill.BackgroundColor3 = if stamina < Movement.RESTART_AT
		then Color3.fromRGB(230, 140, 60)
		else Color3.fromRGB(110, 210, 120)
	bar.Visible = onFoot() and part < 1
end
player:GetAttributeChangedSignal("Stamina"):Connect(showStamina)

local function showActive()
	local on = ReplicatedStorage:GetAttribute("SprintActive") == true
	gui.Enabled = on
	if not on then
		set(false)
	end
end

local function refreshControls()
	local walking = onFoot()
	if not walking then
		set(false)
	end
	button.Visible = walking and UserInputService.TouchEnabled and UiKit.inputMode() == "touch"
	showStamina()
end

local seatChanged: RBXScriptConnection? = nil
local died: RBXScriptConnection? = nil
local function watchCharacter(character: Model)
	if seatChanged then
		seatChanged:Disconnect()
		seatChanged = nil
	end
	if died then
		died:Disconnect()
		died = nil
	end
	humanoid = nil
	refreshControls()
	local candidate = character:WaitForChild("Humanoid", 15)
	if player.Character ~= character or not candidate or not candidate:IsA("Humanoid") then
		return
	end
	humanoid = candidate
	seatChanged = candidate:GetPropertyChangedSignal("SeatPart"):Connect(refreshControls)
	died = candidate.Died:Connect(refreshControls)
	refreshControls()
end

ReplicatedStorage:GetAttributeChangedSignal("SprintActive"):Connect(showActive)
UserInputService.LastInputTypeChanged:Connect(function()
	layout()
	refreshControls()
end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UiKit.watchViewport(layout)
player.CharacterAdded:Connect(watchCharacter)
player.CharacterRemoving:Connect(function()
	humanoid = nil
	refreshControls()
end)
showActive()
if player.Character then
	task.spawn(watchCharacter, player.Character)
end
