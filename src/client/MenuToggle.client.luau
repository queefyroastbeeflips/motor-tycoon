--!strict
-- MenuToggle: clean phone screen. On a short touch screen the six corner buttons (Stats, Sound, Yard, Codex, Paint, Map)
-- hide behind one "Menu" button, so the middle of the view stays clear. Tap Menu to show them, tap again to hide.
-- Desktop and tablets are untouched. This only flips Visible on buttons other scripts build and place; it never moves them.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "MenuToggle"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1
gui.Parent = playerGui

local menu = Instance.new("TextButton")
menu.Position = UDim2.fromOffset(70, 56)
menu.Size = UDim2.fromOffset(84, 44)
menu.BackgroundColor3 = Color3.fromRGB(70, 90, 140)
menu.TextColor3 = Color3.new(1, 1, 1)
menu.Font = Enum.Font.GothamBold
menu.TextSize = 18
menu.Text = "Menu"
menu.Visible = false
menu.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = menu

local collapsed = true
-- Buttons this script moved aside and where they came from, so it only restores its own.
local home: { [GuiObject]: Instance } = {}
local stash = Instance.new("ScreenGui")
stash.Name = "MenuStash"
stash.Enabled = false
stash.ResetOnSpawn = false
stash.Parent = playerGui

local wired: { [GuiObject]: boolean } = {}

local function isCorner(d: Instance): boolean
	if not d:IsA("TextButton") or not d.Parent or not d.Parent:IsA("ScreenGui") then
		return false
	end
	local name = d.Name
	local text = d.Text
	return text == "Stats"
		or name == "YardButton"
		or name == "CodexButton"
		or name == "PaintButton"
		or name == "MapButton"
		or name == "SettingsButton"
		or text == "Yard"
		or string.sub(text, 1, 6) == "Sound:"
		or string.sub(text, 1, 3) == "Map"
end

local function compact(): boolean
	-- Studio-only test switch: set the ForceCompact attribute on the local player to try the phone layout without the emulator.
	if RunService:IsStudio() and player:GetAttribute("ForceCompact") == true then
		return true
	end
	local camera = workspace.CurrentCamera
	if not UserInputService.TouchEnabled or camera == nil then
		return false
	end
	-- Short (landscape phone) or narrow (portrait phone): six 110 px buttons will not fit along the bottom.
	return camera.ViewportSize.Y < 500 or camera.ViewportSize.X < 500
end

-- Open menu: the six buttons sit in one tidy grid under the Menu button. A UIGridLayout sets their cell size and place, so
-- their own Position and Size (which other scripts keep setting for the desktop layout) are left alone and come back
-- untouched when the buttons go home.
local grid = Instance.new("Frame")
grid.Name = "MenuGrid"
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(70, 104)
grid.Size = UDim2.fromOffset(276, 150) -- three rows: six buttons plus Settings
grid.Visible = false
grid.Parent = gui
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.fromOffset(88, 44)
gridLayout.CellPadding = UDim2.fromOffset(6, 6)
gridLayout.SortOrder = Enum.SortOrder.Name
gridLayout.Parent = grid

local function apply()
	local isCompact = compact()
	menu.Visible = isCompact
	menu.Text = if collapsed then "Menu" else "Close"
	grid.Visible = isCompact and not collapsed
	if isCompact then
		local target: Instance = if collapsed then stash else grid
		for _, screen in playerGui:GetChildren() do
			if screen:IsA("ScreenGui") and screen ~= gui and screen ~= stash then
				for _, child in screen:GetChildren() do
					if isCorner(child) then
						-- Moved aside instead of hidden: other scripts keep switching Visible on these buttons.
						local button = child :: GuiObject
						home[button] = screen
						if not wired[button] then
							-- Tapping a button closes the grid so the panel it opens is not hidden behind it.
							wired[button] = true
							(button :: TextButton).Activated:Connect(function()
								task.defer(function()
									if not collapsed then
										collapsed = true
										apply()
									end
								end)
							end)
						end
						child.Parent = target
					end
				end
			end
		end
		for button in home do
			if button.Parent ~= target then
				button.Parent = target
			end
		end
	else
		for button, screen in home do
			home[button] = nil
			button.Parent = screen
		end
	end
end
menu.Activated:Connect(function()
	collapsed = not collapsed
	apply()
end)

UiKit.enforce(gui)
UiKit.focusOnOpen(grid, function(): GuiObject?
	for _, child in grid:GetChildren() do
		if child:IsA("GuiButton") and child.Visible then
			return child
		end
	end
	return menu
end)
UiKit.closeOnB(grid)
grid:GetPropertyChangedSignal("Visible"):Connect(function()
	if not grid.Visible and not collapsed then
		collapsed = true
		apply()
	end
end)

-- Other scripts build their buttons at different times; look again now and then (it is a handful of names).
task.spawn(function()
	while true do
		apply()
		task.wait(0.5)
	end
end)
