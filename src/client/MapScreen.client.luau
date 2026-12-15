--!strict
-- MapScreen (map lane M7): press M or tap the Map button for a top-down map. Regions, roads and named places from
-- the shared config, a dot for you with your heading, and a "?" on the blank square. Landmarks stay hidden on
-- purpose: finding them is the game. Built once on first open (about 700 small frames), updated every 0.2 s while open.
-- Roads are drawn from Config/Roads exactly as the world builds them, so the map cannot disagree with the road.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local Regions = require(config:WaitForChild("Regions") :: ModuleScript) :: any
local Roads = require(config:WaitForChild("Roads") :: ModuleScript) :: any
local MapLabels = require(shared:WaitForChild("MapLabels") :: ModuleScript) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local UiKit = require(script.Parent:WaitForChild("UiKit"))

-- Square map in pixels: fits both width and height, and stays clear above CarryHud on phones.
local camera = game:GetService("Workspace").CurrentCamera
local function computeMapSize(viewport: Vector2): number
	local maxHeight = if viewport.Y < 500
		then viewport.Y - 132
		elseif viewport.X < 1530 then viewport.Y - 222
		else math.floor(viewport.Y * 0.8) - 24
	return math.clamp(math.floor(math.min(viewport.X * 0.92 - 24, maxHeight)), 200, 560)
end
local initialViewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
local MAP_SIZE = computeMapSize(initialViewport)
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
local TEXT_SIZE = math.clamp(math.floor(MAP_SIZE / 40), 9, 13)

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
button.AnchorPoint = Vector2.new(0, 1)
button.Position = UDim2.new(0, 370, 1, -10) -- fourth in the bottom row (Yard, Codex, Paint, Map)
button.Size = UDim2.fromOffset(110, 48)
button.BackgroundColor3 = Color3.fromRGB(70, 90, 130)
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.Font = Enum.Font.GothamBold
button.TextSize = 18
button.Text = if game:GetService("UserInputService").KeyboardEnabled then "Map (M)" else "Map"
Instance.new("UICorner").Parent = button
button.Parent = gui

-- Q32: on a short touch screen this joins the button block beside Stats and Sound, away from the thumbstick.
local function layoutButton()
	local compact = game:GetService("UserInputService").TouchEnabled and camera.ViewportSize.Y < 500
	button.AnchorPoint = Vector2.new(0, if compact then 0 else 1)
	button.Position = if compact then UDim2.fromOffset(186, 152) else UDim2.new(0, 370, 1, -10)
	button.Size = if compact then UDim2.fromOffset(76, 44) else UDim2.fromOffset(110, 48)
end
game:GetService("Workspace").CurrentCamera
	:GetPropertyChangedSignal("ViewportSize")
	:Connect(layoutButton)
layoutButton()

local panel = Instance.new("Frame")
panel.Name = "MapPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(MAP_SIZE + 24, MAP_SIZE + 24)
panel.BackgroundColor3 = Color3.fromRGB(28, 32, 38)
panel.BackgroundTransparency = 0.05
panel.Visible = false
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local function layoutPanel()
	local activeCamera = game:GetService("Workspace").CurrentCamera
	local viewport = if activeCamera then activeCamera.ViewportSize else initialViewport
	local targetSize = computeMapSize(viewport) + 24
	local baseSize = MAP_SIZE + 24
	panelScale.Scale = if baseSize > 0 then math.min(1, targetSize / baseSize) else 1
	if viewport.Y < 500 or viewport.X < 1530 then
		panel.AnchorPoint = Vector2.new(0.5, 1)
		panel.Position = UDim2.new(0.5, 0, 1, -100)
	else
		panel.AnchorPoint = Vector2.new(0.5, 0.5)
		panel.Position = UDim2.fromScale(0.5, 0.5)
	end
end
game:GetService("Workspace").CurrentCamera
	:GetPropertyChangedSignal("ViewportSize")
	:Connect(layoutPanel)
layoutPanel()
UiKit.closeOnB(panel)
-- The open map draws over the other screens' buttons (on a short phone the button row sits across it).
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if panel.Visible then 2 else 0
end)
Instance.new("UICorner").Parent = panel
panel.Parent = gui

local canvas = Instance.new("Frame")
canvas.Name = "Canvas"
canvas.Position = UDim2.fromOffset(12, 12)
canvas.Size = UDim2.fromOffset(MAP_SIZE, MAP_SIZE)
canvas.BackgroundColor3 = Color3.fromRGB(104, 122, 86)
canvas.ClipsDescendants = true
canvas.Parent = panel

local MAP = Regions.MAP
local width = MAP.maxX - MAP.minX
local depth = MAP.maxZ - MAP.minZ
local scale = MAP_SIZE / math.max(width, depth)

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
		if child.Name ~= "YouDot" then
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
	for _, placed in MapLabels.layout(items, TEXT_SIZE, MAP_SIZE, MAP_SIZE) do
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
dot.Parent = canvas
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 2)
title.Size = UDim2.new(1, -64, 0, 14)
title.Font = Enum.Font.Gotham
title.TextSize = 10
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(200, 200, 200)
title.Text = if UserInputService.TouchEnabled then "Map" else "Press M or B to close"
title.Parent = panel

local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -48, 0, 4)
close.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 18
close.Text = "X"
close.ZIndex = 12
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local function updateDot()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local position = toCanvas(root.Position.X, root.Position.Z)
		dot.Position = UDim2.fromOffset(
			math.clamp(position.X, 0, MAP_SIZE),
			math.clamp(position.Y, 0, MAP_SIZE)
		)
	end
end

local function toggle()
	panel.Visible = not panel.Visible
	if panel.Visible then
		if not built or builtOpen ~= (workspace:GetAttribute("FrontierOpen") == true) then
			build()
		end
		updateDot()
	end
end

button.Activated:Connect(toggle)
close.Activated:Connect(function()
	if panel.Visible then
		toggle()
	end
end)
UiKit.enforce(gui)
UiKit.focusOnOpen(panel, function()
	return close
end)
-- The corner minimap (Minimap.client, LAUNCH_SPECS L5) opens the full map through this.
local toggleEvent = Instance.new("BindableEvent")
toggleEvent.Name = "ToggleMap"
toggleEvent.Event:Connect(toggle)
toggleEvent.Parent = gui
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if not processed and input.KeyCode == Enum.KeyCode.M then
		toggle()
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if panel.Visible then
			updateDot()
		end
	end
end)
