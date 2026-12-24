--!strict
-- MapScreen (map lane M7 / G20): press M or tap the Map button for a top-down map. Regions, roads and named places
-- from shared config, zone accent bands & icon badges, shaded locked-frontier overlays, a responsive collapsible/docked
-- 7-tile Map Legend, a dot for you, and a "?" on the blank square.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local Landmarks = require(config:WaitForChild("Landmarks") :: ModuleScript) :: any
local Regions = require(config:WaitForChild("Regions") :: ModuleScript) :: any
local Roads = require(config:WaitForChild("Roads") :: ModuleScript) :: any
local Settings = require(config:WaitForChild("Settings") :: ModuleScript) :: any

local client = script.Parent
local MapZones = require(client:WaitForChild("MapZones"))
local Strings = require(client:WaitForChild("Strings"))
local UiKit = require(client:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function isReducedMotion(): boolean
	if Settings.get(player, "reducedMotion") == true then
		return true
	end
	local ok, val = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and val == true
end

local function computeMapSize(viewport: Vector2): number
	local maxHeight = if viewport.Y < 500
		then viewport.Y - 132
		elseif viewport.X < 1530 then viewport.Y - 222
		else math.floor(viewport.Y * 0.8) - 24
	return math.clamp(math.floor(math.min(viewport.X * 0.92 - 24, maxHeight)), 200, 560)
end

local function computeTextSize(mapSize: number): number
	return math.clamp(math.floor(mapSize / 40), 10, 13)
end

local activeCamera = Workspace.CurrentCamera
local initialViewport = if activeCamera then activeCamera.ViewportSize else Vector2.new(1280, 720)
local MAP_SIZE = computeMapSize(initialViewport)
local LEGEND_WIDTH = 200
local TEXT_SIZE = computeTextSize(MAP_SIZE)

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

-- Closed frontier roads & place labels stay hidden behind their gates while the region tiles show locked overlays.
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
button.Text = if UserInputService.KeyboardEnabled then "Map (M)" else "Map"
Instance.new("UICorner").Parent = button
button.Parent = gui

local function layoutButton()
	local cam = Workspace.CurrentCamera
	local viewY = if cam then cam.ViewportSize.Y else initialViewport.Y
	local compact = UserInputService.TouchEnabled and viewY < 500
	button.AnchorPoint = Vector2.new(0, if compact then 0 else 1)
	button.Position = if compact then UDim2.fromOffset(186, 152) else UDim2.new(0, 370, 1, -10)
	button.Size = if compact then UDim2.fromOffset(76, 44) else UDim2.fromOffset(110, 48)
end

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
Instance.new("UICorner").Parent = panel
panel.Parent = gui
UiKit.fit(panel, MAP_SIZE + LEGEND_WIDTH + 24, MAP_SIZE + 24)

local canvas = Instance.new("Frame")
canvas.Name = "Canvas"
canvas.Position = UDim2.fromOffset(12, 12)
canvas.Size = UDim2.fromOffset(MAP_SIZE, MAP_SIZE)
canvas.BackgroundColor3 = Color3.fromRGB(104, 122, 86)
canvas.ClipsDescendants = true
canvas.Parent = panel
Instance.new("UICorner", canvas).CornerRadius = UDim.new(0, 6)

local MAP = Regions.MAP
local worldWidth = MAP.maxX - MAP.minX
local worldDepth = MAP.maxZ - MAP.minZ
local scale = MAP_SIZE / math.max(worldWidth, worldDepth)

local function toCanvas(x: number, z: number): Vector2
	return Vector2.new((x - MAP.minX) * scale, (MAP.maxZ - z) * scale)
end

-- Helper to draw a compact crisp padlock icon from pure UI frames.
local function createLockGlyph(
	parent: Instance,
	sizePx: number,
	color: Color3,
	zIndex: number
): Frame
	local holder = Instance.new("Frame")
	holder.Name = "LockGlyph"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(sizePx, sizePx)
	holder.ZIndex = zIndex
	holder.Parent = parent

	local shackle = Instance.new("Frame")
	shackle.BackgroundTransparency = 1
	shackle.AnchorPoint = Vector2.new(0.5, 0)
	shackle.Position = UDim2.new(0.5, 0, 0, 1)
	shackle.Size = UDim2.fromOffset(
		math.max(6, math.floor(sizePx * 0.54)),
		math.max(5, math.floor(sizePx * 0.45))
	)
	shackle.ZIndex = zIndex
	shackle.Parent = holder
	Instance.new("UICorner", shackle).CornerRadius = UDim.new(1, 0)
	local shackleStroke = Instance.new("UIStroke")
	shackleStroke.Color = Color3.fromRGB(235, 240, 248)
	shackleStroke.Thickness = math.max(1.5, math.floor(sizePx * 0.14))
	shackleStroke.Parent = shackle

	local body = Instance.new("Frame")
	body.AnchorPoint = Vector2.new(0.5, 1)
	body.Position = UDim2.new(0.5, 0, 1, -1)
	body.Size = UDim2.fromOffset(
		math.max(8, math.floor(sizePx * 0.78)),
		math.max(6, math.floor(sizePx * 0.54))
	)
	body.BackgroundColor3 = color
	body.BorderSizePixel = 0
	body.ZIndex = zIndex + 1
	body.Parent = holder
	Instance.new("UICorner", body).CornerRadius = UDim.new(0, 2)

	return holder
end

local function label(
	text: string,
	position: Vector2,
	size: number,
	color: Color3,
	width: number?,
	height: number?
): TextLabel
	local w = math.ceil(width or math.max(18, #text * size * 0.62 + 8))
	local h = math.ceil(height or (size + 4))
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromOffset(position.X, position.Y)
	l.Size = UDim2.fromOffset(w, h)
	l.Font = Enum.Font.GothamBold
	l.TextSize = math.max(10, size)
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.5
	l.Text = text
	l.ZIndex = 6
	l.Parent = canvas
	return l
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

local regionTiles: { Frame } = {}
local landmarkMarkers: { GuiObject } = {}

local function renderRegionTile(
	region: any,
	open: boolean,
	obstacles: { MapZones.PlaceLabelObstacle }
)
	local state = MapZones.regionState(region.id, open)
	local zone = state.zone
	local bandColor = if zone then zone.bandColor else region.accent

	local tileW = math.max(16, math.floor(region.width * scale + 0.5))
	local tileH = math.max(16, math.floor(region.depth * scale + 0.5))
	local centre = toCanvas(region.center.X, region.center.Z)

	local tile = Instance.new("Frame")
	tile.Name = "Zone_" .. region.id
	tile.AnchorPoint = Vector2.new(0.5, 0.5)
	tile.Position = UDim2.fromOffset(centre.X, centre.Y)
	tile.Size = UDim2.fromOffset(tileW, tileH)
	tile.ClipsDescendants = true
	tile.BorderSizePixel = 0
	tile.ZIndex = 1
	tile.Parent = canvas
	table.insert(regionTiles, tile)
	Instance.new("UICorner", tile).CornerRadius = UDim.new(0, 4)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = tile

	local band = Instance.new("Frame")
	band.Name = "AccentBand"
	band.Size = UDim2.new(1, 0, 0, if MAP_SIZE >= 340 then 4 else 3)
	band.BackgroundColor3 = bandColor
	band.BorderSizePixel = 0
	band.ZIndex = 3
	band.Parent = tile

	if not state.lockedOverlay then
		tile.BackgroundColor3 = region.groundColor
		tile.BackgroundTransparency = 0.22
		stroke.Color = bandColor
		stroke.Transparency = 0.25
		band.BackgroundTransparency = 0.08

		if zone and tileW >= 28 and tileH >= 28 then
			local badgeH = if MAP_SIZE >= 340 then 16 else 15
			local badgeW = if zone.assetId ~= ""
				then badgeH + 24
				else if MAP_SIZE >= 340 then 36 else math.clamp(tileW - 2, 26, 34)
			local badgeX = if tileW < 36 then 1 else 4
			local badgeY = if MAP_SIZE >= 340 then 6 else 5
			local badge = Instance.new("Frame")
			badge.Name = "ZoneBadge"
			badge.Position = UDim2.fromOffset(badgeX, badgeY)
			badge.Size = UDim2.fromOffset(badgeW, badgeH)
			badge.BackgroundColor3 = UiKit.PALETTE.INK
			badge.BackgroundTransparency = 0.16
			badge.ZIndex = 4
			badge.Parent = tile
			Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 4)

			local badgeStroke = Instance.new("UIStroke")
			badgeStroke.Color = bandColor
			badgeStroke.Thickness = 1
			badgeStroke.Transparency = 0.2
			badgeStroke.Parent = badge

			if zone.assetId ~= "" then
				local img = Instance.new("ImageLabel")
				img.BackgroundTransparency = 1
				img.Position = UDim2.fromOffset(2, 1)
				img.Size = UDim2.fromOffset(badgeH - 2, badgeH - 2)
				img.Image = zone.assetId
				img.ZIndex = 5
				img.Parent = badge
			else
				local swatch = Instance.new("Frame")
				swatch.AnchorPoint = Vector2.new(0, 0.5)
				swatch.Position = UDim2.new(0, 4, 0.5, 0)
				swatch.Size = UDim2.fromOffset(6, 6)
				swatch.BackgroundColor3 = bandColor
				swatch.BorderSizePixel = 0
				swatch.ZIndex = 5
				swatch.Parent = badge
				Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)
			end

			local tag = Instance.new("TextLabel")
			tag.BackgroundTransparency = 1
			tag.Position = UDim2.fromOffset(if zone.assetId ~= "" then badgeH + 2 else 12, 0)
			tag.Size = UDim2.new(1, -(if zone.assetId ~= "" then badgeH + 4 else 14), 1, 0)
			tag.Font = UiKit.FONTS.BOLD
			tag.TextSize = 10
			tag.TextColor3 = UiKit.PALETTE.TEXT
			tag.TextXAlignment = Enum.TextXAlignment.Center
			tag.Text = zone.shortTag
			tag.ZIndex = 5
			tag.Parent = badge

			table.insert(obstacles, {
				x = centre.X - tileW * 0.5 + badgeX + badgeW * 0.5,
				y = centre.Y - tileH * 0.5 + badgeY + badgeH * 0.5,
				width = badgeW,
				height = badgeH,
			})
		end
	else
		local overlay = MapZones.LOCKED_OVERLAY
		tile.BackgroundColor3 = overlay.tintColor
		tile.BackgroundTransparency = 0.22
		stroke.Color = overlay.borderColor
		stroke.Transparency = 0.2
		band.BackgroundTransparency = 0.55

		if overlay.assetId ~= "" then
			local img = Instance.new("ImageLabel")
			img.Name = "LockedPattern"
			img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(1, 1)
			img.Image = overlay.assetId
			img.ImageTransparency = 0.2
			img.ZIndex = 2
			img.Parent = tile
		else
			-- Subtle diagonal hazard bars clipped to the locked region footprint.
			local span = math.max(tileW, tileH) * 2
			for idx = -2, 2 do
				local stripe = Instance.new("Frame")
				stripe.AnchorPoint = Vector2.new(0.5, 0.5)
				stripe.Position = UDim2.new(0.5, idx * 18, 0.5, 0)
				stripe.Size = UDim2.fromOffset(4, span)
				stripe.Rotation = 35
				stripe.BackgroundColor3 = overlay.borderColor
				stripe.BackgroundTransparency = 0.84
				stripe.BorderSizePixel = 0
				stripe.ZIndex = 2
				stripe.Parent = tile
			end
		end

		local lockPillW = math.clamp(tileW - 4, 26, 88)
		local lockPillH = if MAP_SIZE >= 340 then 22 else 20
		local lockPill = Instance.new("Frame")
		lockPill.Name = "LockBadge"
		lockPill.AnchorPoint = Vector2.new(0.5, 0.5)
		lockPill.Position = UDim2.fromScale(0.5, 0.5)
		lockPill.Size = UDim2.fromOffset(lockPillW, lockPillH)
		lockPill.BackgroundColor3 = UiKit.PALETTE.INK
		lockPill.BackgroundTransparency = 0.08
		lockPill.ZIndex = 4
		lockPill.Parent = tile
		Instance.new("UICorner", lockPill).CornerRadius = UDim.new(0, 6)

		local lockStroke = Instance.new("UIStroke")
		lockStroke.Color = overlay.borderColor
		lockStroke.Thickness = 1.2
		lockStroke.Parent = lockPill

		local glyphSize = if MAP_SIZE >= 340 then 12 else 10
		local glyph = createLockGlyph(lockPill, glyphSize, overlay.borderColor, 5)
		glyph.AnchorPoint = Vector2.new(0, 0.5)
		glyph.Position = UDim2.new(0, 4, 0.5, 0)

		local lockText = Instance.new("TextLabel")
		lockText.BackgroundTransparency = 1
		lockText.Position = UDim2.fromOffset(glyphSize + 6, 0)
		lockText.Size = UDim2.new(1, -(glyphSize + 9), 1, 0)
		lockText.Font = UiKit.FONTS.BOLD
		lockText.TextSize = 10
		lockText.TextColor3 = overlay.borderColor
		lockText.TextXAlignment = Enum.TextXAlignment.Left
		lockText.TextTruncate = Enum.TextTruncate.AtEnd
		lockText.Text = if lockPillW >= 72
			then overlay.label
			else (if zone then zone.shortTag else overlay.label)
		lockText.ZIndex = 5
		lockText.Parent = lockPill

		table.insert(obstacles, {
			x = centre.X,
			y = centre.Y,
			width = lockPillW,
			height = lockPillH,
		})

		if tileH >= 58 and MAP_SIZE >= 300 then
			local sub = Instance.new("TextLabel")
			sub.BackgroundTransparency = 1
			sub.AnchorPoint = Vector2.new(0.5, 0)
			sub.Position = UDim2.new(0.5, 0, 0.5, math.floor(lockPillH / 2) + 3)
			sub.Size = UDim2.new(1, -8, 0, 14)
			sub.Font = UiKit.FONTS.BODY
			sub.TextSize = 10
			sub.TextColor3 = UiKit.PALETTE.MUTED
			sub.TextStrokeTransparency = 0.45
			sub.TextTruncate = Enum.TextTruncate.AtEnd
			sub.Text = region.name
			sub.ZIndex = 4
			sub.Parent = tile

			table.insert(obstacles, {
				x = centre.X,
				y = centre.Y + math.floor(lockPillH / 2) + 10,
				width = math.max(24, tileW - 8),
				height = 14,
			})
		end
	end
end

local built = false
local builtOpen = false

local function isPersistentCanvasChild(name: string): boolean
	return name == "YouDot"
		or name == "WaypointPin"
		or name == "RouteLine"
		or name == "BarnMarker"
		or name == "PinTapSurface"
		or string.sub(name, 1, 12) == "WreckMarker_"
		or string.sub(name, 1, 10) == "RescuePin_"
end

local function build()
	built = true
	local open = Workspace:GetAttribute("FrontierOpen") == true
	builtOpen = open
	table.clear(regionTiles)
	table.clear(landmarkMarkers)
	for _, child in canvas:GetChildren() do
		if not isPersistentCanvasChild(child.Name) then
			child:Destroy()
		end
	end

	local badgeObstacles: { MapZones.PlaceLabelObstacle } = {
		{ x = MAP_SIZE - 100, y = 18, width = 200, height = 36 },
	}
	for _, region in MapZones.visibleRegions() do
		renderRegionTile(region, open, badgeObstacles)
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

	for _, lm in Landmarks.list do
		if not hidden(lm.region, open) then
			local at = toCanvas(lm.position.X, lm.position.Z)
			local pin = Instance.new("Frame")
			pin.Name = "Landmark_" .. lm.id
			pin.AnchorPoint = Vector2.new(0.5, 0.5)
			pin.Position = UDim2.fromOffset(at.X, at.Y)
			pin.Size = UDim2.fromOffset(7, 7)
			pin.Rotation = 45
			pin.BackgroundColor3 = Color3.fromRGB(96, 200, 255)
			pin.BorderSizePixel = 0
			pin.ZIndex = 5
			pin.Parent = canvas
			local ls = Instance.new("UIStroke")
			ls.Color = UiKit.PALETTE.INK
			ls.Thickness = 1
			ls.Parent = pin
			table.insert(landmarkMarkers, pin)
		end
	end

	local items: { MapZones.PlaceLabelInput } = {}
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
	table.insert(items, {
		name = "?",
		x = blank.X,
		y = blank.Y,
		priority = 100,
		size = if MAP_SIZE >= 380 then 26 else 22,
		fixed = true,
	})
	local minGapX = if MAP_SIZE < 360 then 8 else 6
	local minGapY = if MAP_SIZE < 360 then 6 else 4
	local placedLabels = MapZones.layoutPlaceLabels(items, minGapX, minGapY, {
		canvasWidth = MAP_SIZE,
		canvasHeight = MAP_SIZE,
		defaultSize = TEXT_SIZE,
		obstacles = badgeObstacles,
		maxNudgeLines = if MAP_SIZE >= 420 then 2 else 1,
	})
	for _, placed in placedLabels do
		local lbl = label(
			placed.name,
			Vector2.new(placed.x, placed.y),
			placed.size,
			Color3.fromRGB(255, 255, 255),
			placed.width,
			placed.height
		)
		table.insert(landmarkMarkers, lbl)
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
do
	local dotStroke = Instance.new("UIStroke")
	dotStroke.Color = Color3.new(1, 1, 1)
	dotStroke.Thickness = 1.5
	dotStroke.Parent = dot
end

local title = Instance.new("TextLabel")
title.Name = "HeaderTitle"
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 2)
title.Size = UDim2.new(1, -142, 0, 14)
title.Font = Enum.Font.Gotham
title.TextSize = 10
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd
title.TextColor3 = Color3.fromRGB(200, 200, 200)
title.Text = if UserInputService.TouchEnabled
	then Strings.t("MAP_TITLE")
	else Strings.t("MAP_CLOSE_HINT")
title.ZIndex = 12
title.Parent = panel

local legendToggle = Instance.new("TextButton")
legendToggle.Name = "LegendToggle"
legendToggle.Size = UDim2.fromOffset(72, 44)
legendToggle.Position = UDim2.new(1, -124, 0, 4)
legendToggle.BackgroundColor3 = UiKit.PALETTE.ROW
legendToggle.TextColor3 = UiKit.PALETTE.TEXT
legendToggle.Font = UiKit.FONTS.BOLD
legendToggle.TextSize = 12
legendToggle.Text = "Legend"
legendToggle.ZIndex = 12
legendToggle.Parent = panel
Instance.new("UICorner", legendToggle).CornerRadius = UDim.new(0, 8)
local legendToggleStroke = Instance.new("UIStroke")
legendToggleStroke.Color = UiKit.PALETTE.GOLD
legendToggleStroke.Thickness = 1
legendToggleStroke.Transparency = 0.5
legendToggleStroke.Parent = legendToggle

-- Waypoint pin marker, tap-to-pin surface, readout pill, and 44 px clear button (G31).
local pinMarker = Instance.new("Frame")
pinMarker.Name = "WaypointPin"
pinMarker.AnchorPoint = Vector2.new(0.5, 0.5)
pinMarker.Size = UDim2.fromOffset(18, 18)
pinMarker.BackgroundColor3 = UiKit.PALETTE.GOLD
pinMarker.Visible = false
pinMarker.ZIndex = 11
pinMarker.Parent = canvas
Instance.new("UICorner", pinMarker).CornerRadius = UDim.new(1, 0)
local pinScale = Instance.new("UIScale")
pinScale.Parent = pinMarker
do
	local pStroke = Instance.new("UIStroke")
	pStroke.Color = UiKit.PALETTE.INK
	pStroke.Thickness = 2
	pStroke.Parent = pinMarker
	local pInner = Instance.new("TextLabel")
	pInner.BackgroundTransparency = 1
	pInner.Size = UDim2.fromScale(1, 1)
	pInner.Font = UiKit.FONTS.TITLE
	pInner.TextSize = 11
	pInner.TextColor3 = UiKit.PALETTE.INK
	pInner.Text = "P"
	pInner.ZIndex = 12
	pInner.Parent = pinMarker
end

-- G63: thin line from the player dot to the pin. A plain rotated Frame, no tween.
local routeLine = Instance.new("Frame")
routeLine.Name = "RouteLine"
routeLine.AnchorPoint = Vector2.new(0.5, 0.5)
routeLine.BackgroundColor3 = UiKit.PALETTE.GOLD
routeLine.BackgroundTransparency = 0.4
routeLine.BorderSizePixel = 0
routeLine.Visible = false
routeLine.ZIndex = 8
routeLine.Parent = canvas

-- G63: HiddenBarn ready marker ("B") with reduced-motion-safe pulse scale.
local barnMarker = Instance.new("Frame")
barnMarker.Name = "BarnMarker"
barnMarker.AnchorPoint = Vector2.new(0.5, 0.5)
barnMarker.Size = UDim2.fromOffset(18, 18)
barnMarker.BackgroundColor3 = Color3.fromRGB(255, 190, 50)
barnMarker.Visible = false
barnMarker.ZIndex = 8
barnMarker.Parent = canvas
Instance.new("UICorner", barnMarker).CornerRadius = UDim.new(1, 0)
local barnScale = Instance.new("UIScale")
barnScale.Name = "BarnScale"
barnScale.Parent = barnMarker
do
	local bStroke = Instance.new("UIStroke")
	bStroke.Color = UiKit.PALETTE.INK
	bStroke.Thickness = 2
	bStroke.Parent = barnMarker
	local bInner = Instance.new("TextLabel")
	bInner.BackgroundTransparency = 1
	bInner.Size = UDim2.fromScale(1, 1)
	bInner.Font = UiKit.FONTS.TITLE
	bInner.TextSize = UiKit.MIN_READABLE_TEXT
	bInner.TextColor3 = UiKit.PALETTE.INK
	bInner.Text = "B"
	bInner.ZIndex = 9
	bInner.Parent = barnMarker
end

local pinReadout = Instance.new("TextLabel")
pinReadout.Name = "PinReadout"
pinReadout.BackgroundColor3 = UiKit.PALETTE.INK
pinReadout.BackgroundTransparency = 0.2
pinReadout.Position = UDim2.fromOffset(12, 16)
pinReadout.Size = UDim2.new(1, -220, 0, 22)
pinReadout.Font = UiKit.FONTS.BOLD
pinReadout.TextSize = 11
pinReadout.TextXAlignment = Enum.TextXAlignment.Left
pinReadout.TextTruncate = Enum.TextTruncate.AtEnd
pinReadout.TextColor3 = UiKit.PALETTE.GOLD
pinReadout.Text = "Tap map to set pin"
pinReadout.ZIndex = 12
pinReadout.Parent = panel
Instance.new("UICorner", pinReadout).CornerRadius = UDim.new(0, 6)
do
	local pinReadoutPad = Instance.new("UIPadding")
	pinReadoutPad.PaddingLeft = UDim.new(0, 6)
	pinReadoutPad.PaddingRight = UDim.new(0, 6)
	pinReadoutPad.Parent = pinReadout
end

local clearPinBtn = Instance.new("TextButton")
clearPinBtn.Name = "ClearPin"
clearPinBtn.Size = UDim2.fromOffset(72, 44)
clearPinBtn.Position = UDim2.new(1, -200, 0, 4)
clearPinBtn.BackgroundColor3 = UiKit.PALETTE.ROW
clearPinBtn.TextColor3 = UiKit.PALETTE.TEXT
clearPinBtn.Font = UiKit.FONTS.BOLD
clearPinBtn.TextSize = 11
clearPinBtn.Text = "Clear Pin"
clearPinBtn.Visible = false
clearPinBtn.ZIndex = 12
clearPinBtn.Parent = panel
Instance.new("UICorner", clearPinBtn).CornerRadius = UDim.new(0, 8)

local pinSurface = Instance.new("TextButton")
pinSurface.Name = "PinTapSurface"
pinSurface.BackgroundTransparency = 1
pinSurface.Text = ""
pinSurface.AutoButtonColor = false
pinSurface.Size = UDim2.fromScale(1, 1)
pinSurface.ZIndex = 9
pinSurface.Parent = canvas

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

-- Responsive Map Legend & interactive pin filters (docked right on wide screens, collapsible overlay drawer on narrow phones).
local pinFilters: { [string]: boolean } = MapZones.getSessionFilters(player)

local MAX_WRECK_PINS = 30
local wreckDots: { Frame } = {}
for i = 1, MAX_WRECK_PINS do
	local wd = Instance.new("Frame")
	wd.Name = "WreckMarker_" .. i
	wd.AnchorPoint = Vector2.new(0.5, 0.5)
	wd.Size = UDim2.fromOffset(6, 6)
	wd.BackgroundColor3 = Color3.fromRGB(170, 170, 175)
	wd.BorderSizePixel = 0
	wd.Visible = false
	wd.ZIndex = 7
	wd.Parent = canvas
	Instance.new("UICorner", wd).CornerRadius = UDim.new(1, 0)
	local ws = Instance.new("UIStroke")
	ws.Color = UiKit.PALETTE.INK
	ws.Thickness = 1
	ws.Parent = wd
	wreckDots[i] = wd
end

local MAX_RESCUE_PINS = 8
local rescueMarkers: { Frame } = {}
for i = 1, MAX_RESCUE_PINS do
	local rm = Instance.new("Frame")
	rm.Name = "RescuePin_" .. i
	rm.AnchorPoint = Vector2.new(0.5, 0.5)
	rm.Size = UDim2.fromOffset(16, 16)
	rm.BackgroundColor3 = Color3.fromRGB(255, 165, 50)
	rm.BorderSizePixel = 0
	rm.Visible = false
	rm.ZIndex = 7
	rm.Parent = canvas
	Instance.new("UICorner", rm).CornerRadius = UDim.new(1, 0)
	local rs = Instance.new("UIStroke")
	rs.Color = UiKit.PALETTE.INK
	rs.Thickness = 1.5
	rs.Parent = rm
	local rInner = Instance.new("TextLabel")
	rInner.BackgroundTransparency = 1
	rInner.Size = UDim2.fromScale(1, 1)
	rInner.Font = UiKit.FONTS.TITLE
	rInner.TextSize = UiKit.MIN_READABLE_TEXT
	rInner.TextColor3 = UiKit.PALETTE.INK
	rInner.Text = "!"
	rInner.ZIndex = 8
	rInner.Parent = rm
	rescueMarkers[i] = rm
end

local legendFrame = Instance.new("Frame")
legendFrame.Name = "MapLegend"
legendFrame.BackgroundColor3 = UiKit.PALETTE.INK
legendFrame.BackgroundTransparency = 0.08
legendFrame.ZIndex = 11
legendFrame.Parent = panel
Instance.new("UICorner", legendFrame).CornerRadius = UDim.new(0, 8)
do
	local legStroke = Instance.new("UIStroke")
	legStroke.Color = UiKit.PALETTE.ROW
	legStroke.Thickness = 1.5
	legStroke.Parent = legendFrame
end

local legendHeader = Instance.new("TextLabel")
legendHeader.Name = "LegendTitle"
legendHeader.BackgroundTransparency = 1
legendHeader.Position = UDim2.fromOffset(10, 14)
legendHeader.Size = UDim2.new(1, -74, 0, 18)
legendHeader.Font = UiKit.FONTS.BOLD
legendHeader.TextSize = UiKit.MIN_READABLE_TEXT
legendHeader.TextColor3 = UiKit.PALETTE.GOLD
legendHeader.TextXAlignment = Enum.TextXAlignment.Left
legendHeader.TextTruncate = Enum.TextTruncate.AtEnd
legendHeader.Text = "MAP LEGEND"
legendHeader.ZIndex = 12
legendHeader.Parent = legendFrame

local resetFiltersBtn = Instance.new("TextButton")
resetFiltersBtn.Name = "ResetFilters"
resetFiltersBtn.AnchorPoint = Vector2.new(1, 0)
resetFiltersBtn.Position = UDim2.new(1, -6, 0, 2)
resetFiltersBtn.Size = UDim2.fromOffset(56, 44)
resetFiltersBtn.BackgroundColor3 = UiKit.PALETTE.ROW
resetFiltersBtn.TextColor3 = UiKit.PALETTE.MUTED
resetFiltersBtn.Font = UiKit.FONTS.BOLD
resetFiltersBtn.TextSize = UiKit.MIN_READABLE_TEXT
resetFiltersBtn.Text = "Reset"
resetFiltersBtn.ZIndex = 12
resetFiltersBtn.Parent = legendFrame
Instance.new("UICorner", resetFiltersBtn).CornerRadius = UDim.new(0, 8)
UiKit.wireFeedback(resetFiltersBtn, "click")

local legendScroll = Instance.new("ScrollingFrame")
legendScroll.Name = "LegendScroll"
legendScroll.Position = UDim2.fromOffset(8, 48)
legendScroll.Size = UDim2.new(1, -16, 1, -54)
legendScroll.BackgroundTransparency = 1
legendScroll.BorderSizePixel = 0
legendScroll.ScrollBarThickness = 6
legendScroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
legendScroll.ScrollBarImageColor3 = UiKit.PALETTE.MUTED
legendScroll.ClipsDescendants = true
legendScroll.Selectable = false
legendScroll.CanvasSize = UDim2.fromOffset(0, 0)
legendScroll.ZIndex = 12
legendScroll.Parent = legendFrame

local legendScrollLayout = Instance.new("UIListLayout")
legendScrollLayout.FillDirection = Enum.FillDirection.Vertical
legendScrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
legendScrollLayout.Padding = UDim.new(0, 6)
legendScrollLayout.Parent = legendScroll

local filterContainer = Instance.new("Frame")
filterContainer.Name = "PinFilters"
filterContainer.LayoutOrder = 1
filterContainer.BackgroundTransparency = 1
filterContainer.Size = UDim2.new(1, 0, 0, 236)
filterContainer.ZIndex = 12
filterContainer.Parent = legendScroll

local filterListLayout = Instance.new("UIListLayout")
filterListLayout.FillDirection = Enum.FillDirection.Vertical
filterListLayout.SortOrder = Enum.SortOrder.LayoutOrder
filterListLayout.Padding = UDim.new(0, 4)

local filterGridLayout = Instance.new("UIGridLayout")
filterGridLayout.CellSize = UDim2.new(0.5, -4, 0, 44)
filterGridLayout.CellPadding = UDim2.fromOffset(6, 4)
filterGridLayout.SortOrder = Enum.SortOrder.LayoutOrder

type FilterRowUi = {
	pinType: MapZones.PinType,
	button: TextButton,
	swatch: Frame,
	label: TextLabel,
	statePill: Frame,
	stateLabel: TextLabel,
	stroke: UIStroke,
}

local filterRows: { FilterRowUi } = {}

local keyHeader = Instance.new("TextLabel")
keyHeader.Name = "MapKeyTitle"
keyHeader.LayoutOrder = 2
keyHeader.BackgroundTransparency = 1
keyHeader.Size = UDim2.new(1, 0, 0, 16)
keyHeader.Font = UiKit.FONTS.BOLD
keyHeader.TextSize = UiKit.MIN_READABLE_TEXT
keyHeader.TextColor3 = UiKit.PALETTE.MUTED
keyHeader.TextXAlignment = Enum.TextXAlignment.Left
keyHeader.Text = "MAP KEY"
keyHeader.ZIndex = 12
keyHeader.Parent = legendScroll

local legendList = Instance.new("Frame")
legendList.Name = "LegendItems"
legendList.LayoutOrder = 3
legendList.BackgroundTransparency = 1
legendList.Size = UDim2.new(1, 0, 0, 186)
legendList.ZIndex = 12
legendList.Parent = legendScroll

local legendListLayout = Instance.new("UIListLayout")
legendListLayout.FillDirection = Enum.FillDirection.Vertical
legendListLayout.SortOrder = Enum.SortOrder.LayoutOrder
legendListLayout.Padding = UDim.new(0, 3)

local legendGridLayout = Instance.new("UIGridLayout")
legendGridLayout.CellSize = UDim2.new(0.5, -4, 0, 44)
legendGridLayout.CellPadding = UDim2.fromOffset(6, 4)
legendGridLayout.SortOrder = Enum.SortOrder.LayoutOrder

local function createLegendSwatch(parent: Frame, item: MapZones.LegendItem, zIndex: number)
	local box = Instance.new("Frame")
	box.Name = "Swatch"
	box.AnchorPoint = Vector2.new(0, 0.5)
	box.Position = UDim2.new(0, 4, 0.5, 0)
	box.Size = UDim2.fromOffset(22, 18)
	box.BackgroundColor3 = UiKit.PALETTE.CARD
	box.BorderSizePixel = 0
	box.ZIndex = zIndex
	box.Parent = parent
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)

	if item.assetId ~= "" then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = item.assetId
		img.ZIndex = zIndex + 1
		img.Parent = box
		return
	end

	if item.kind == "dot" then
		local c = Instance.new("Frame")
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Position = UDim2.fromScale(0.5, 0.5)
		c.Size = UDim2.fromOffset(10, 10)
		c.BackgroundColor3 = item.swatchColor
		c.ZIndex = zIndex + 1
		c.Parent = box
		Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
		local s = Instance.new("UIStroke")
		s.Color = Color3.new(1, 1, 1)
		s.Thickness = 1.2
		s.Parent = c
	elseif item.kind == "line" then
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromOffset(16, if item.key == "highway" then 5 else 3)
		bar.BackgroundColor3 = item.swatchColor
		bar.BorderSizePixel = 0
		bar.ZIndex = zIndex + 1
		bar.Parent = box
		Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 2)
	elseif item.kind == "zone" then
		box.BackgroundColor3 = Color3.fromRGB(92, 128, 76)
		local band = Instance.new("Frame")
		band.Size = UDim2.new(1, 0, 0, 4)
		band.BackgroundColor3 = item.swatchColor
		band.BorderSizePixel = 0
		band.ZIndex = zIndex + 1
		band.Parent = box
	elseif item.kind == "locked" then
		box.BackgroundColor3 = MapZones.LOCKED_OVERLAY.tintColor
		local s = Instance.new("UIStroke")
		s.Color = item.swatchColor
		s.Thickness = 1
		s.Parent = box
		local lock = createLockGlyph(box, 12, item.swatchColor, zIndex + 1)
		lock.AnchorPoint = Vector2.new(0.5, 0.5)
		lock.Position = UDim2.fromScale(0.5, 0.5)
	elseif item.kind == "badge" then
		local pill = Instance.new("Frame")
		pill.AnchorPoint = Vector2.new(0.5, 0.5)
		pill.Position = UDim2.fromScale(0.5, 0.5)
		pill.Size = UDim2.fromOffset(18, 12)
		pill.BackgroundColor3 = UiKit.PALETTE.INK
		pill.ZIndex = zIndex + 1
		pill.Parent = box
		Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 3)
		local s = Instance.new("UIStroke")
		s.Color = item.swatchColor
		s.Thickness = 1
		s.Parent = pill
		local txt = Instance.new("TextLabel")
		txt.BackgroundTransparency = 1
		txt.Size = UDim2.fromScale(1, 1)
		txt.Font = UiKit.FONTS.BOLD
		txt.TextSize = 7
		txt.TextColor3 = UiKit.PALETTE.TEXT
		txt.Text = item.iconTag
		txt.ZIndex = zIndex + 2
		txt.Parent = pill
	else
		local q = Instance.new("TextLabel")
		q.BackgroundTransparency = 1
		q.Size = UDim2.fromScale(1, 1)
		q.Font = UiKit.FONTS.TITLE
		q.TextSize = 13
		q.TextColor3 = item.swatchColor
		q.Text = "?"
		q.ZIndex = zIndex + 1
		q.Parent = box
	end
end

local legendRows: { Frame } = {}
for idx, item in MapZones.legendItems() do
	local row = Instance.new("Frame")
	row.Name = "Legend_" .. item.key
	row.LayoutOrder = idx
	row.Size = UDim2.new(1, 0, 0, 24)
	row.BackgroundColor3 = UiKit.PALETTE.CARD
	row.BackgroundTransparency = 0.25
	row.ZIndex = 12
	row.Parent = legendList
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 5)

	createLegendSwatch(row, item, 13)

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(30, 0)
	lbl.Size = UDim2.new(1, -34, 1, 0)
	lbl.Font = UiKit.FONTS.BODY
	lbl.TextSize = UiKit.MIN_READABLE_TEXT
	lbl.TextColor3 = UiKit.PALETTE.TEXT
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Text = item.label
	lbl.ZIndex = 13
	lbl.Parent = row

	table.insert(legendRows, row)
end

-- C152: last wreck story, read-only; hidden until one has been found.
local storyRow = Instance.new("TextLabel")
storyRow.Name = "Legend_LastStory"
storyRow.LayoutOrder = 4
storyRow.Size = UDim2.new(1, 0, 0, 48)
storyRow.BackgroundColor3 = UiKit.PALETTE.CARD
storyRow.BackgroundTransparency = 0.25
storyRow.Font = UiKit.FONTS.BODY
storyRow.TextSize = UiKit.MIN_READABLE_TEXT
storyRow.TextColor3 = UiKit.PALETTE.TEXT
storyRow.TextWrapped = true
storyRow.TextXAlignment = Enum.TextXAlignment.Left
storyRow.TextYAlignment = Enum.TextYAlignment.Top
storyRow.ZIndex = 12
storyRow.Visible = false
storyRow.Parent = legendScroll
Instance.new("UICorner", storyRow).CornerRadius = UDim.new(0, 5)
local function refreshStory()
	local text = MapZones.storyLine(player:GetAttribute("WreckStoryLast"))
	storyRow.Text = text
	storyRow.Visible = text ~= ""
end
refreshStory()
player:GetAttributeChangedSignal("WreckStoryLast"):Connect(refreshStory)

local legendOpen = initialViewport.X >= 540
local userToggledLegend = false
local refreshAfterResize: (() -> ())? = nil

local function resizeCanvasMarkers()
	local compact = MAP_SIZE < 340
	local pinPx = if compact then 16 else 18
	local rescuePx = if compact then 14 else 16
	local dotPx = if compact then 10 else 12
	pinMarker.Size = UDim2.fromOffset(pinPx, pinPx)
	barnMarker.Size = UDim2.fromOffset(pinPx, pinPx)
	dot.Size = UDim2.fromOffset(dotPx, dotPx)
	for _, rm in rescueMarkers do
		rm.Size = UDim2.fromOffset(rescuePx, rescuePx)
	end
end
resizeCanvasMarkers()

local function clampToCanvas(v: Vector2, halfPx: number): Vector2
	local pad = math.min(math.floor(MAP_SIZE * 0.25), halfPx + 2)
	return Vector2.new(
		math.clamp(v.X, pad, math.max(pad, MAP_SIZE - pad)),
		math.clamp(v.Y, pad, math.max(pad, MAP_SIZE - pad))
	)
end

local function layoutPanel()
	local cam = Workspace.CurrentCamera
	local viewport = if cam then cam.ViewportSize else initialViewport
	local nextMapSize = computeMapSize(viewport)
	local sizeChanged = nextMapSize ~= MAP_SIZE
	if sizeChanged then
		MAP_SIZE = nextMapSize
		TEXT_SIZE = computeTextSize(MAP_SIZE)
		scale = MAP_SIZE / math.max(worldWidth, worldDepth)
		canvas.Size = UDim2.fromOffset(MAP_SIZE, MAP_SIZE)
		resizeCanvasMarkers()
	end
	local wideMode = viewport.X >= 540
	if not userToggledLegend then
		legendOpen = wideMode
	end

	local dockedLegend = wideMode and legendOpen
	local baseW = MAP_SIZE + 24 + (if dockedLegend then LEGEND_WIDTH else 0)
	local baseH = MAP_SIZE + 24
	panel.Size = UDim2.fromOffset(baseW, baseH)

	local targetMapH = computeMapSize(viewport) + 24
	local maxPanelW = viewport.X * 0.94
	local scaleX = maxPanelW / math.max(1, baseW)
	local scaleY = targetMapH / math.max(1, baseH)
	panelScale.Scale = math.min(1, scaleX, scaleY)

	if viewport.Y < 500 or viewport.X < 1530 then
		panel.AnchorPoint = Vector2.new(0.5, 1)
		panel.Position = UDim2.new(0.5, 0, 1, -100)
	else
		panel.AnchorPoint = Vector2.new(0.5, 0.5)
		panel.Position = UDim2.fromScale(0.5, 0.5)
	end

	legendFrame.Visible = legendOpen
	legendToggleStroke.Transparency = if legendOpen then 0.1 else 0.6
	legendToggle.BackgroundColor3 = if legendOpen
		then UiKit.PALETTE.ROW_ACTIVE
		else UiKit.PALETTE.ROW

	local filterCount = #filterRows
	local legendCount = #legendRows
	local filterH: number
	local legendH: number

	if wideMode then
		filterGridLayout.Parent = nil
		filterListLayout.Parent = filterContainer
		legendGridLayout.Parent = nil
		legendListLayout.Parent = legendList

		legendFrame.AnchorPoint = Vector2.new(0, 0)
		legendFrame.Position = UDim2.fromOffset(MAP_SIZE + 20, 54)
		legendFrame.Size = UDim2.fromOffset(LEGEND_WIDTH - 12, math.max(158, MAP_SIZE - 42))

		for _, entry in filterRows do
			entry.button.Size = UDim2.new(1, 0, 0, 44)
		end
		filterH = filterCount * 44 + math.max(0, filterCount - 1) * 4

		local rowH = 24
		for _, row in legendRows do
			row.Size = UDim2.new(1, 0, 0, rowH)
		end
		legendH = legendCount * rowH + math.max(0, legendCount - 1) * 3
	else
		filterListLayout.Parent = nil
		filterGridLayout.Parent = filterContainer
		legendListLayout.Parent = nil
		legendGridLayout.Parent = legendList

		legendFrame.AnchorPoint = Vector2.new(0.5, 1)
		legendFrame.Position = UDim2.new(0.5, 0, 1, -16)
		legendFrame.Size = UDim2.fromOffset(MAP_SIZE - 16, math.max(156, MAP_SIZE - 54))

		local filterGridRows = math.ceil(filterCount / 2)
		filterH = filterGridRows * 44 + math.max(0, filterGridRows - 1) * 4
		local legendGridRows = math.ceil(legendCount / 2)
		legendH = legendGridRows * 44 + math.max(0, legendGridRows - 1) * 4
	end

	filterContainer.Size = UDim2.new(1, 0, 0, filterH)
	legendList.Size = UDim2.new(1, 0, 0, legendH)
	local storyH = if storyRow.Visible then storyRow.Size.Y.Offset + 6 else 0
	legendScroll.CanvasSize = UDim2.fromOffset(0, filterH + 6 + 16 + 6 + legendH + storyH + 6)
	if sizeChanged and built and refreshAfterResize then
		refreshAfterResize()
	end
end

player:GetAttributeChangedSignal("WreckStoryLast"):Connect(layoutPanel)

legendToggle.Activated:Connect(function()
	userToggledLegend = true
	legendOpen = not legendOpen
	layoutPanel()
end)

local function bindViewport()
	local sizeConn: RBXScriptConnection? = nil
	local function attach(cam: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if cam then
			sizeConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				layoutButton()
				layoutPanel()
			end)
		end
		layoutButton()
		layoutPanel()
	end
	attach(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		attach(Workspace.CurrentCamera)
	end)
end

UiKit.closeOnB(panel)
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if panel.Visible then 2 else 0
end)

local function updateRescuePins()
	if not MapZones.isPinVisible(pinFilters, "rescue") then
		for _, rm in rescueMarkers do
			rm.Visible = false
		end
		return
	end
	local positions = MapZones.rescuePositions(
		Workspace:FindFirstChild("Winching"),
		ReplicatedStorage:GetAttribute("WinchActive"),
		MAX_RESCUE_PINS
	)
	local rescueHalf = math.ceil(if MAP_SIZE < 340 then 7 else 8)
	for i = 1, MAX_RESCUE_PINS do
		local rm = rescueMarkers[i]
		local pos = positions[i]
		if pos then
			local at = clampToCanvas(toCanvas(pos.X, pos.Z), rescueHalf)
			rm.Position = UDim2.fromOffset(at.X, at.Y)
			rm.Visible = true
		else
			rm.Visible = false
		end
	end
end

local function updatePinVisuals()
	local pinHalf = math.ceil(if MAP_SIZE < 340 then 8 else 9)
	local barnReady = player:GetAttribute("BarnReady")
	local barnPos = MapZones.barnPinPosition(barnReady, Workspace:FindFirstChild("HiddenBarn"))
	if barnPos and (barnReady == true or MapZones.isPinVisible(pinFilters, "waypoint")) then
		local bAt = clampToCanvas(toCanvas(barnPos.X, barnPos.Z), pinHalf)
		barnMarker.Position = UDim2.fromOffset(bAt.X, bAt.Y)
		barnMarker.Visible = true
		barnScale.Scale = MapZones.pinPulseScale(os.clock(), isReducedMotion())
	else
		barnMarker.Visible = false
		barnScale.Scale = 1
	end

	updateRescuePins()

	local pinVal = player:GetAttribute("MapPinPos")
	if typeof(pinVal) ~= "Vector3" then
		pinMarker.Visible = false
		routeLine.Visible = false
		clearPinBtn.Visible = false
		pinReadout.Text = "Tap map to set pin"
		return
	end
	local pin = pinVal :: Vector3
	local cPos = clampToCanvas(toCanvas(pin.X, pin.Z), pinHalf)
	pinMarker.Position = UDim2.fromOffset(cPos.X, cPos.Y)
	local waypointVisible = MapZones.isPinVisible(pinFilters, "waypoint")
	pinMarker.Visible = waypointVisible
	clearPinBtn.Visible = true
	pinScale.Scale = MapZones.pinPulseScale(os.clock(), isReducedMotion())

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local pinNameAttr = player:GetAttribute("MapPinName")
	local pinLabel = if typeof(pinNameAttr) == "string" then pinNameAttr else nil
	local readoutText: string
	if root and root:IsA("BasePart") then
		readoutText =
			MapZones.formatPinDistance(root.Position.X, root.Position.Z, pin.X, pin.Z, pinLabel)
	else
		readoutText = if pinLabel then ("Pin: " .. pinLabel) else "Pin active"
	end
	pinReadout.Text = if waypointVisible then readoutText else (readoutText .. " (Hidden)")

	routeLine.Visible = false
	if waypointVisible and root and root:IsA("BasePart") then
		local from = toCanvas(root.Position.X, root.Position.Z)
		local geo = MapZones.routeLine(
			math.clamp(from.X, 0, MAP_SIZE),
			math.clamp(from.Y, 0, MAP_SIZE),
			math.clamp(cPos.X, 0, MAP_SIZE),
			math.clamp(cPos.Y, 0, MAP_SIZE)
		)
		if geo then
			routeLine.Position = UDim2.fromOffset(geo.x, geo.y)
			routeLine.Size = UDim2.fromOffset(geo.length, 2)
			routeLine.Rotation = geo.angle
			routeLine.Visible = true
		end
	end
end

local function wreckPositionOf(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position
	end
	if inst:IsA("Model") then
		local primary = inst.PrimaryPart
		if primary then
			return primary.Position
		end
		return inst:GetPivot().Position
	end
	return nil
end

local function updateWreckDots()
	local showWrecks = MapZones.isPinVisible(pinFilters, "wreck")
	if not showWrecks then
		for _, wd in wreckDots do
			wd.Visible = false
		end
		return
	end
	local open = Workspace:GetAttribute("FrontierOpen") == true
	local count = 0
	for _, inst in CollectionService:GetTagged("Salvage") do
		local kind = inst:GetAttribute("SalvageType")
		if typeof(kind) == "string" and string.find(kind, "Wreck", 1, true) then
			local pos = wreckPositionOf(inst)
			if pos then
				local r = Regions.at(pos.X, pos.Z)
				if not (r and hidden(r.id, open)) then
					count += 1
					if count > MAX_WRECK_PINS then
						break
					end
					local wd = wreckDots[count]
					local at = toCanvas(pos.X, pos.Z)
					local rare = inst:GetAttribute("Mutation") == "mut_RareWreck"
					wd.Position = UDim2.fromOffset(
						math.clamp(at.X, 0, MAP_SIZE),
						math.clamp(at.Y, 0, MAP_SIZE)
					)
					wd.Size = if rare then UDim2.fromOffset(8, 8) else UDim2.fromOffset(6, 6)
					wd.BackgroundColor3 = if rare
						then UiKit.PALETTE.GOLD
						else Color3.fromRGB(170, 170, 175)
					wd.Visible = true
				end
			end
		end
	end
	for i = count + 1, MAX_WRECK_PINS do
		wreckDots[i].Visible = false
	end
end

local function applyPinFilters()
	dot.Visible = MapZones.isPinVisible(pinFilters, "you")

	local showRegions = MapZones.isPinVisible(pinFilters, "region")
	for _, tile in regionTiles do
		tile.Visible = showRegions
	end

	local showLandmarks = MapZones.isPinVisible(pinFilters, "landmark")
	for _, marker in landmarkMarkers do
		marker.Visible = showLandmarks
	end

	updateWreckDots()
	updatePinVisuals()
end

local function updateFilterButtons()
	local anyOff = false
	for _, entry in filterRows do
		local on = MapZones.isPinVisible(pinFilters, entry.pinType.id)
		if not on then
			anyOff = true
		end
		entry.button.BackgroundColor3 = if on then UiKit.PALETTE.ROW_ACTIVE else UiKit.PALETTE.CARD
		entry.button.BackgroundTransparency = if on then 0.08 else 0.45
		entry.stroke.Color = if on then entry.pinType.swatchColor else UiKit.PALETTE.ROW
		entry.stroke.Transparency = if on then 0.2 else 0.45
		entry.swatch.BackgroundTransparency = if on then 0 else 0.6
		entry.label.TextColor3 = if on then UiKit.PALETTE.TEXT else UiKit.PALETTE.MUTED
		entry.statePill.BackgroundColor3 = if on then UiKit.PALETTE.GREEN else UiKit.PALETTE.TRACK
		entry.stateLabel.Text = if on then "ON" else "OFF"
		entry.stateLabel.TextColor3 = if on then UiKit.PALETTE.TEXT else UiKit.PALETTE.MUTED
	end
	resetFiltersBtn.BackgroundColor3 = if anyOff then UiKit.PALETTE.AMBER else UiKit.PALETTE.ROW
	resetFiltersBtn.TextColor3 = if anyOff then UiKit.PALETTE.TEXT else UiKit.PALETTE.MUTED
end

for idx, pinType in MapZones.PIN_TYPES do
	local btn = Instance.new("TextButton")
	btn.Name = "Filter_" .. pinType.id
	btn.LayoutOrder = idx
	btn.Size = UDim2.fromOffset(160, 44)
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = UiKit.PALETTE.ROW_ACTIVE
	btn.Text = ""
	btn.ZIndex = 13
	btn.Parent = filterContainer
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	UiKit.wireFeedback(btn, "toggle")

	local bStroke = Instance.new("UIStroke")
	bStroke.Color = pinType.swatchColor
	bStroke.Thickness = 1.2
	bStroke.Transparency = 0.2
	bStroke.Parent = btn

	local swatch = Instance.new("Frame")
	swatch.Name = "Swatch"
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = UDim2.new(0, 8, 0.5, 0)
	swatch.Size = UDim2.fromOffset(12, 12)
	swatch.BackgroundColor3 = pinType.swatchColor
	swatch.BorderSizePixel = 0
	swatch.ZIndex = 14
	swatch.Parent = btn
	Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)

	local lbl = Instance.new("TextLabel")
	lbl.Name = "PinLabel"
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(25, 0)
	lbl.Size = UDim2.new(1, -64, 1, 0)
	lbl.Font = UiKit.FONTS.BOLD
	lbl.TextSize = UiKit.MIN_READABLE_TEXT
	lbl.TextColor3 = UiKit.PALETTE.TEXT
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Text = pinType.label
	lbl.ZIndex = 14
	lbl.Parent = btn

	local statePill = Instance.new("Frame")
	statePill.Name = "StateBadge"
	statePill.AnchorPoint = Vector2.new(1, 0.5)
	statePill.Position = UDim2.new(1, -6, 0.5, 0)
	statePill.Size = UDim2.fromOffset(30, 20)
	statePill.BackgroundColor3 = UiKit.PALETTE.GREEN
	statePill.BorderSizePixel = 0
	statePill.ZIndex = 14
	statePill.Parent = btn
	Instance.new("UICorner", statePill).CornerRadius = UDim.new(0, 5)

	local stateLbl = Instance.new("TextLabel")
	stateLbl.BackgroundTransparency = 1
	stateLbl.Size = UDim2.fromScale(1, 1)
	stateLbl.Font = UiKit.FONTS.BOLD
	stateLbl.TextSize = UiKit.MIN_READABLE_TEXT
	stateLbl.TextColor3 = UiKit.PALETTE.TEXT
	stateLbl.Text = "ON"
	stateLbl.ZIndex = 15
	stateLbl.Parent = statePill

	local entry: FilterRowUi = {
		pinType = pinType,
		button = btn,
		swatch = swatch,
		label = lbl,
		statePill = statePill,
		stateLabel = stateLbl,
		stroke = bStroke,
	}
	table.insert(filterRows, entry)

	btn.Activated:Connect(function()
		pinFilters = MapZones.togglePinFilter(pinFilters, pinType.id, player)
		updateFilterButtons()
		applyPinFilters()
	end)
end

resetFiltersBtn.Activated:Connect(function()
	pinFilters = MapZones.resetPinFilters(player)
	updateFilterButtons()
	applyPinFilters()
end)

updateFilterButtons()
bindViewport()

pinSurface.Activated:Connect(function(inputObject: InputObject?)
	local pos = if inputObject and inputObject.Position
		then Vector2.new(inputObject.Position.X, inputObject.Position.Y)
		else UserInputService:GetMouseLocation()
	local absPos = canvas.AbsolutePosition
	local absSize = canvas.AbsoluteSize
	if absSize.X <= 1 or absSize.Y <= 1 then
		return
	end
	local rx = math.clamp((pos.X - absPos.X) / absSize.X, 0, 1)
	local ry = math.clamp((pos.Y - absPos.Y) / absSize.Y, 0, 1)
	local wx = MAP.minX + rx * (MAP_SIZE / scale)
	local wz = MAP.maxZ - ry * (MAP_SIZE / scale)
	local cx, cz = MapZones.clampToWorld(wx, wz)
	local r = Regions.at(cx, cz)
	local labelName = if r and not r.secret then r.name else "Waypoint"
	player:SetAttribute("MapPinPos", Vector3.new(cx, 0, cz))
	player:SetAttribute("MapPinName", labelName)
	updatePinVisuals()
end)

clearPinBtn.Activated:Connect(function()
	player:SetAttribute("MapPinPos", nil)
	player:SetAttribute("MapPinName", nil)
	updatePinVisuals()
end)

player:GetAttributeChangedSignal("MapPinPos"):Connect(updatePinVisuals)
player:GetAttributeChangedSignal("BarnReady"):Connect(updatePinVisuals)
ReplicatedStorage:GetAttributeChangedSignal("WinchActive"):Connect(updatePinVisuals)
player:GetAttributeChangedSignal(MapZones.FILTER_ATTR):Connect(function()
	pinFilters = MapZones.getSessionFilters(player)
	updateFilterButtons()
	if built then
		applyPinFilters()
	end
end)

local function updateDot()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local dotHalf = math.ceil(if MAP_SIZE < 340 then 5 else 6)
		local position = clampToCanvas(toCanvas(root.Position.X, root.Position.Z), dotHalf)
		dot.Position = UDim2.fromOffset(position.X, position.Y)
	end
	updateWreckDots()
	updatePinVisuals()
end

refreshAfterResize = function()
	build()
	applyPinFilters()
	updateDot()
end

local function toggle()
	panel.Visible = not panel.Visible
	if panel.Visible then
		pinFilters = MapZones.getSessionFilters(player)
		updateFilterButtons()
		if not built or builtOpen ~= (Workspace:GetAttribute("FrontierOpen") == true) then
			build()
		end
		applyPinFilters()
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
