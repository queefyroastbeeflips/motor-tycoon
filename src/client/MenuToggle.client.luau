--!strict
-- MenuToggle: clean phone screen. On a short touch screen the six corner buttons (Stats, Sound, Yard, Codex, Paint, Map)
-- hide behind one "Menu" button, so the middle of the view stays clear. Tap Menu to show them, tap again to hide.
-- Desktop and tablets are untouched. This only flips Visible on buttons other scripts build and place; it never moves them.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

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
menu.BackgroundColor3 = UiKit.PALETTE.BLUE
menu.TextColor3 = UiKit.PALETTE.TEXT
menu.Font = UiKit.FONTS.BOLD
menu.TextSize = UiKit.fontSize(18)
menu.TextWrapped = true
menu.Text = "Menu"
menu.NextSelectionUp = menu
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
	local camera = Workspace.CurrentCamera
	if not UserInputService.TouchEnabled or camera == nil then
		return false
	end
	-- Short (landscape phone) or narrow (portrait phone): six 110 px buttons will not fit along the bottom.
	return camera.ViewportSize.Y < 500 or camera.ViewportSize.X < 500
end

local function isGamepadActive(): boolean
	local last = UserInputService:GetLastInputType()
	return UserInputService.GamepadEnabled
		or string.sub(last.Name, 1, 7) == "Gamepad"
		or last == Enum.UserInputType.Keyboard
end

-- Open menu: the corner buttons and active Season 1 quick-open tiles sit in one tidy grid under the Menu button.
-- A UIGridLayout sets their cell size and place, so corner buttons' own Position and Size (which other scripts keep
-- setting for the desktop layout) are left alone and come back untouched when they go home.
local grid = Instance.new("Frame")
grid.Name = "MenuGrid"
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(70, 104)
grid.Size = UDim2.fromOffset(276, 0)
grid.AutomaticSize = Enum.AutomaticSize.Y
grid.Visible = false
grid.Parent = gui
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.fromOffset(88, 44)
gridLayout.CellPadding = UDim2.fromOffset(6, 6)
gridLayout.SortOrder = Enum.SortOrder.Name
gridLayout.Parent = grid

type SeasonTileSpec = {
	name: string,
	order: number,
	labelKey: string,
	guiName: string,
	eventName: string,
	isEnabled: () -> boolean,
}

local function hasSkillCountAttribute(): boolean
	for attrName, value in player:GetAttributes() do
		if string.sub(attrName, 1, 11) == "SkillCount_" and typeof(value) == "number" then
			return true
		end
	end
	return false
end

local SEASON_TILES: { SeasonTileSpec } = {
	{
		name = "Z_Season_Pass",
		order = 101,
		labelKey = "PASS_TITLE",
		guiName = "SeasonPassUi",
		eventName = "ToggleSeasonPass",
		isEnabled = function(): boolean
			return player:GetAttribute("PassOn") == true
		end,
	},
	{
		name = "Z_Season_Crew",
		order = 102,
		labelKey = "CREW_TITLE",
		guiName = "CrewUi",
		eventName = "ToggleCrew",
		isEnabled = function(): boolean
			return player:GetAttribute("CrewOn") == true
		end,
	},
	{
		name = "Z_Season_Quests",
		order = 103,
		labelKey = "QUEST_TITLE",
		guiName = "QuestUi",
		eventName = "ToggleQuests",
		isEnabled = function(): boolean
			return player:GetAttribute("QuestOn") == true
		end,
	},
	{
		name = "Z_Season_Skills",
		order = 104,
		labelKey = "SKILLS_TITLE",
		guiName = "SkillsUi",
		eventName = "ToggleSkills",
		isEnabled = hasSkillCountAttribute,
	},
	{
		name = "Z_Season_Legacy",
		order = 105,
		labelKey = "LEGACY_TITLE",
		guiName = "LegacyUi",
		eventName = "ToggleLegacy",
		isEnabled = function(): boolean
			return typeof(player:GetAttribute("LegacyStars")) == "number"
		end,
	},
}

local seasonButtons: { { button: TextButton, stroke: UIStroke, isEnabled: () -> boolean } } = {}
local priorFocus: GuiObject? = nil

local function sortedVisibleTiles(): { GuiButton }
	local visible: { GuiButton } = {}
	for _, child in grid:GetChildren() do
		if child:IsA("GuiButton") and child.Visible then
			table.insert(visible, child)
		end
	end
	table.sort(visible, function(a: GuiButton, b: GuiButton): boolean
		return a.Name < b.Name
	end)
	return visible
end

local function gridColumns(): number
	local camera = Workspace.CurrentCamera
	local vw = if camera and camera.ViewportSize.X > 100 then camera.ViewportSize.X else 360
	local vh = if camera and camera.ViewportSize.Y > 100 then camera.ViewportSize.Y else 640
	-- Landscape short viewports (640x360) spread into 5 columns so MenuGrid stays above the bottom thumb zone.
	local maxCols = if vh < 500 and vw >= 500 then 5 else 3
	local availW = math.max(182, vw - 82)
	local cellStep = gridLayout.CellSize.X.Offset + gridLayout.CellPadding.X.Offset
	grid.Size =
		UDim2.fromOffset(math.min(maxCols * cellStep - gridLayout.CellPadding.X.Offset, availW), 0)
	return math.max(
		1,
		math.min(maxCols, math.floor((availW + gridLayout.CellPadding.X.Offset) / cellStep))
	)
end

local function wireGridFocus()
	local cols = gridColumns()
	local tiles = sortedVisibleTiles()
	UiKit.wireFocusOrder(tiles :: any, cols, false)
	menu.NextSelectionDown = (if grid.Visible and #tiles > 0 then tiles[1] else nil) :: any
end

local function refreshSeasonButtons()
	for _, entry in seasonButtons do
		entry.button.Visible = entry.isEnabled()
	end
end

local function restoreFocusOnClose()
	if isGamepadActive() then
		task.defer(function()
			if
				not grid.Visible
				and (
					GuiService.SelectedObject == nil
					or GuiService.SelectedObject:IsDescendantOf(grid)
				)
			then
				if priorFocus and priorFocus:IsDescendantOf(playerGui) and priorFocus ~= menu then
					if (priorFocus :: GuiObject).Visible then
						GuiService.SelectedObject = priorFocus
						priorFocus = nil
						return
					end
				end
				if menu.Visible then
					GuiService.SelectedObject = menu
				end
			end
			priorFocus = nil
		end)
	else
		priorFocus = nil
	end
end

local function apply()
	refreshSeasonButtons()
	local isCompact = compact()
	local wasGridVisible = grid.Visible
	menu.Visible = isCompact
	menu.Text = if collapsed then "Menu" else "Close"
	local showGrid = isCompact and not collapsed
	if showGrid and not wasGridVisible then
		if not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(grid)) then
			priorFocus = GuiService.SelectedObject
		end
	end
	grid.Visible = showGrid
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
	wireGridFocus()
	if wasGridVisible and not grid.Visible then
		restoreFocusOnClose()
	end
end

for _, spec in SEASON_TILES do
	local pal = UiKit.PALETTE
	local btn = Instance.new("TextButton")
	btn.Name = spec.name
	btn.LayoutOrder = spec.order
	btn.Size = UDim2.fromOffset(88, 44)
	btn.BackgroundColor3 = pal.CARD
	btn.BorderSizePixel = 0
	btn.TextColor3 = pal.GOLD
	btn.Font = UiKit.FONTS.BOLD
	btn.TextSize = 14
	btn.TextScaled = true
	btn.TextWrapped = true
	btn.Text = Strings.t(spec.labelKey)
	btn.Visible = false
	btn.Parent = grid

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = btn

	local btnStroke = Instance.new("UIStroke")
	btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	btnStroke.Color = pal.GOLD
	btnStroke.Thickness = 1
	btnStroke.Transparency = 0.35
	btnStroke.Parent = btn

	local btnPad = Instance.new("UIPadding")
	btnPad.PaddingLeft = UDim.new(0, 4)
	btnPad.PaddingRight = UDim.new(0, 4)
	btnPad.PaddingTop = UDim.new(0, 2)
	btnPad.PaddingBottom = UDim.new(0, 2)
	btnPad.Parent = btn

	local textLimit = Instance.new("UITextSizeConstraint")
	textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	textLimit.MaxTextSize = UiKit.fontSize(15)
	textLimit.Parent = btn

	UiKit.wireFeedback(btn, "click")
	btn.Activated:Connect(function()
		if not collapsed then
			collapsed = true
			apply()
		end
		local targetGui = playerGui:FindFirstChild(spec.guiName)
		local ev = if targetGui then targetGui:FindFirstChild(spec.eventName) else nil
		if ev and ev:IsA("BindableEvent") then
			ev:Fire()
		end
	end)

	table.insert(seasonButtons, {
		button = btn,
		stroke = btnStroke,
		isEnabled = spec.isEnabled,
	})
end

local function applyPalette()
	local pal = UiKit.PALETTE
	menu.BackgroundColor3 = pal.BLUE
	menu.TextColor3 = pal.TEXT
	local menuWidth = 84 + math.round((UiKit.textScale() - 1) * 24)
	menu.Size = UDim2.fromOffset(menuWidth, 44)
	grid.Position = UDim2.fromOffset(menu.Position.X.Offset, 104)
	for _, entry in seasonButtons do
		entry.button.BackgroundColor3 = pal.CARD
		entry.button.TextColor3 = pal.GOLD
		entry.stroke.Color = pal.GOLD
	end
end

local function applyTextScale()
	menu.TextSize = UiKit.fontSize(18)
	menu.Size = UDim2.fromOffset(84 + math.round((UiKit.textScale() - 1) * 24), 44)
	local scale = UiKit.textScale()
	local cellW = 88 + math.round((scale - 1) * 18)
	local cellH = 44 + math.round((scale - 1) * 16)
	gridLayout.CellSize = UDim2.fromOffset(cellW, cellH)
	for _, entry in seasonButtons do
		local textLimit = entry.button:FindFirstChildOfClass("UITextSizeConstraint")
		if textLimit then
			textLimit.MaxTextSize = UiKit.fontSize(15)
		end
	end
	wireGridFocus()
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)
do
	local camConn: RBXScriptConnection? = nil
	local function bindCamera(cam: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(apply)
		end
		apply()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

for _, attrName in { "PassOn", "CrewOn", "QuestOn", "LegacyStars" } do
	player:GetAttributeChangedSignal(attrName):Connect(refreshSeasonButtons)
end
player.AttributeChanged:Connect(function(attrName: string)
	if string.sub(attrName, 1, 11) == "SkillCount_" then
		refreshSeasonButtons()
	end
end)
refreshSeasonButtons()

menu.Activated:Connect(function()
	collapsed = not collapsed
	apply()
end)

UiKit.enforce(gui)
UiKit.focusOnOpen(grid, function(): GuiObject?
	local tiles = sortedVisibleTiles()
	if #tiles > 0 then
		return tiles[1] :: GuiObject
	end
	return menu
end)
UiKit.closeOnB(grid)
grid:GetPropertyChangedSignal("Visible"):Connect(function()
	if not grid.Visible and not collapsed then
		collapsed = true
		apply()
		restoreFocusOnClose()
	end
end)

-- Other scripts build their buttons at different times; look again now and then (it is a handful of names).
task.spawn(function()
	while true do
		apply()
		task.wait(0.5)
	end
end)
