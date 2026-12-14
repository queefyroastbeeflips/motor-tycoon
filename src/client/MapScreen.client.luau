--!strict
-- MapScreen (map lane M7): press M or tap the Map button for a top-down map. Regions, roads and named places from
-- the shared config, a dot for you with your heading, and a "?" on the blank square. Landmarks stay hidden on
-- purpose: finding them is the game. Built once on first open (about 700 small frames), updated every 0.2 s while open.
-- Roads are drawn from Config/Roads exactly as the world builds them, so the map cannot disagree with the road.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local Regions = require(config:WaitForChild("Regions") :: ModuleScript) :: any
local Roads = require(config:WaitForChild("Roads") :: ModuleScript) :: any
local MapLabels = require(shared:WaitForChild("MapLabels") :: ModuleScript) :: any
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Square map in pixels: up to 560, but never taller than 80 percent of the screen so a phone in landscape fits it.
local camera = Workspace.CurrentCamera
local viewport = if camera then camera.ViewportSize else Vector2.new(800, 720)
local mapSize = if viewport.X > 100 and viewport.Y > 100
	then MapLabels.canvasSize(viewport.X, viewport.Y)
	else MapLabels.canvasSize(800, 720)
local PLACES = {
	{ name = "Westfield", x = 0, z = -170 },
	{ name = "Town Square", x = 170, z = 80 },
	{ name = "Speedway", x = 560, z = -310 },
	{ name = "Stunt Park", x = 860, z = -340 },
	{ name = "Salvage Junction", x = -120, z = 560 },
	{ name = "Wind Farm", x = 210, z = 1010 },
	{ name = "Fire Lookout", x = -1180, z = 1640 },
	{ name = "Ridge Sawmill", x = -640, z = 1110 },
	{ name = "Iron Crane", x = 1330, z = 1560 },
	{ name = "Crusher Quarry", x = 250, z = 700 },
	{ name = "Rusty Mile Bridge", x = 1500, z = 400 },
	{ name = "Old Smokey", x = 2000, z = 600 },
	{ name = "Widowmaker Pass", x = -1250, z = 320 },
	{ name = "Dustbowl", x = -2150, z = 400 },
	{ name = "Bogwater", x = 1100, z = 2500 },
	{ name = "Lake Rust", x = -260, z = 780 },
	{ name = "Ironworks", x = 900, z = 1300 },
	{ name = "Pine Ridge", x = -850, z = 1350 },
}
local BLANK_SQUARE = { x = 1250, z = -250 }

-- Who keeps the spot when two names would print on top of each other (MapLabels.layout, tests/test_map_labels):
-- towns first, then the places you drive to, then the far-off ones. Anything not listed counts as 3.
local PLACE_PRIORITY: { [string]: number } = {
	Westfield = 10,
	Ironworks = 9,
	["Pine Ridge"] = 9,
	["Town Square"] = 8,
	["Salvage Junction"] = 7,
	Speedway = 6,
	["Stunt Park"] = 6,
	["Lake Rust"] = 6,
	["Crusher Quarry"] = 6,
	["Iron Crane"] = 5,
	["Wind Farm"] = 5,
	["Fire Lookout"] = 5,
	["Ridge Sawmill"] = 5,
}
-- Text shrinks with the map so a small phone still shows most names (9 on the smallest map, 13 on the largest).

-- Q26: while the server flag "frontier" is off (workspace attribute FrontierOpen, set by World/Frontier), the areas
-- behind the closed roads stay off the map: no ground patch, no road line, no name.
-- UPDATE1_SPECS U6: each hidden road, region and place belongs to an area; Config/Regions.areaOpen says whether that area
-- is open (the flag is the master switch, Regions.OPEN picks the areas). Update 1 shows only the Crusher Quarry.
local FRONTIER_ROADS: { [string]: string } = {
	QuarryRoad = "CrusherQuarry",
	FlatsRoad = "OldSmokey",
	TollBridge = "OldSmokey",
	SmokeyRoad = "OldSmokey",
	SaltRoad = "Dustbowl",
	WidowmakerPass = "OldSmokey",
	DustMain = "Dustbowl",
	BogRoad = "Bogwater",
	BogEast = "Bogwater",
	BogNorth = "Bogwater",
	BogPier = "Bogwater",
}
local FRONTIER_REGIONS: { [string]: string } = {
	CrusherQuarry = "CrusherQuarry",
	OldSmokey = "OldSmokey",
	Dustbowl = "Dustbowl",
	Bogwater = "Bogwater",
}
local FRONTIER_PLACES: { [string]: string } = {
	["Crusher Quarry"] = "CrusherQuarry",
	["Rusty Mile Bridge"] = "OldSmokey",
	["Old Smokey"] = "OldSmokey",
	["Widowmaker Pass"] = "OldSmokey",
	Dustbowl = "Dustbowl",
	Bogwater = "Bogwater",
}

local function hidden(area: string?, frontierOn: boolean): boolean
	return area ~= nil and not Regions.areaOpen(area, frontierOn)
end

local gui = Instance.new("ScreenGui")
gui.Name = "MapScreen"
gui.ResetOnSpawn = false
gui.Enabled = true
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "MapButton"
button.Size = UDim2.fromOffset(110, 48)
button.TextSize = 16
local function updateButtonLabel()
	button.Text = if UiKit.inputMode() == "keyboard" then "Map (M)" else "Map"
end
updateButtonLabel()
UserInputService.LastInputTypeChanged:Connect(updateButtonLabel)
UiTheme.styleButton(button, "secondary")
button.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "MapPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(mapSize + 24, mapSize + 72)
panel.Active = true
panel.Visible = false
UiTheme.stylePanel(panel, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.04 })
UiKit.closeOnB(panel)
-- The open map draws over the other screens' buttons (on a short phone the button row sits across it).
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if panel.Visible then 1 else 0
end)
panel.Parent = gui
local close = UiKit.addCloseButton(panel)
UiTheme.styleButton(close, "danger")
close.Position = UDim2.new(1, -54, 0, 10)
UiKit.focusOnOpen(panel, function()
	return close
end)

local canvas = Instance.new("Frame")
canvas.Name = "Canvas"
canvas.Position = UDim2.fromOffset(12, 60)
canvas.Size = UDim2.fromOffset(mapSize, mapSize)
canvas.BackgroundColor3 = Color3.fromRGB(104, 122, 86)
canvas.ClipsDescendants = true
UiTheme.markStyled(canvas)
UiTheme.corner(canvas, 10)
UiTheme.stroke(canvas, UiTheme.COLOR.BorderSubtle, 1.2, 0.5)
canvas.Parent = panel

local MAP = Regions.MAP
local width = MAP.maxX - MAP.minX
local depth = MAP.maxZ - MAP.minZ
local scale = mapSize / math.max(width, depth)

-- World (x, z) to canvas pixels: +X to the right, +Z up the screen.
local function toCanvas(x: number, z: number): Vector2
	return Vector2.new((x - MAP.minX) * scale, (MAP.maxZ - z) * scale)
end

local built = false

local function label(text: string, position: Vector2, size: number, color: Color3)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(position.X, position.Y)
	l.Size = UDim2.fromOffset(MapLabels.width(text, size), MapLabels.height(size))
	l.Font = Enum.Font.GothamBold
	l.TextSize = size
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.5
	l.Text = text
	l.ZIndex = 5
	l.Parent = canvas
end

local function line(a: Vector2, b: Vector2, thickness: number, color: Color3)
	local delta = b - a
	local length = delta.Magnitude
	if length < 0.5 then
		return
	end
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	f.Size = UDim2.fromOffset(length + 1, thickness)
	f.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = 2
	f.Parent = canvas
end

local builtOpen = false

local function build()
	built = true
	local open = workspace:GetAttribute("FrontierOpen") == true
	builtOpen = open
	for _, child in canvas:GetChildren() do
		if child.Name ~= "YouDot" and child.Name ~= "GuideDot" then
			child:Destroy()
		end
	end
	for _, region in Regions.list do
		if region.secret or hidden(FRONTIER_REGIONS[region.id], open) then
			continue
		end
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local centre = toCanvas(region.center.X, region.center.Z)
		f.Position = UDim2.fromOffset(centre.X, centre.Y)
		f.Size = UDim2.fromOffset(region.width * scale, region.depth * scale)
		f.BackgroundColor3 = region.groundColor
		f.BackgroundTransparency = 0.25
		f.BorderSizePixel = 0
		f.ZIndex = 1
		f.Parent = canvas
	end
	for _, road in Roads.list do
		if road.secret or hidden(FRONTIER_ROADS[road.id], open) then
			continue
		end
		local points = Roads.polyline(road)
		local thickness = if road.kind == "Highway" then 3 else 2
		local color = if road.surface == "Dirt"
			then Color3.fromRGB(150, 118, 80)
			else Color3.fromRGB(60, 62, 68)
		for i = 1, #points - 1 do
			line(
				toCanvas(points[i].X, points[i].Z),
				toCanvas(points[i + 1].X, points[i + 1].Z),
				thickness,
				color
			)
		end
	end
	local items = {}
	for _, place in PLACES do
		if not hidden(FRONTIER_PLACES[place.name], open) then
			local at = toCanvas(place.x, place.z)
			table.insert(items, {
				name = place.name,
				x = at.X,
				y = at.Y,
				priority = PLACE_PRIORITY[place.name] or 3,
			})
		end
	end
	local blank = toCanvas(BLANK_SQUARE.x, BLANK_SQUARE.z)
	table.insert(items, { name = "?", x = blank.X, y = blank.Y, priority = 100, size = 26 })
	local textSize = math.clamp(math.floor(mapSize / 40), 9, 13)
	for _, placed in MapLabels.layout(items, textSize, mapSize, mapSize) do
		label(
			placed.name,
			Vector2.new(placed.x, placed.y),
			placed.size,
			Color3.fromRGB(255, 255, 255)
		)
	end
end

local dot = Instance.new("Frame")
dot.Name = "YouDot"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Size = UDim2.fromOffset(12, 12)
dot.BackgroundColor3 = Color3.fromRGB(255, 80, 60)
dot.ZIndex = 10
dot.Visible = false
dot.Parent = canvas
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -76, 0, 40)
title.Font = UiTheme.FONT.Display
title.TextSize = 19
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = UiTheme.COLOR.Amber
title.Text = "COUNTY MAP"
title.TextTruncate = Enum.TextTruncate.AtEnd
UiTheme.markStyled(title)
title.Parent = panel

local guideDot = Instance.new("Frame")
guideDot.Name = "GuideDot"
guideDot.AnchorPoint = Vector2.new(0.5, 0.5)
guideDot.Size = UDim2.fromOffset(10, 10)
guideDot.Rotation = 45
guideDot.BackgroundColor3 = Color3.fromRGB(255, 205, 60)
guideDot.BorderSizePixel = 0
guideDot.ZIndex = 9
guideDot.Visible = false
guideDot.Parent = canvas
local guideEdge = Instance.new("UIStroke")
guideEdge.Thickness = 2
guideEdge.Color = Color3.fromRGB(24, 28, 36)
guideEdge.Parent = guideDot

local function updateMarkers()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local position = toCanvas(root.Position.X, root.Position.Z)
		dot.Position =
			UDim2.fromOffset(math.clamp(position.X, 0, mapSize), math.clamp(position.Y, 0, mapSize))
		dot.Visible = true
	else
		dot.Visible = false
	end

	local target = player:GetAttribute("GuideTarget")
	local destination = player:GetAttribute("GuideName")
	if typeof(target) == "Vector3" and typeof(destination) == "string" then
		local position = toCanvas(target.X, target.Z)
		guideDot.Position = UDim2.fromOffset(
			math.clamp(position.X, 8, mapSize - 8),
			math.clamp(position.Y, 8, mapSize - 8)
		)
		guideDot.Visible = true
		title.Text = "Route: " .. destination
		title.TextColor3 = Color3.fromRGB(255, 205, 60)
	else
		guideDot.Visible = false
		title.Text = "County map"
		title.TextColor3 = Color3.fromRGB(200, 200, 200)
	end
end

local resizeQueued = false
local function queueResize()
	if resizeQueued then
		return
	end
	resizeQueued = true
	task.delay(0.15, function()
		resizeQueued = false
		local current = Workspace.CurrentCamera
		local view = current and current.ViewportSize
		if not view or view.X <= 100 or view.Y <= 100 then
			return
		end
		local size = MapLabels.canvasSize(view.X, view.Y)
		if size == mapSize then
			return
		end
		mapSize = size
		scale = mapSize / math.max(width, depth)
		panel.Size = UDim2.fromOffset(mapSize + 24, mapSize + 68)
		canvas.Size = UDim2.fromOffset(mapSize, mapSize)
		built = false
		if panel.Visible then
			build()
			updateMarkers()
		end
	end)
end
UiKit.watchViewport(function()
	queueResize()
end)

local function toggle()
	panel.Visible = not panel.Visible
	if panel.Visible then
		if not built or builtOpen ~= (workspace:GetAttribute("FrontierOpen") == true) then
			build()
		end
		updateMarkers()
	end
end

button.Activated:Connect(toggle)
-- The corner minimap (Minimap.client, LAUNCH_SPECS L5) opens the full map through this.
local toggleEvent = Instance.new("BindableEvent")
toggleEvent.Name = "ToggleMap"
toggleEvent.Event:Connect(toggle)
toggleEvent.Parent = gui
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if
		not processed
		and input.KeyCode == Enum.KeyCode.M
		and not UserInputService:GetFocusedTextBox()
	then
		toggle()
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if panel.Visible then
			updateMarkers()
		end
	end
end)
