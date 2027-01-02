--!strict
-- Minimap (docs/LAUNCH_SPECS.md L5 / G20): a round map in the top right corner, north-up, centred on you. Shows you
-- (an arrow that turns with the camera), your truck, the Scrap Dealer, your yard, the current goal (gold star, from
-- the GuideTarget attribute GuideService sets), wrecks within 300 studs (grey dots, at most 30), current zone colour
-- accent/badge, and a locked-frontier alert dot. Tap or click it to open the full map (MapScreen).
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local Minimap = require(config:WaitForChild("Minimap"))
local Regions = require(config:WaitForChild("Regions") :: ModuleScript) :: any
local client = script.Parent
local MapZones = require(client:WaitForChild("MapZones"))
local Motion = require(client:WaitForChild("Motion"))
local UiKit = require(client:WaitForChild("UiKit"))

local player = Players.LocalPlayer

local function isReducedMotion(): boolean
	return Motion.isReduced(player)
end
local playerGui = player:WaitForChild("PlayerGui")
local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function currentSize(): number
	local camera = Workspace.CurrentCamera
	if camera and camera.ViewportSize.Y < 500 then
		return 100
	end
	local narrow = camera ~= nil and camera.ViewportSize.X < 500
	return if isPhone or narrow then Minimap.SIZE_PHONE else Minimap.SIZE_PC
end

local SIZE = currentSize()
local initialClearance = MapZones.minimapClearance(SIZE)

local function wildColor(): Color3
	return if UiKit.isColorblindSafe()
		then Color3.fromRGB(110, 146, 178)
		else Color3.fromRGB(140, 156, 108)
end

local gui = Instance.new("ScreenGui")
gui.Name = "Minimap"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local ring = Instance.new("TextButton") -- a button so a tap opens the full map
ring.Name = "MinimapRing"
ring.Text = ""
ring.AutoButtonColor = false
ring.AnchorPoint = Vector2.new(1, 0)
ring.Position = UDim2.new(1, -14, 0, 14)
ring.Size = UDim2.fromOffset(SIZE, SIZE)
ring.BackgroundColor3 = UiKit.PALETTE.INK
ring.BackgroundTransparency = 0.15
ring.ClipsDescendants = true
ring.Parent = gui
UiKit.wireFeedback(ring, "click")
local roundAll = Instance.new("UICorner")
roundAll.CornerRadius = UDim.new(0.5, 0)
roundAll.Parent = ring
local edge = Instance.new("UIStroke")
edge.Color = UiKit.PALETTE.GOLD
edge.Thickness = 2
edge.Transparency = 0.2
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
edge.Parent = ring

local north = Instance.new("TextLabel")
north.AnchorPoint = Vector2.new(0.5, 0)
north.Position = UDim2.new(0.5, 0, 0, 2)
north.Size = UDim2.fromOffset(16, 14)
north.BackgroundTransparency = 1
north.Font = Enum.Font.GothamBold
north.TextSize = 12
north.TextColor3 = UiKit.PALETTE.GOLD
north.Text = "N"
north.ZIndex = 5
north.Parent = ring

-- Subtle current-zone badge tucked inside the bottom rim (ZIndex 5 stays behind markers).
local zoneBadge = Instance.new("Frame")
zoneBadge.Name = "ZoneBadge"
zoneBadge.AnchorPoint = Vector2.new(0.5, 1)
zoneBadge.Position = UDim2.new(0.5, 0, 1, -8)
zoneBadge.Size =
	UDim2.fromOffset(initialClearance.zoneBadge.width, initialClearance.zoneBadge.height)
zoneBadge.BackgroundColor3 = UiKit.PALETTE.INK
zoneBadge.BackgroundTransparency = 0.22
zoneBadge.ZIndex = 5
zoneBadge.Parent = ring
Instance.new("UICorner", zoneBadge).CornerRadius = UDim.new(1, 0)
local zoneStroke = Instance.new("UIStroke")
zoneStroke.Color = wildColor()
zoneStroke.Thickness = 1
zoneStroke.Transparency = 0.35
zoneStroke.Parent = zoneBadge

local zoneDot = Instance.new("Frame")
zoneDot.Name = "ZoneDot"
zoneDot.AnchorPoint = Vector2.new(0, 0.5)
zoneDot.Position = UDim2.new(0, 5, 0.5, 0)
zoneDot.Size = UDim2.fromOffset(6, 6)
zoneDot.BackgroundColor3 = wildColor()
zoneDot.BorderSizePixel = 0
zoneDot.ZIndex = 6
zoneDot.Parent = zoneBadge
Instance.new("UICorner", zoneDot).CornerRadius = UDim.new(1, 0)

local zoneLabel = Instance.new("TextLabel")
zoneLabel.Name = "ZoneLabel"
zoneLabel.BackgroundTransparency = 1
zoneLabel.Position = UDim2.fromOffset(13, 0)
zoneLabel.Size = UDim2.new(1, -16, 1, 0)
zoneLabel.Font = Enum.Font.GothamBold
zoneLabel.TextSize = 10
zoneLabel.TextColor3 = UiKit.PALETTE.TEXT
zoneLabel.TextXAlignment = Enum.TextXAlignment.Left
zoneLabel.TextTruncate = Enum.TextTruncate.AtEnd
zoneLabel.Text = if SIZE <= 105 then "Wild" else "Open Country"
zoneLabel.ZIndex = 6
zoneLabel.Parent = zoneBadge

-- Locked-frontier alert dot sitting on the top-left rim of the circular minimap.
local frontierDot = Instance.new("Frame")
frontierDot.Name = "FrontierAlertDot"
frontierDot.AnchorPoint = Vector2.new(0.5, 0.5)
frontierDot.Size = UDim2.fromOffset(14, 14)
frontierDot.BackgroundColor3 = MapZones.LOCKED_OVERLAY.borderColor
frontierDot.ZIndex = 10
frontierDot.Visible = false
frontierDot.Parent = gui
Instance.new("UICorner", frontierDot).CornerRadius = UDim.new(1, 0)
local fdStroke = Instance.new("UIStroke")
fdStroke.Color = UiKit.PALETTE.INK
fdStroke.Thickness = 1.5
fdStroke.Parent = frontierDot
local frontierBang = Instance.new("TextLabel")
frontierBang.BackgroundTransparency = 1
frontierBang.Size = UDim2.fromScale(1, 1)
frontierBang.Font = Enum.Font.GothamBlack
frontierBang.TextSize = 10
frontierBang.TextColor3 = UiKit.PALETTE.INK
frontierBang.Text = "!"
frontierBang.ZIndex = 11
frontierBang.Parent = frontierDot

local function positionFrontierDot()
	local clearance = MapZones.minimapClearance(SIZE)
	frontierDot.Position =
		UDim2.new(1, clearance.frontierDotOffset.x, 0, clearance.frontierDotOffset.y)
end
positionFrontierDot()

-- Waypoint pin distance readout badge docked cleanly beside the bottom-left edge of the minimap ring (G31).
local pinDistBadge = Instance.new("TextLabel")
pinDistBadge.Name = "PinDistanceBadge"
pinDistBadge.AnchorPoint = Vector2.new(1, 1)
pinDistBadge.BackgroundColor3 = UiKit.PALETTE.INK
pinDistBadge.BackgroundTransparency = 0.18
pinDistBadge.Font = Enum.Font.GothamBold
pinDistBadge.TextSize = 10
pinDistBadge.TextTruncate = Enum.TextTruncate.AtEnd
pinDistBadge.TextColor3 = UiKit.PALETTE.GOLD
pinDistBadge.Text = ""
pinDistBadge.Visible = false
pinDistBadge.ZIndex = 10
pinDistBadge.Parent = gui
Instance.new("UICorner", pinDistBadge).CornerRadius = UDim.new(0, 6)
local pinDistStroke = Instance.new("UIStroke")
pinDistStroke.Color = UiKit.PALETTE.GOLD
pinDistStroke.Thickness = 1
pinDistStroke.Transparency = 0.4
pinDistStroke.Parent = pinDistBadge
do
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 5)
	pad.PaddingRight = UDim.new(0, 5)
	pad.Parent = pinDistBadge
end

local function applyTextScale()
	local zonePx = math.clamp(UiKit.fontSize(10), 10, if SIZE <= 105 then 12 else 14)
	zoneLabel.TextSize = zonePx
	local pinPx = math.clamp(UiKit.fontSize(11), 11, 14)
	pinDistBadge.TextSize = pinPx
	local northPx = math.clamp(UiKit.fontSize(12), 11, 15)
	north.TextSize = northPx
	north.Size = UDim2.fromOffset(math.max(16, northPx + 4), math.max(14, northPx + 3))
	local clearance = MapZones.minimapClearance(SIZE)
	zoneBadge.Size = UDim2.fromOffset(
		clearance.zoneBadge.width,
		math.max(clearance.zoneBadge.height, zonePx + 4)
	)
	local extraW = math.max(0, pinPx - 11) * 4
	pinDistBadge.Size = UDim2.fromOffset(
		clearance.pinBadgeSize.width + extraW,
		math.max(clearance.pinBadgeSize.height, pinPx + 8)
	)
end

local function positionPinDistBadge()
	local clearance = MapZones.minimapClearance(SIZE)
	pinDistBadge.Position = UDim2.new(1, clearance.pinBadgeOffset.x, 0, clearance.pinBadgeOffset.y)
	applyTextScale()
end
positionPinDistBadge()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function marker(
	name: string,
	size: number,
	color: Color3,
	text: string?,
	z: number
): GuiObject
	local m: GuiObject
	if text then
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = color
		l.TextStrokeTransparency = 0.4
		l.Text = text
		m = l
	else
		local f = Instance.new("Frame")
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		m = f
	end
	m.Name = name
	m.AnchorPoint = Vector2.new(0.5, 0.5)
	m.Size = UDim2.fromOffset(size, size)
	m.ZIndex = z
	m.Visible = false
	m.Parent = ring
	return m
end

local scaledMarkers: { { icon: GuiObject, baseSize: number } } = {}

local function registerScaledMarker(icon: GuiObject, baseSize: number)
	table.insert(scaledMarkers, { icon = icon, baseSize = baseSize })
end

local function scaledMarkerPx(baseSize: number): number
	local s = MapZones.minimapClearance(SIZE).markerScale
	return math.max(10, math.floor(baseSize * s + 0.5))
end

local function applyMarkerScale()
	for _, entry in scaledMarkers do
		local px = scaledMarkerPx(entry.baseSize)
		entry.icon.Size = UDim2.fromOffset(px, px)
	end
end

local you = marker("You", 18, UiKit.PALETTE.TEXT, "^", 9)
you.Position = UDim2.fromScale(0.5, 0.5)
you.Visible = true
registerScaledMarker(you, 18)
local truckIcon = marker("Truck", 12, UiKit.PALETTE.INFO_TEXT, nil, 6)
registerScaledMarker(truckIcon, 12)
local dealerIcon = marker("Dealer", 16, UiKit.PALETTE.SUCCESS_TEXT, "$", 6)
registerScaledMarker(dealerIcon, 16)
local yardIcon = marker("Yard", 16, UiKit.PALETTE.TEXT, "Y", 6)
registerScaledMarker(yardIcon, 16)
local goalIcon = marker("Goal", 18, UiKit.PALETTE.GOLD, "*", 8)
registerScaledMarker(goalIcon, 18)
local barnIcon = marker("Barn", 16, UiKit.PALETTE.WARN_TEXT, "B", 7)
registerScaledMarker(barnIcon, 16)
local barnScale = Instance.new("UIScale")
barnScale.Name = "BarnScale"
barnScale.Parent = barnIcon
local dots: { GuiObject } = {}
for i = 1, Minimap.MAX_DOTS do
	dots[i] = marker("Wreck" .. i, 6, UiKit.PALETTE.MUTED, nil, 3)
end
local MAX_RESCUES = 8
local rescueIcons: { GuiObject } = {}
local rescueScales: { UIScale } = {}
for i = 1, MAX_RESCUES do
	local rIcon = marker("Rescue_" .. i, 13, UiKit.PALETTE.WARN_TEXT, "!", 7)
	rescueIcons[i] = rIcon
	registerScaledMarker(rIcon, 13)
	local rScale = Instance.new("UIScale")
	rScale.Name = "RescueScale"
	rScale.Parent = rIcon
	rescueScales[i] = rScale
end
local pinIcon = marker("WaypointPin", 13, UiKit.PALETTE.GOLD, "P", 7)
registerScaledMarker(pinIcon, 13)
local pinScale = Instance.new("UIScale")
pinScale.Name = "PinScale"
pinScale.Parent = pinIcon
applyMarkerScale()

local function put(icon: GuiObject, from: Vector3, at: Vector3?, avoidChrome: boolean?)
	if not at then
		icon.Visible = false
		return
	end
	local x, y = Minimap.place(at.X - from.X, at.Z - from.Z, SIZE)
	if avoidChrome then
		local markerRadius = math.max(5, icon.Size.X.Offset * 0.5)
		local clearance = MapZones.minimapClearance(SIZE, { showFrontierDot = frontierDot.Visible })
		x, y = MapZones.clampedMinimapOffset(x, y, SIZE, markerRadius, {
			showFrontierDot = frontierDot.Visible,
			zoneBadgeWidth = clearance.zoneBadge.width,
			zoneBadgeHeight = clearance.zoneBadge.height,
		})
	end
	icon.Position = UDim2.new(0.5, x, 0.5, y)
	icon.Visible = true
end

local function positionOf(inst: Instance?): Vector3?
	if inst and inst:IsA("Model") then
		return inst:GetPivot().Position
	elseif inst and inst:IsA("BasePart") then
		return inst.Position
	elseif inst and inst:IsA("Folder") then
		local part = inst:FindFirstChildWhichIsA("BasePart")
		if part then
			return part.Position
		end
	end
	return nil
end

local function ownTruck(): Model?
	for _, child in Workspace:GetChildren() do
		if
			child:IsA("Model")
			and child:GetAttribute("OwnerUserId") == player.UserId
			and child:GetAttribute("VehicleType") ~= nil
			and child:GetAttribute("VehicleType") ~= "UtilityTrailer"
		then
			return child
		end
	end
	return nil
end

-- A big panel open (shop, map, codex, settings...): any visible top-level frame covering much of the screen.
local function bigPanelOpen(): boolean
	local camera = Workspace.CurrentCamera
	if not camera then
		return false
	end
	local view = camera.ViewportSize
	for _, screen in playerGui:GetChildren() do
		if screen:IsA("ScreenGui") and screen.Enabled and screen ~= gui then
			for _, child in screen:GetChildren() do
				if child:IsA("Frame") and child.Visible then
					local s = child.AbsoluteSize
					if s.X >= view.X * 0.35 and s.Y >= view.Y * 0.35 then
						return true
					end
				end
			end
		end
	end
	return false
end

-- The Explored chip (HudDock puts it top right) moves under the map.
local function moveChip()
	for _, screen in playerGui:GetChildren() do
		local chip = screen:IsA("ScreenGui") and screen:FindFirstChild("ExploredLabel")
		if chip and chip:IsA("GuiObject") then
			local want = UDim2.new(1, -14, 0, 14 + SIZE + 6)
			if chip.Position ~= want then
				chip.Position = want
			end
		end
	end
end

local lastFrom: Vector3? = nil
local refreshMarkers: ((Vector3) -> ())? = nil

local function updateRingSize()
	local target = currentSize()
	if target ~= SIZE then
		SIZE = target
		local clearance = MapZones.minimapClearance(SIZE)
		ring.Size = UDim2.fromOffset(SIZE, SIZE)
		zoneBadge.Size = UDim2.fromOffset(clearance.zoneBadge.width, clearance.zoneBadge.height)
		applyTextScale()
		positionFrontierDot()
		positionPinDistBadge()
		applyMarkerScale()
		moveChip()
		if ring.Visible and lastFrom and refreshMarkers then
			refreshMarkers(lastFrom)
		end
	end
end

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateRingSize)
		end
		updateRingSize()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

local function updateZoneAccent(from: Vector3)
	local pal = UiKit.PALETTE
	local frontierOpen = Workspace:GetAttribute("FrontierOpen") == true
	local region = Regions.at(from.X, from.Z)
	local zone = if region and not region.secret then MapZones.get(region.id) else nil
	if zone then
		local locked = MapZones.isLocked(region.id, frontierOpen)
		local accent = if locked then MapZones.LOCKED_OVERLAY.borderColor else zone.bandColor
		edge.Color = accent
		zoneStroke.Color = accent
		zoneDot.BackgroundColor3 = accent
		zoneLabel.Text = if SIZE <= 105 then zone.shortTag else region.name
	else
		local wild = wildColor()
		edge.Color = pal.GOLD
		zoneStroke.Color = wild
		zoneDot.BackgroundColor3 = wild
		zoneLabel.Text = if SIZE <= 105 then "Wild" else "Open Country"
	end

	local hasLocked = MapZones.hasLockedFrontier(frontierOpen)
	frontierDot.Visible = ring.Visible and hasLocked
	if hasLocked then
		local inLocked = region ~= nil
			and not region.secret
			and MapZones.isLocked(region.id, frontierOpen)
		frontierDot.BackgroundColor3 = if inLocked
			then pal.WARN_TEXT
			else MapZones.LOCKED_OVERLAY.borderColor
	end
end

local function styleTextMarker(icon: GuiObject, color: Color3, strokeColor: Color3)
	if icon:IsA("TextLabel") then
		icon.TextColor3 = color
		icon.TextStrokeColor3 = strokeColor
		icon.TextStrokeTransparency = 0.2
		icon.TextTransparency = 0
	end
end

local function resetPulseScales()
	barnScale.Scale = 1
	pinScale.Scale = 1
	if barnIcon:IsA("TextLabel") then
		barnIcon.TextTransparency = 0
	end
	if pinIcon:IsA("TextLabel") then
		pinIcon.TextTransparency = 0
	end
	for i, rs in rescueScales do
		rs.Scale = 1
		local rIcon = rescueIcons[i]
		if rIcon:IsA("TextLabel") then
			rIcon.TextTransparency = 0
		end
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	ring.BackgroundColor3 = pal.INK
	north.TextColor3 = pal.GOLD
	zoneBadge.BackgroundColor3 = pal.INK
	zoneLabel.TextColor3 = pal.TEXT
	fdStroke.Color = pal.INK
	frontierBang.TextColor3 = pal.INK
	pinDistBadge.BackgroundColor3 = pal.INK
	pinDistBadge.TextColor3 = pal.GOLD
	pinDistStroke.Color = pal.GOLD
	styleTextMarker(you, pal.TEXT, pal.INK)
	truckIcon.BackgroundColor3 = pal.INFO_TEXT
	styleTextMarker(dealerIcon, pal.SUCCESS_TEXT, pal.INK)
	styleTextMarker(yardIcon, pal.TEXT, pal.INK)
	styleTextMarker(goalIcon, pal.GOLD, pal.INK)
	styleTextMarker(barnIcon, pal.WARN_TEXT, pal.INK)
	styleTextMarker(pinIcon, pal.GOLD, pal.INK)
	for _, icon in rescueIcons do
		styleTextMarker(icon, pal.WARN_TEXT, pal.INK)
	end
	for _, dIcon in dots do
		dIcon.BackgroundColor3 = pal.MUTED
	end
	if lastFrom then
		updateZoneAccent(lastFrom)
	else
		edge.Color = pal.GOLD
	end
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

ring.Activated:Connect(function()
	local map = playerGui:FindFirstChild("MapScreen")
	local toggle = map and map:FindFirstChild("ToggleMap")
	if toggle and toggle:IsA("BindableEvent") then
		toggle:Fire()
	end
end)

refreshMarkers = function(from: Vector3)
	updateZoneAccent(from)
	local reduced = isReducedMotion()
	local camera = Workspace.CurrentCamera
	if camera then
		local look = camera.CFrame.LookVector
		you.Rotation = Minimap.heading(look.X, look.Z)
	end
	put(truckIcon, from, positionOf(ownTruck()), true)
	local field = Workspace:FindFirstChild("WestfieldStarterField")
	put(dealerIcon, from, positionOf(field and field:FindFirstChild("LocalScrapDealer")), true)
	put(yardIcon, from, positionOf(Workspace:FindFirstChild("Yard_" .. player.UserId)), true)
	local goal = player:GetAttribute("GuideTarget")
	put(goalIcon, from, if typeof(goal) == "Vector3" then goal else nil, true)

	-- Hidden barn garage-key ping (C67): visible and pulsing while BarnReady == true and HiddenBarn exists.
	local barnPos = MapZones.barnPinPosition(
		player:GetAttribute("BarnReady"),
		Workspace:FindFirstChild("HiddenBarn")
	)
	put(barnIcon, from, barnPos, true)
	if barnPos then
		barnScale.Scale = MapZones.pinPulseScale(os.clock(), isReducedMotion())
	else
		barnScale.Scale = 1
	end

	-- Active winch rescue targets (G63): up to 8 stranded trucks in Workspace.Winching while WinchActive == true.
	local rescues = MapZones.rescuePositions(
		Workspace:FindFirstChild("Winching"),
		ReplicatedStorage:GetAttribute("WinchActive"),
		MAX_RESCUES
	)
	for i, icon in rescueIcons do
		put(icon, from, rescues[i], true)
		rescueScales[i].Scale = if rescues[i]
			then MapZones.pinPulseScale(os.clock(), reduced)
			else 1
	end

	-- Waypoint pin indicator (clamped clear of rim/ZoneBadge/FrontierAlertDot) + distance readout (G31).
	local pinAttr = player:GetAttribute("MapPinPos")
	if typeof(pinAttr) == "Vector3" then
		local pv = pinAttr :: Vector3
		put(pinIcon, from, pv, true)
		pinScale.Scale = MapZones.pinPulseScale(os.clock(), reduced)
		positionPinDistBadge()
		pinDistBadge.Text =
			string.format("%d m", MapZones.distanceMeters(pv.X - from.X, pv.Z - from.Z))
		pinDistBadge.Visible = true
	else
		pinIcon.Visible = false
		pinScale.Scale = 1
		pinDistBadge.Visible = false
	end
end

local function syncReducedMotion()
	if isReducedMotion() or not ring.Visible then
		resetPulseScales()
	elseif lastFrom and refreshMarkers then
		refreshMarkers(lastFrom)
	end
end

player:GetAttributeChangedSignal("Setting_reducedMotion"):Connect(syncReducedMotion)
pcall(function()
	(GuiService :: any):GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(syncReducedMotion)
end)
ring:GetPropertyChangedSignal("Visible"):Connect(function()
	if not ring.Visible then
		resetPulseScales()
	end
end)

local steps = 0
while true do
	task.wait(Minimap.STEP)
	steps += 1
	if steps % 5 == 0 then
		moveChip()
	end
	ring.Visible = not bigPanelOpen()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not ring.Visible or not root or not root:IsA("BasePart") then
		frontierDot.Visible = false
		pinDistBadge.Visible = false
		resetPulseScales()
		continue
	end
	local from = root.Position
	lastFrom = from
	if refreshMarkers then
		refreshMarkers(from)
	end
	-- Wrecks: tagged salvage whose type is a wreck, nearest 30 within range.
	local wrecks: { { p: Vector3, rare: boolean } } = {}
	for _, inst in CollectionService:GetTagged("Salvage") do
		local kind = inst:GetAttribute("SalvageType")
		if typeof(kind) == "string" and string.find(kind, "Wreck", 1, true) then
			local p = positionOf(inst)
			if p then
				table.insert(
					wrecks,
					{ p = p, rare = inst:GetAttribute("Mutation") == "mut_RareWreck" }
				)
			end
		end
	end
	local near = Minimap.nearest(wrecks, function(w)
		return Vector3.new(w.p.X - from.X, 0, w.p.Z - from.Z).Magnitude
	end)
	local goldColor = UiKit.PALETTE.GOLD
	local mutedColor = UiKit.PALETTE.MUTED
	for i, icon in dots do
		local w = near[i]
		put(icon, from, if w then w.p else nil)
		if w then
			icon.BackgroundColor3 = if w.rare then goldColor else mutedColor
			icon.Size = if w.rare then UDim2.fromOffset(9, 9) else UDim2.fromOffset(6, 6)
		end
	end
end
