--!strict
-- HudDock: Sleek industrial navigation pill & drawer across desktop, touch, and controller.
-- Existing buttons keep their exact event handlers, hotkeys, and priority rules.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))
local DriveHudLayout = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DriveHudLayout")
)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local entries: { [string]: { [string]: number } } = {
	MotorTycoonUI = { YardButton = 1, CodexButton = 3, PaintButton = 4 },
	MapScreen = { MapButton = 2 },
	StatsUi = { StatsButton = 5 },
	AudioFx = { SoundButton = 6 },
	SettingsUi = { SettingsButton = 7 },
	StarterUi = { HelpButton = 8 },
	TruckHelp = { TruckHelpButton = 9 },
	TruckFlip = { TruckFlipButton = 10 },
	ReturnRecap = { LastVisitButton = 11 },
	BuildEntry = { BuildButton = 12 },
	Headlights = { LightsButton = -2 },
	HornControls = { HornButton = -1 },
}

local gui = Instance.new("ScreenGui")
gui.Name = "HudDock"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function styleMenuChip(button: TextButton)
	UiTheme.styleButton(button, "amber")
	button.BackgroundTransparency = 0.04
	button.TextColor3 = UiTheme.COLOR.TextPrimary
	button.Font = UiTheme.FONT.Display
	button.TextScaled = false
	button.TextSize = 15
	button.TextWrapped = false
	UiTheme.corner(button, 12)
end

local function styleDrawerItem(button: TextButton)
	UiTheme.styleButton(button, "ghost")
	button.BackgroundColor3 = UiTheme.COLOR.CardBg
	button.BackgroundTransparency = 0.04
	button.TextColor3 = UiTheme.COLOR.TextPrimary
	button.Font = UiTheme.FONT.Heading
	button.TextScaled = false
	button.TextSize = 14
	button.TextWrapped = true
	UiTheme.corner(button, 10)
	UiTheme.stroke(button, UiTheme.COLOR.BorderSubtle, 1.1, 0.56)
end

local menu = Instance.new("TextButton")
menu.Name = "MenuButton"
menu.Size = UDim2.fromOffset(DriveHudLayout.MENU_WIDTH, 44)
menu.Text = "MENU"
styleMenuChip(menu)
menu.Parent = gui

local panel = Instance.new("ScrollingFrame")
panel.Name = "MenuPanel"
panel.Active = true
panel.Selectable = false
panel.ScrollingDirection = Enum.ScrollingDirection.Y
panel.ScrollBarThickness = 4
panel.ScrollBarImageColor3 = UiTheme.COLOR.Amber
panel.Visible = false
UiTheme.stylePanel(panel, { accent = true, radius = 14, transparency = 0.05 })
panel.Parent = gui

local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 10)
padding.PaddingRight = UDim.new(0, 10)
padding.PaddingTop = UDim.new(0, 12)
padding.PaddingBottom = UDim.new(0, 10)
padding.Parent = panel

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(1 / 3, -6, 0, 44)
grid.CellPadding = UDim2.fromOffset(8, 8)
grid.FillDirectionMaxCells = 3
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = panel

local function layout()
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(800, 600)
	local compact = UserInputService.TouchEnabled
	local width = math.clamp(viewport.X - 24, 176, 316)
	local columns = if width < 268 then 2 else 3
	grid.CellSize = UDim2.new(1 / columns, -6, 0, 44)
	grid.FillDirectionMaxCells = columns
	local safeHeight = if gui.AbsoluteSize.Y > 0 then gui.AbsoluteSize.Y else viewport.Y
	local short = compact and safeHeight < DriveHudLayout.SHORT_HEIGHT
	local left = if short then DriveHudLayout.SHORT_MENU_X
		elseif compact then math.clamp(viewport.X - width - 12, 12, 70)
		else 12
	local menuTop = if short then 8 else 114
	local panelTop = menuTop + 52
	menu.AnchorPoint = Vector2.new(0, if compact then 0 else 1)
	menu.Position = if compact then UDim2.fromOffset(left, menuTop) else UDim2.new(0, left, 1, -12)
	panel.AnchorPoint = menu.AnchorPoint
	panel.Position = if compact then UDim2.fromOffset(left, panelTop) else UDim2.new(0, left, 1, -64)
	local contentHeight = grid.AbsoluteContentSize.Y + 22
	local available = math.max(0, safeHeight - (if compact then panelTop + 10 else 76))
	panel.Size = UDim2.fromOffset(width, math.min(contentHeight, available))
	panel.CanvasSize = UDim2.fromOffset(0, contentHeight)
end

local function firstMenuButton(): TextButton?
	local first: TextButton? = nil
	for _, child in panel:GetChildren() do
		if child:IsA("TextButton") and child.Visible and child.Selectable
			and (not first or child.LayoutOrder < first.LayoutOrder)
		then
			first = child
		end
	end
	return first
end

local function setOpen(open: boolean)
	panel.Visible = open and menu.Visible
end

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	menu.Text = if panel.Visible then "CLOSE" else "MENU"
	local stroke = menu:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = if panel.Visible then UiTheme.COLOR.Orange else UiTheme.COLOR.Amber
	end
	gui.DisplayOrder = if panel.Visible then 8 else 0
end)
UiKit.closeOnB(panel)
UiKit.focusOnOpen(panel, firstMenuButton)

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
end, false, Enum.ContextActionPriority.High.Value + 600, Enum.KeyCode.Escape)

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
		if item.Name == "TruckHelpButton" then
			local function prioritizeRecall()
				item.LayoutOrder = if player:GetAttribute("GuideTruckRecall") == true then 0 else slot
			end
			local routeChanged = player:GetAttributeChangedSignal("GuideTruckRecall"):Connect(prioritizeRecall)
			item.Destroying:Once(function()
				routeChanged:Disconnect()
			end)
			prioritizeRecall()
		end
		item.AnchorPoint = Vector2.zero
		item.Visible = screen.Enabled
		styleDrawerItem(item)
		item.Parent = panel
		local sourceChanged = screen:GetPropertyChangedSignal("Enabled"):Connect(function()
			item.Visible = screen.Enabled
			if panel.Visible and not item.Visible and GuiService.SelectedObject == item then
				GuiService.SelectedObject = firstMenuButton()
			end
		end)
		local sourceDestroyed = screen.Destroying:Connect(function()
			item:Destroy()
		end)
		item.Destroying:Once(function()
			sourceChanged:Disconnect()
			sourceDestroyed:Disconnect()
		end)
		item.Activated:Connect(function()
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

grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(layout)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UiKit.watchViewport(function()
	layout()
end)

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
