-- Offline tests for MapZones metadata, frontier lock states, and 7-tile map legend (G20).
local load = newServer({}, nil)
local Regions = load("Regions")
local MapZones = load("MapZones")

-- 1. Coverage against all non-secret Regions.list entries (secret regions stay off the map).
local fullOk, missingId = MapZones.hasFullCoverage()
check(
	fullOk and missingId == nil,
	"MapZones covers every non-secret region: " .. tostring(missingId)
)

local visible = MapZones.visibleRegions()
local nonSecretCount = 0
for _, region in Regions.list do
	if region.secret then
		check(MapZones.get(region.id) == nil, "secret region excluded from MapZones: " .. region.id)
	else
		nonSecretCount += 1
		local meta = MapZones.get(region.id)
		check(meta ~= nil, "missing MapZones entry for " .. region.id)
		check(
			typeof(meta.shortTag) == "string" and #meta.shortTag > 0,
			region.id .. " has shortTag"
		)
		check(typeof(meta.iconTag) == "string" and #meta.iconTag > 0, region.id .. " has iconTag")
		check(
			meta.iconFile == ("assets/ui/map/region_" .. region.id .. ".png"),
			region.id .. " iconFile matches convention"
		)
		check(#meta.bandRgb == 3 and #meta.fillRgb == 3, region.id .. " has RGB triplets")
		for _, channel in meta.bandRgb do
			check(channel >= 0 and channel <= 255, region.id .. " bandRgb channel in 0..255")
		end
	end
end
check(#visible == nonSecretCount and nonSecretCount == 7, "exactly 7 non-secret visible regions")

-- 2. lockedOverlay & open state when FrontierOpen is false vs true.
for _, id in { "Westfield", "Ironworks", "PineRidge" } do
	local closedState = MapZones.regionState(id, false)
	local openState = MapZones.regionState(id, true)
	check(closedState.open and not closedState.lockedOverlay, id .. " open when FrontierOpen=false")
	check(openState.open and not openState.lockedOverlay, id .. " open when FrontierOpen=true")
end

-- CrusherQuarry is listed as Regions.OPEN.CrusherQuarry = true (opens when FrontierOpen=true).
local quarryClosed = MapZones.regionState("CrusherQuarry", false)
check(
	not quarryClosed.open and quarryClosed.lockedOverlay,
	"CrusherQuarry shows lockedOverlay when FrontierOpen=false"
)
local quarryOpen = MapZones.regionState("CrusherQuarry", true)
check(
	quarryOpen.open and not quarryOpen.lockedOverlay,
	"CrusherQuarry opens when FrontierOpen=true"
)

-- OldSmokey, Dustbowl, Bogwater stay closed under Regions.OPEN even when FrontierOpen=true.
for _, id in { "OldSmokey", "Dustbowl", "Bogwater" } do
	local sOff = MapZones.regionState(id, false)
	local sOn = MapZones.regionState(id, true)
	check(not sOff.open and sOff.lockedOverlay, id .. " lockedOverlay when FrontierOpen=false")
	check(not sOn.open and sOn.lockedOverlay, id .. " lockedOverlay when FrontierOpen=true")
end

check(MapZones.hasLockedFrontier(false), "hasLockedFrontier true when FrontierOpen=false")
check(MapZones.hasLockedFrontier(true), "hasLockedFrontier true while closed frontier areas exist")

-- 3. Locked overlay descriptor check.
check(
	MapZones.LOCKED_OVERLAY.assetFile == "assets/ui/map/zone_locked_overlay.png",
	"locked overlay file path"
)
check(
	MapZones.LOCKED_OVERLAY.badgeFile == "assets/ui/map/zone_lock_badge.png",
	"locked badge file path"
)
check(#MapZones.LOCKED_OVERLAY.label > 0, "locked overlay has label")

-- 4. 7-tile map legend checks.
local legend = MapZones.legendItems()
check(#legend == 7, "map legend has exactly 7 tiles")
local seenKeys: { [string]: boolean } = {}
for i, item in legend do
	check(typeof(item.key) == "string" and #item.key > 0, "legend[" .. i .. "] has key")
	check(not seenKeys[item.key], "duplicate legend key " .. item.key)
	seenKeys[item.key] = true
	check(typeof(item.label) == "string" and #item.label > 0, item.key .. " has label")
	check(
		item.assetFile == ("assets/ui/map/legend_" .. item.key .. ".png"),
		item.key .. " assetFile matches convention"
	)
	check(#item.swatchRgb == 3, item.key .. " has RGB swatch")
end

-- 5. Waypoint pin & distance readout helpers (G31)
check(MapZones.distanceMeters(0, 0) == 0, "0 studs == 0 m")
check(MapZones.distanceMeters(100, 0) == 28, "100 studs == 28 m")
check(
	MapZones.formatPinDistance(0, 0, 100, 0, "Westfield") == "Pin: Westfield - 28 m",
	"formatPinDistance includes pin label and distance"
)
check(
	MapZones.formatPinDistance(0, 0, 100, 0, nil) == "Pin: 28 m",
	"formatPinDistance handles nil pin label"
)
local cx, cz = MapZones.clampToWorld(999999, -999999)
check(
	cx <= Regions.MAP.maxX and cz >= Regions.MAP.minZ,
	"clampToWorld bounds coordinates inside MAP"
)
check(MapZones.pinPulseScale(1.25, true) == 1, "reducedMotion freezes pin pulse scale to 1")
check(MapZones.pinPulseScale(0.4, false) >= 0.9, "normal mode computes valid pin pulse scale")

-- 6. Canonical PIN_TYPES & pure pin filter helpers (G50)
local pinTypes = MapZones.PIN_TYPES
check(
	typeof(pinTypes) == "table" and #pinTypes == 6,
	"PIN_TYPES defines 6 canonical pin categories"
)
check(MapZones.pinTypes() == pinTypes, "pinTypes() returns PIN_TYPES")

local expectedPinIds: { [string]: boolean } = {
	you = true,
	region = true,
	wreck = true,
	landmark = true,
	waypoint = true,
	rescue = true,
}
local seenPinIds: { [string]: boolean } = {}
for i, pt in pinTypes do
	check(typeof(pt.id) == "string" and #pt.id > 0, "PIN_TYPES[" .. i .. "] has id")
	check(expectedPinIds[pt.id] == true, "unexpected PIN_TYPES id: " .. pt.id)
	check(not seenPinIds[pt.id], "duplicate PIN_TYPES id: " .. pt.id)
	seenPinIds[pt.id] = true
	check(typeof(pt.label) == "string" and #pt.label > 0, pt.id .. " has label")
	check(#pt.swatchRgb == 3, pt.id .. " has RGB swatch")
	for _, ch in pt.swatchRgb do
		check(ch >= 0 and ch <= 255, pt.id .. " swatchRgb channel in 0..255")
	end
	check(pt.swatchColor ~= nil, pt.id .. " has swatchColor")
end

local defaults = MapZones.defaultPinFilters()
for _, pt in pinTypes do
	check(defaults[pt.id] == true, "defaultPinFilters enables " .. pt.id)
	check(
		MapZones.isPinVisible(defaults, pt.id) == true,
		"isPinVisible true by default for " .. pt.id
	)
end

local toggled = MapZones.togglePinFilter(defaults, "wreck")
check(defaults.wreck == true, "togglePinFilter does not mutate input state table")
check(
	MapZones.isPinVisible(toggled, "wreck") == false
		and MapZones.isPinVisible(toggled, "you") == true,
	"togglePinFilter hides only toggled pin type"
)
local toggledBack = MapZones.togglePinFilter(toggled, "wreck")
check(MapZones.isPinVisible(toggledBack, "wreck") == true, "second toggle restores visibility")

local unknownToggled = MapZones.togglePinFilter(toggled, "nonexistent_pin")
check(
	unknownToggled.nonexistent_pin == nil
		and MapZones.isPinVisible(unknownToggled, "wreck") == false,
	"togglePinFilter ignores unknown pin ids cleanly"
)
check(MapZones.isPinVisible({}, "landmark") == true, "isPinVisible defaults missing keys to true")

-- 7. Session memory & player attribute persistence across simulated MapScreen reopen (G50)
MapZones.resetPinFilters(nil)
local nilSet = MapZones.setSessionFilter("landmark", false, nil)
check(
	nilSet.landmark == false and nilSet.region == true,
	"setSessionFilter works when player is nil"
)
local nilRead = MapZones.getSessionFilters(nil)
check(
	nilRead.landmark == false and nilRead.you == true,
	"getSessionFilters remembers nil-player session state"
)

local mockAttrs: { [string]: any } = {}
local mockPlayer = {
	GetAttribute = function(_self: any, key: string)
		return mockAttrs[key]
	end,
	SetAttribute = function(_self: any, key: string, val: any)
		mockAttrs[key] = val
	end,
}

local resetMock = MapZones.resetPinFilters(mockPlayer)
check(
	resetMock.landmark == true and typeof(mockAttrs[MapZones.FILTER_ATTR]) == "string",
	"resetPinFilters resets all pins and serializes Client_MapPinFilters attribute"
)

local afterToggle = MapZones.togglePinFilter(resetMock, "wreck", mockPlayer)
afterToggle = MapZones.togglePinFilter(afterToggle, "waypoint", mockPlayer)
check(
	not MapZones.isPinVisible(afterToggle, "wreck")
		and not MapZones.isPinVisible(afterToggle, "waypoint")
		and MapZones.isPinVisible(afterToggle, "region"),
	"togglePinFilter persists multiple toggled filters with player"
)

-- Simulate MapScreen close + reopen with a fresh module require while player attribute persists
local loadReopen = newServer({}, nil)
local MapZonesReopen = loadReopen("MapZones")
local restored = MapZonesReopen.getSessionFilters(mockPlayer)
check(
	restored.wreck == false
		and restored.waypoint == false
		and restored.you == true
		and restored.region == true
		and restored.landmark == true,
	"getSessionFilters restores persisted pin filters from player attribute on reopen"
)

local resetAgain = MapZonesReopen.resetPinFilters(mockPlayer)
check(
	resetAgain.wreck == true and resetAgain.waypoint == true,
	"resetPinFilters restores all pins to visible after reopen"
)

-- Partial player table without GetAttribute/SetAttribute falls back cleanly
local dummyPlayer = {}
local dummyAfter = MapZonesReopen.setSessionFilter("you", false, dummyPlayer)
check(
	dummyAfter.you == false and MapZonesReopen.getSessionFilters(dummyPlayer).you == false,
	"partial player object falls back cleanly to module session table"
)

-- 8. Static MapScreen.client.luau wiring checks (G50)
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

if type(CLIENT_SOURCES) == "table" then
	local mapSrc = CLIENT_SOURCES["MapScreen.client.luau"]
	check(typeof(mapSrc) == "string" and #mapSrc > 0, "MapScreen.client.luau source available")
	if mapSrc then
		for _, marker in
			{
				"MapZones.PIN_TYPES",
				"MapZones.getSessionFilters",
				"MapZones.togglePinFilter",
				"MapZones.resetPinFilters",
				"MapZones.isPinVisible",
				"MapZones.barnPinPosition",
				"MapZones.rescuePositions",
				'"BarnMarker"',
				'"RescuePin_"',
				'"Filter_"',
				'"ResetFilters"',
				'"ON"',
				'"OFF"',
				"UiKit.enforce",
				"UiKit.closeOnB",
				"UiKit.focusOnOpen",
			}
		do
			check(
				string.find(mapSrc, marker, 1, true) ~= nil,
				"MapScreen.client.luau wires " .. marker
			)
		end
		check(
			string.find(mapSrc, "TweenService", 1, true) == nil,
			"MapScreen.client.luau does not directly reference TweenService"
		)
	end
end

-- C152: legend story line
check(MapZones.storyLine("A dusty sedan") == "Last story: A dusty sedan", "story line")
check(MapZones.storyLine("") == "" and MapZones.storyLine(nil) == "", "no story hidden")

-- G63: route line geometry
do
	local l = MapZones.routeLine(0, 0, 30, 40) :: any
	check(l.x == 15 and l.y == 20 and l.length == 50, "route line centre and length")
	check(math.abs(l.angle - 53.13) < 0.01, "route line angle")
	check(MapZones.routeLine(5, 5, 5, 5) == nil, "same point has no line")
	local w = MapZones.routeLine(10, 0, 0, 0) :: any
	check(math.abs(w.angle - 180) < 0.01, "pointing west is 180 degrees")
end

-- G63: barnPinPosition and rescuePositions helpers
do
	local function makeFakeInst(
		className: string,
		name: string,
		opts: {
			pos: Vector3?,
			pivot: Vector3?,
			primaryPos: Vector3?,
			children: { any }?,
		}?
	): any
		local o = opts or {}
		local children = o.children or {}
		local primary = if o.primaryPos
			then {
				Name = "Primary",
				Position = o.primaryPos,
				IsA = function(_s: any, cls: string)
					return cls == "BasePart"
				end,
			}
			else nil
		return {
			Name = name,
			Position = o.pos,
			PrimaryPart = primary,
			IsA = function(_s: any, cls: string)
				return cls == className
			end,
			GetPivot = function()
				return { Position = o.pivot or o.pos or Vector3.zero }
			end,
			GetChildren = function()
				return children
			end,
			FindFirstChild = function(_s: any, target: string)
				for _, child in children do
					if child.Name == target then
						return child
					end
				end
				return nil
			end,
			FindFirstChildWhichIsA = function(_s: any, cls: string)
				for _, child in children do
					if child:IsA(cls) then
						return child
					end
				end
				return nil
			end,
		}
	end

	local part = makeFakeInst("BasePart", "BarnPart", { pos = Vector3.new(10, 2, 30) })
	check(MapZones.barnPinPosition(false, part) == nil, "barnPinPosition nil when BarnReady=false")
	check(MapZones.barnPinPosition(nil, part) == nil, "barnPinPosition nil when BarnReady=nil")
	check(MapZones.barnPinPosition(true, nil) == nil, "barnPinPosition nil when barn=nil")
	check(
		MapZones.barnPinPosition(true, part) == Vector3.new(10, 2, 30),
		"barnPinPosition resolves BasePart.Position"
	)

	local modelBarn = makeFakeInst("Model", "HiddenBarn", { pivot = Vector3.new(40, 0, -20) })
	check(
		MapZones.barnPinPosition(true, modelBarn) == Vector3.new(40, 0, -20),
		"barnPinPosition resolves Model:GetPivot().Position"
	)

	local garage = makeFakeInst("Model", "LockedGarage", { pivot = Vector3.new(100, 0, 200) })
	local chassis = makeFakeInst("Model", "ClassicChassis", { pivot = Vector3.new(110, 0, 210) })
	local folderWithGarage =
		makeFakeInst("Folder", "HiddenBarn", { children = { chassis, garage } })
	check(
		MapZones.barnPinPosition(true, folderWithGarage) == Vector3.new(100, 0, 200),
		"barnPinPosition prefers LockedGarage inside HiddenBarn"
	)

	local folderWithChassis = makeFakeInst("Folder", "HiddenBarn", { children = { chassis } })
	check(
		MapZones.barnPinPosition(true, folderWithChassis) == Vector3.new(110, 0, 210),
		"barnPinPosition falls back to ClassicChassis inside HiddenBarn"
	)

	local folderPart = makeFakeInst("BasePart", "Floor", { pos = Vector3.new(55, 1, 66) })
	local folderFallback = makeFakeInst("Folder", "HiddenBarn", { children = { folderPart } })
	check(
		MapZones.barnPinPosition(true, folderFallback) == Vector3.new(55, 1, 66),
		"barnPinPosition resolves Folder via BasePart child"
	)

	local strandedChildren: { any } = {
		makeFakeInst("BasePart", "Stranded_NotAModel", { pos = Vector3.new(1, 0, 1) }),
		makeFakeInst("Model", "TowTruck_1", { pivot = Vector3.new(2, 0, 2) }),
		makeFakeInst("Model", "Stranded_Alpha", {
			primaryPos = Vector3.new(120, 4, -80),
			pivot = Vector3.new(999, 0, 999),
		}),
		makeFakeInst("Model", "Stranded_Beta", { pivot = Vector3.new(-300, 5, 450) }),
	}
	for i = 3, 10 do
		table.insert(
			strandedChildren,
			makeFakeInst("Model", "Stranded_" .. i, { pivot = Vector3.new(i * 10, 0, i * 20) })
		)
	end
	local winching = makeFakeInst("Folder", "Winching", { children = strandedChildren })

	check(
		#MapZones.rescuePositions(winching, false, 8) == 0,
		"rescuePositions empty when WinchActive=false"
	)
	check(
		#MapZones.rescuePositions(winching, nil, 8) == 0,
		"rescuePositions empty when WinchActive=nil"
	)
	check(
		#MapZones.rescuePositions(nil, true, 8) == 0,
		"rescuePositions empty when Winching folder=nil"
	)

	local defaultRescues = MapZones.rescuePositions(winching, true, nil)
	check(#defaultRescues == 8, "rescuePositions caps at default maxCount 8")
	check(
		defaultRescues[1] == Vector3.new(120, 4, -80),
		"rescuePositions uses PrimaryPart.Position when present"
	)
	check(
		defaultRescues[2] == Vector3.new(-300, 5, 450),
		"rescuePositions falls back to GetPivot().Position without PrimaryPart"
	)

	local cappedRescues = MapZones.rescuePositions(winching, true, 3)
	check(#cappedRescues == 3, "rescuePositions honors explicit maxCount=3")
	check(#MapZones.rescuePositions(winching, true, 0) == 0, "rescuePositions handles maxCount=0")
end

-- G85: layoutPlaceLabels priority culling/nudging at compact 307 px (360x640) vs spacious 560 px (1920x1080)
do
	local function hasOverlap(placed: { any }, gx: number, gy: number): (boolean, string)
		for i = 1, #placed do
			for j = i + 1, #placed do
				local a, b = placed[i], placed[j]
				if
					math.abs(a.x - b.x) < (a.width + b.width) * 0.5 + gx
					and math.abs(a.y - b.y) < (a.height + b.height) * 0.5 + gy
				then
					return true, a.name .. " vs " .. b.name
				end
			end
		end
		return false, ""
	end

	local function hasNamed(placed: { any }, name: string): boolean
		for _, p in placed do
			if p.name == name then
				return true
			end
		end
		return false
	end

	local function insideCanvas(placed: { any }, w: number, h: number): boolean
		for _, p in placed do
			if p.x - p.width * 0.5 < -0.01 or p.x + p.width * 0.5 > w + 0.01 then
				return false
			end
			if p.y - p.height * 0.5 < -0.01 or p.y + p.height * 0.5 > h + 0.01 then
				return false
			end
		end
		return true
	end

	-- Priority ordering & tie-break determinism
	local stacked = MapZones.layoutPlaceLabels({
		{ name = "MinorSpot", x = 100, y = 100, priority = 2 },
		{ name = "MajorHub", x = 100, y = 100, priority = 10 },
	}, 6, 4, { canvasWidth = 307, canvasHeight = 307, defaultSize = 10, maxNudgeLines = 0 })
	check(
		#stacked == 1 and stacked[1].name == "MajorHub",
		"layoutPlaceLabels keeps higher-priority label when nudging is disabled"
	)

	local tied = MapZones.layoutPlaceLabels({
		{ name = "Alpha", x = 80, y = 80, priority = 5 },
		{ name = "Beta", x = 80, y = 80, priority = 5 },
	}, 6, 4, { canvasWidth = 307, canvasHeight = 307, defaultSize = 10, maxNudgeLines = 0 })
	check(
		#tied == 1 and tied[1].name == "Alpha",
		"layoutPlaceLabels breaks equal-priority ties deterministically"
	)

	local MAP = Regions.MAP
	local allPlaces = {
		{ name = "Westfield", x = 0, z = -170, priority = 10 },
		{ name = "Town Square", x = 170, z = 80, priority = 8 },
		{ name = "Speedway", x = 560, z = -310, priority = 6 },
		{ name = "Stunt Park", x = 860, z = -340, priority = 6 },
		{ name = "Salvage Junction", x = -120, z = 560, priority = 7 },
		{ name = "Wind Farm", x = 210, z = 1010, priority = 5 },
		{ name = "Fire Lookout", x = -1180, z = 1640, priority = 5 },
		{ name = "Ridge Sawmill", x = -640, z = 1110, priority = 5 },
		{ name = "Iron Crane", x = 1330, z = 1560, priority = 5 },
		{ name = "Crusher Quarry", x = 250, z = 700, priority = 6 },
		{ name = "Lake Rust", x = -260, z = 780, priority = 6 },
		{ name = "Ironworks", x = 900, z = 1300, priority = 9 },
		{ name = "Pine Ridge", x = -850, z = 1350, priority = 9 },
	}

	local function buildItems(mapSize: number, qSize: number)
		local sc = mapSize / math.max(MAP.maxX - MAP.minX, MAP.maxZ - MAP.minZ)
		local items: { any } = {}
		for _, p in allPlaces do
			table.insert(items, {
				name = p.name,
				x = (p.x - MAP.minX) * sc,
				y = (MAP.maxZ - p.z) * sc,
				priority = p.priority,
			})
		end
		table.insert(items, {
			name = "?",
			x = (1250 - MAP.minX) * sc,
			y = (MAP.maxZ + 250) * sc,
			priority = 100,
			size = qSize,
			fixed = true,
		})
		return items, sc
	end

	-- Compact phone canvas (360x640 -> MAP_SIZE = 307)
	local items307, scale307 = buildItems(307, 22)
	local wfCenterX = (0 - MAP.minX) * scale307
	local wfCenterY = (MAP.maxZ + 20) * scale307
	local obstacles307 = {
		{ x = 307 - 100, y = 18, width = 200, height = 36 },
		{ x = wfCenterX - 10, y = wfCenterY - 10, width = 30, height = 15 },
	}
	local placed307 = MapZones.layoutPlaceLabels(items307, 8, 6, {
		canvasWidth = 307,
		canvasHeight = 307,
		defaultSize = 10,
		obstacles = obstacles307,
		maxNudgeLines = 1,
	})
	local hit307, pair307 = hasOverlap(placed307, 8, 6)
	check(not hit307, "307 px phone layout has zero label overlaps: " .. pair307)
	check(insideCanvas(placed307, 307, 307), "307 px phone layout stays inside canvas")
	for _, p in placed307 do
		check(p.size >= 10, "307 px phone label >= 10 px: " .. p.name)
		for _, obs in obstacles307 do
			local obsHit = math.abs(p.x - obs.x) < (p.width + obs.width) * 0.5 + 4
				and math.abs(p.y - obs.y) < (p.height + obs.height) * 0.5 + 3
			if not (p.name == "?") then
				check(not obsHit, "307 px label avoids badge/header obstacle: " .. p.name)
			end
		end
	end
	for _, hub in { "?", "Westfield", "Ironworks", "Pine Ridge", "Town Square", "Salvage Junction" } do
		check(hasNamed(placed307, hub), "307 px phone layout preserves key hub label: " .. hub)
	end

	-- Spacious desktop canvas (1920x1080 -> MAP_SIZE = 560)
	local items560 = buildItems(560, 26)
	local placed560 = MapZones.layoutPlaceLabels(items560, 6, 4, {
		canvasWidth = 560,
		canvasHeight = 560,
		defaultSize = 13,
		maxNudgeLines = 2,
	})
	local hit560, pair560 = hasOverlap(placed560, 6, 4)
	check(not hit560, "560 px desktop layout has zero label overlaps: " .. pair560)
	check(insideCanvas(placed560, 560, 560), "560 px desktop layout stays inside canvas")
	check(
		#placed560 == #items560,
		"560 px desktop layout fits all " .. tostring(#items560) .. " open labels cleanly"
	)
	check(#placed307 <= #placed560, "compact 307 px layout culls or matches spacious 560 px count")
end

-- G85: MapScreen.client.luau static wiring checks for label de-overlap and >= 10 px legible labels
if type(CLIENT_SOURCES) == "table" then
	local mapSrc = CLIENT_SOURCES["MapScreen.client.luau"]
	if mapSrc then
		check(
			string.find(mapSrc, "MapZones.layoutPlaceLabels", 1, true) ~= nil,
			"MapScreen.client.luau wires MapZones.layoutPlaceLabels"
		)
		check(
			string.find(mapSrc, "math.clamp(math.floor(mapSize / 40), 10, 13)", 1, true) ~= nil,
			"MapScreen.client.luau enforces >= 10 px minimum map place label size"
		)
		check(
			string.find(mapSrc, "tag.TextSize = 10", 1, true) ~= nil
				and string.find(mapSrc, "lockText.TextSize = 10", 1, true) ~= nil,
			"MapScreen.client.luau enforces >= 10 px region and lock badge labels"
		)
		check(
			string.find(mapSrc, "refreshAfterResize", 1, true) ~= nil,
			"MapScreen.client.luau rebuilds layout cleanly when ViewportSize changes"
		)
	end
end

-- G153 + G157: Zone-fill contrast separation, unique patterns & >= 14 px map-label layout legibility
do
	local visibleG153 = MapZones.visibleRegions()
	local seenPatterns: { [string]: boolean } = {}
	for i = 1, #visibleG153 do
		local za = MapZones.get(visibleG153[i].id)
		check(za ~= nil, "G153 MapZones.get present for " .. visibleG153[i].id)
		check(
			typeof(za.pattern) == "string" and za.pattern ~= "" and not seenPatterns[za.pattern],
			"G157 unique non-color zone pattern for " .. za.id
		)
		seenPatterns[za.pattern] = true
		local spec = MapZones.patternSpec(za.pattern)
		check(spec.step >= 8 and spec.barHeight >= 1, "G157 patternSpec valid for " .. za.pattern)
		for j = i + 1, #visibleG153 do
			local zb = MapZones.get(visibleG153[j].id)
			local a, b = za.fillRgb, zb.fillRgb
			local fillDistSq = (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2
			local ba, bb = za.bandRgb, zb.bandRgb
			local bandDistSq = (ba[1] - bb[1]) ^ 2 + (ba[2] - bb[2]) ^ 2 + (ba[3] - bb[3]) ^ 2
			check(
				fillDistSq >= 25 * 25 and math.max(fillDistSq, bandDistSq) >= 40 * 40,
				string.format("G157 synced zone fill/band separation >= 25: %s vs %s", za.id, zb.id)
			)
		end
	end

	local mapBounds = Regions.MAP
	local sc = 560 / math.max(mapBounds.maxX - mapBounds.minX, mapBounds.maxZ - mapBounds.minZ)
	local largeItems = {
		{
			name = "Town Square",
			x = (0 - mapBounds.minX) * sc,
			y = (mapBounds.maxZ - 0) * sc,
			priority = 10,
		},
		{
			name = "Salvage Junction",
			x = (140 - mapBounds.minX) * sc,
			y = (mapBounds.maxZ - 600) * sc,
			priority = 8,
		},
		{
			name = "Westfield",
			x = (0 - mapBounds.minX) * sc,
			y = (mapBounds.maxZ - 200) * sc,
			priority = 9,
		},
		{
			name = "Ironworks",
			x = (900 - mapBounds.minX) * sc,
			y = (mapBounds.maxZ - 1300) * sc,
			priority = 9,
		},
		{
			name = "Pine Ridge",
			x = (-850 - mapBounds.minX) * sc,
			y = (mapBounds.maxZ - 1350) * sc,
			priority = 9,
		},
	}
	local placed14 = MapZones.layoutPlaceLabels(largeItems, 6, 4, {
		canvasWidth = 560,
		canvasHeight = 560,
		defaultSize = 14,
		maxNudgeLines = 2,
	})
	check(#placed14 == #largeItems, "G153: 560 px map keeps all key labels at >= 14 px")
	for _, p in placed14 do
		check(p.size >= 14, "G153: placed label >= 14 px: " .. p.name)
	end
end

-- G185: MapZones iconFile & legend asset parity with MapScreen contract
do
	local clientSources = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
		or _G.CLIENT_UI_SOURCES
		or CLIENT_UI_SOURCES
	local mapSrc = clientSources and clientSources["MapScreen.client.luau"] or ""
	check(#mapSrc > 0, "G185: MapScreen.client.luau loaded")
	for _, reg in MapZones.visibleRegions() do
		local meta = MapZones.get(reg.id)
		check(
			meta ~= nil and string.sub(meta.iconFile, 1, 14) == "assets/ui/map/",
			"G185: iconFile points to assets/ui/map/: " .. reg.id
		)
	end
	for _, leg in MapZones.LEGEND do
		check(
			string.sub(leg.assetFile, 1, 14) == "assets/ui/map/",
			"G185: legend assetFile points to assets/ui/map/: " .. leg.key
		)
	end
	check(string.find(mapSrc, "MapZones", 1, true) ~= nil, "G185: MapScreen consumes MapZones")
	check(
		string.find(mapSrc, "rowUi.swatchBox.BackgroundColor3 = pal.GREEN", 1, true) ~= nil
			and string.find(mapSrc, "legendScroll.CanvasPosition = Vector2.zero", 1, true)
				~= nil,
		"G214: MapScreen refreshes open-region legend swatch on Colorblind toggle and resets LegendScroll on open"
	)
	check(
		string.find(mapSrc, "ShopCardHelper.connectScrollIntoView(legendScroll, false, 6)", 1, true)
				~= nil
			and string.find(mapSrc, "TextWrapped = true", 1, true) ~= nil
			and string.find(mapSrc, "statePillW = math.max(32, statePx * 2 + 6)", 1, true)
				~= nil,
		"G225: MapScreen connects legendScroll scroll-into-view and scales Filter_* wrap/statePill metrics at 1.4x"
	)
end

-- G225: Verify 360x640 1.4x Filter_* grid scroll-into-view offset brings lower filter rows into view
do
	local ShopCardHelperUi = load("ShopCardHelper")
	local mapWinH = 220 -- LegendScroll window inside compact 360x640 MapPanel
	local rowH14 = math.max(44, 16 * 2 + 16) -- 48 px at 1.4x on 360x640
	local lastFilterTop = 2 * (rowH14 + 4) -- 3rd 2-column row
	local nextY = ShopCardHelperUi.scrollIntoViewOffset(0, mapWinH, lastFilterTop, rowH14, 6)
	check(
		nextY == 0,
		"G225: initial 360x640 1.4x Filter_* rows fit cleanly within LegendScroll window"
	)
	local shortWinH = 120
	local scrolledY = ShopCardHelperUi.scrollIntoViewOffset(0, shortWinH, lastFilterTop, rowH14, 6)
	check(
		scrolledY > 0 and scrolledY + shortWinH >= lastFilterTop + rowH14 + 6,
		"G225: ShopCardHelper.scrollIntoViewOffset reveals focused Filter_* row when LegendScroll window is short"
	)
end

-- G230: MapZones live palette refresh & swatchContrast helper
do
	local UiKitZones = load("UiKit")
	UiKitZones.setColorblindSafe(true)
	check(
		MapZones.LOCKED_OVERLAY.tintColor == UiKitZones.COLORBLIND_PALETTE.INK
			and MapZones.swatchContrast(
				UiKitZones.COLORBLIND_PALETTE.GOLD,
				UiKitZones.COLORBLIND_PALETTE.INK
			) >= 3.0
			and UiKitZones.contrastRatioRgb(
					MapZones.LOCKED_OVERLAY.borderRgb,
					UiKitZones.COLORBLIND_RGB.INK
				)
				>= 3.0,
		"G230: MapZones syncs LOCKED_OVERLAY tint to Colorblind INK and verifies >= 3.0 chrome contrast"
	)
	UiKitZones.setColorblindSafe(false)
end
