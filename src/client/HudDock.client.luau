--!strict
-- One navigation menu across desktop, touch and controller. Existing buttons keep their handlers.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local entries: { [string]: { [string]: number } } = {
	MotorTycoonUI = { YardButton = 1, CodexButton = 3, PaintButton = 4 },
	MapScreen = { MapButton = 2 },
	StatsUi = { StatsButton = 5 },
	AudioFx = { SoundButton = 6 },
	SettingsUi = { SettingsButton = 7 },
	StarterUi = { HelpButton = 8 },
}

local gui = Instance.new("ScreenGui")
gui.Name = "HudDock"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function style(button: TextButton)
	button.BackgroundColor3 = Color3.fromRGB(32, 38, 50)
	button.BackgroundTransparency = 0.02
	button.TextColor3 = Color3.fromRGB(246, 246, 240)
	button.Font = Enum.Font.GothamBold
	button.TextScaled = false
	button.TextSize = 15
	button.AutoButtonColor = true
	local edge = button:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	edge.Color = Color3.fromRGB(255, 205, 60)
	edge.Transparency = 0.48
	edge.Thickness = 1.5
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = button
	if not button:FindFirstChildOfClass("UICorner") then
		Instance.new("UICorner").Parent = button
	end
end

local menu = Instance.new("TextButton")
menu.Name = "MenuButton"
menu.Size = UDim2.fromOffset(84, 44)
menu.Text = "Menu"
style(menu)
menu.Parent = gui

local panel = Instance.new("ScrollingFrame")
panel.Name = "MenuPanel"
panel.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
panel.BackgroundTransparency = 0.04
panel.Active = true
panel.Selectable = false
panel.ScrollingDirection = Enum.ScrollingDirection.Y
panel.ScrollBarThickness = 4
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner").Parent = panel

local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 8)
padding.PaddingRight = UDim.new(0, 8)
padding.PaddingTop = UDim.new(0, 8)
padding.PaddingBottom = UDim.new(0, 8)
padding.Parent = panel

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(1 / 3, -4, 0, 44)
grid.CellPadding = UDim2.fromOffset(6, 6)
grid.FillDirectionMaxCells = 3
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = panel

local function layout()
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(800, 600)
	local compact = UserInputService.TouchEnabled
	local width = math.clamp(viewport.X - 24, 166, 296)
	local left = if compact then math.clamp(viewport.X - width - 12, 12, 70) else 12
	menu.AnchorPoint = Vector2.new(0, if compact then 0 else 1)
	menu.Position = if compact then UDim2.fromOffset(left, 96) else UDim2.new(0, left, 1, -12)
	panel.AnchorPoint = menu.AnchorPoint
	panel.Position = if compact then UDim2.fromOffset(left, 146) else UDim2.new(0, left, 1, -62)
	local contentHeight = grid.AbsoluteContentSize.Y + 16
	local available = math.max(50, viewport.Y - (if compact then 184 else 100))
	panel.Size = UDim2.fromOffset(width, math.min(contentHeight, available))
	panel.CanvasSize = UDim2.fromOffset(0, contentHeight)
end

local function setOpen(open: boolean)
	open = open and menu.Visible
	panel.Visible = open
	menu.Text = if open then "Close" else "Menu"
	gui.DisplayOrder = if open then 8 else 0
	local selected = GuiService.SelectedObject
	if not open and selected and selected:IsDescendantOf(panel) then
		GuiService.SelectedObject = nil
	elseif open and UiKit.inputMode() == "gamepad" then
		local first: TextButton? = nil
		for _, child in panel:GetChildren() do
			if
				child:IsA("TextButton")
				and child.Visible
				and (not first or child.LayoutOrder < first.LayoutOrder)
			then
				first = child
			end
		end
		GuiService.SelectedObject = first or menu
	end
end

local function updatePlacement()
	menu.Visible = player:GetAttribute("PlacingMachine") ~= true
		and player:GetAttribute("BuildingYard") ~= true
	if not menu.Visible then
		setOpen(false)
	end
end
player:GetAttributeChangedSignal("PlacingMachine"):Connect(updatePlacement)
player:GetAttributeChangedSignal("BuildingYard"):Connect(updatePlacement)
updatePlacement()

menu.Activated:Connect(function()
	setOpen(not panel.Visible)
end)

ContextActionService:BindActionAtPriority("MotorHudMenu", function(_, state)
	if not menu.Visible or UserInputService:GetFocusedTextBox() then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Begin then
		setOpen(not panel.Visible)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Tab, Enum.KeyCode.ButtonSelect)

ContextActionService:BindActionAtPriority("MotorHudMenuBack", function(_, state)
	if not panel.Visible then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Begin then
		setOpen(false)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 600, Enum.KeyCode.ButtonB, Enum.KeyCode.Escape)

local function watch(screen: Instance)
	local order = entries[screen.Name]
	if not order or not screen:IsA("ScreenGui") then
		return
	end
	local function register(item: Instance)
		local slot = order[item.Name]
		if not slot or not item:IsA("TextButton") then
			return
		end
		item.LayoutOrder = slot
		item.AnchorPoint = Vector2.zero
		item.Visible = screen.Enabled
		style(item)
		item.Parent = panel
		local sourceChanged = screen:GetPropertyChangedSignal("Enabled"):Connect(function()
			item.Visible = screen.Enabled
		end)
		local sourceDestroyed = screen.Destroying:Connect(function()
			item:Destroy()
		end)
		item.Destroying:Once(function()
			sourceChanged:Disconnect()
			sourceDestroyed:Disconnect()
		end)
		item.Activated:Connect(function()
			-- The original handler opens the panel, and this closes the navigation menu.
			setOpen(false)
		end)
	end
	screen.ChildAdded:Connect(register)
	for _, item in screen:GetChildren() do
		register(item)
	end
end

playerGui.ChildAdded:Connect(watch)
for _, screen in playerGui:GetChildren() do
	watch(screen)
end

local cameraLayout: RBXScriptConnection? = nil
local function watchCamera()
	if cameraLayout then
		cameraLayout:Disconnect()
	end
	local camera = Workspace.CurrentCamera
	cameraLayout = if camera
		then camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		else nil
	layout()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(layout)
watchCamera()

-- Roblox's player list duplicates the balance. Retry only while CoreGui is starting.
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)
