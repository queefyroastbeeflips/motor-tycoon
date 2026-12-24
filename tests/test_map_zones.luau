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
