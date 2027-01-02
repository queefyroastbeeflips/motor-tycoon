--!strict
-- MapZones (G20): pure metadata and atlas definitions for MapScreen and Minimap.
-- Maps every non-secret region in Config/Regions to its UI accent band color, zone icon tag,
-- asset file path (ready for Creator Hub upload), locked-frontier state, and 7-tile map legend.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Regions") :: ModuleScript
) :: any
local UiKit = require(script.Parent:WaitForChild("UiKit"))

export type ZoneMeta = {
	id: string,
	name: string,
	shortTag: string,
	iconTag: string,
	iconFile: string,
	assetId: string,
	bandRgb: { number },
	bandColor: Color3,
	fillRgb: { number },
	fillColor: Color3,
	pattern: string,
	surface: string?,
}

export type ZoneState = {
	id: string,
	zone: ZoneMeta?,
	open: boolean,
	lockedOverlay: boolean,
}

export type LegendItem = {
	key: string,
	label: string,
	shortLabel: string,
	iconTag: string,
	kind: string,
	assetFile: string,
	assetId: string,
	swatchRgb: { number },
	swatchColor: Color3,
}

export type PinType = {
	id: string,
	label: string,
	shortLabel: string,
	swatchRgb: { number },
	swatchColor: Color3,
}

export type PlaceLabelInput = {
	name: string,
	x: number,
	y: number,
	priority: number?,
	size: number?,
	width: number?,
	height: number?,
	fixed: boolean?,
}

export type PlaceLabelObstacle = {
	x: number,
	y: number,
	width: number,
	height: number,
}

export type PlaceLabelLayoutOpts = {
	canvasWidth: number?,
	canvasHeight: number?,
	defaultSize: number?,
	obstacles: { PlaceLabelObstacle }?,
	maxNudgeLines: number?,
}

export type PlacedPlaceLabel = {
	name: string,
	x: number,
	y: number,
	width: number,
	height: number,
	size: number,
	priority: number,
}

export type MinimapClearanceOpts = {
	showFrontierDot: boolean?,
	zoneBadgeWidth: number?,
	zoneBadgeHeight: number?,
	padding: number?,
}

local MapZones = {}

-- Intentional cartographic map-data colors (synced with tools/art/make_map_art.py); UI-aligned tokens refresh via applyPalette().
local function rgb(r: number, g: number, b: number): ({ number }, Color3)
	return { r, g, b }, Color3.fromRGB(r, g, b)
end

local function makeZone(
	id: string,
	name: string,
	shortTag: string,
	bandR: number,
	bandG: number,
	bandB: number,
	fillR: number,
	fillG: number,
	fillB: number,
	pattern: string,
	surface: string?
): ZoneMeta
	local bandRgb, bandColor = rgb(bandR, bandG, bandB)
	local fillRgb, fillColor = rgb(fillR, fillG, fillB)
	return {
		id = id,
		name = name,
		shortTag = shortTag,
		iconTag = shortTag,
		iconFile = "assets/ui/map/region_" .. id .. ".png",
		assetId = "",
		bandRgb = bandRgb,
		bandColor = bandColor,
		fillRgb = fillRgb,
		fillColor = fillColor,
		pattern = pattern,
		surface = surface,
	}
end

-- Synced with tools/art/make_map_art.py colorblind-safe fills, bands & non-color interior patterns (G153/G157).
MapZones.ZONES = {
	Westfield = makeZone("Westfield", "Westfield", "WF", 82, 138, 224, 96, 136, 72, "fields", nil),
	Ironworks = makeZone(
		"Ironworks",
		"Ironworks District",
		"IW",
		238,
		132,
		42,
		68,
		82,
		102,
		"rivets",
		nil
	),
	PineRidge = makeZone(
		"PineRidge",
		"Pine Ridge",
		"PR",
		74,
		182,
		118,
		36,
		82,
		76,
		"chevrons",
		nil
	),
	CrusherQuarry = makeZone(
		"CrusherQuarry",
		"Crusher Quarry",
		"CQ",
		244,
		194,
		52,
		126,
		122,
		114,
		"terraces",
		"Rock"
	),
	OldSmokey = makeZone(
		"OldSmokey",
		"Old Smokey",
		"OS",
		255,
		116,
		46,
		38,
		36,
		44,
		"basalt",
		"Rock"
	),
	Dustbowl = makeZone(
		"Dustbowl",
		"The Dustbowl",
		"DB",
		216,
		126,
		58,
		202,
		174,
		118,
		"dunes",
		"Sand"
	),
	Bogwater = makeZone("Bogwater", "Bogwater", "BW", 162, 224, 84, 50, 58, 44, "marsh", "Mud"),
} :: { [string]: ZoneMeta }

local lockTintRgb, lockTintColor = rgb(24, 28, 36)
local lockBorderRgb, lockBorderColor = rgb(242, 168, 52)

MapZones.LOCKED_OVERLAY = {
	assetFile = "assets/ui/map/zone_locked_overlay.png",
	badgeFile = "assets/ui/map/zone_lock_badge.png",
	assetId = "",
	badgeAssetId = "",
	tintRgb = lockTintRgb,
	tintColor = lockTintColor,
	borderRgb = lockBorderRgb,
	borderColor = lockBorderColor,
	label = "LOCKED",
	caption = "Frontier Locked",
}

local function makeLegend(
	key: string,
	label: string,
	shortLabel: string,
	iconTag: string,
	kind: string,
	r: number,
	g: number,
	b: number
): LegendItem
	local swatchRgb, swatchColor = rgb(r, g, b)
	return {
		key = key,
		label = label,
		shortLabel = shortLabel,
		iconTag = iconTag,
		kind = kind,
		assetFile = "assets/ui/map/legend_" .. key .. ".png",
		assetId = "",
		swatchRgb = swatchRgb,
		swatchColor = swatchColor,
	}
end

MapZones.LEGEND = {
	makeLegend("you", "You", "You", "@", "dot", 255, 80, 60),
	makeLegend("highway", "Highway", "Hwy", "=", "line", 60, 62, 68),
	makeLegend("dirt_road", "Dirt Road", "Dirt", "~", "line", 150, 118, 80),
	makeLegend("open_zone", "Open Region", "Open", "OK", "zone", 82, 138, 224),
	makeLegend("locked_zone", "Locked Frontier", "Locked", "LK", "locked", 215, 145, 45),
	makeLegend("region_hub", "Region Badge", "Zone", "WF", "badge", 235, 186, 48),
	makeLegend("mystery", "Uncharted (?)", "?", "?", "mystery", 255, 205, 60),
} :: { LegendItem }

-- Canonical pin categories & session-persistent map filter state (G50)
MapZones.FILTER_ATTR = "Client_MapPinFilters"

local function makePinType(
	id: string,
	label: string,
	shortLabel: string,
	r: number,
	g: number,
	b: number
): PinType
	local swatchRgb, swatchColor = rgb(r, g, b)
	return {
		id = id,
		label = label,
		shortLabel = shortLabel,
		swatchRgb = swatchRgb,
		swatchColor = swatchColor,
	}
end

MapZones.PIN_TYPES = {
	makePinType("you", "You", "You", 255, 80, 60),
	makePinType("region", "Regions", "Reg", 82, 138, 224),
	makePinType("wreck", "Wrecks", "Wrk", 170, 170, 175),
	makePinType("landmark", "Landmarks", "Lmk", 96, 200, 255),
	makePinType("waypoint", "Waypoint", "Pin", 255, 205, 60),
	makePinType("rescue", "Rescues", "Rescue", 255, 165, 50),
} :: { PinType }

local validPinTypes: { [string]: boolean } = {}
for _, pinType in MapZones.PIN_TYPES do
	validPinTypes[pinType.id] = true
end

local function applyPalette()
	local pal = UiKit.PALETTE
	MapZones.LOCKED_OVERLAY.tintColor = pal.INK
	for _, item in MapZones.LEGEND do
		if item.key == "mystery" then
			item.swatchColor = pal.GOLD
		end
	end
	for _, pinType in MapZones.PIN_TYPES do
		if pinType.id == "waypoint" then
			pinType.swatchColor = pal.GOLD
		end
	end
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

-- Computes WCAG contrast ratio for a map swatch against a live UI surface (defaults to UiKit.PALETTE.CARD).
function MapZones.swatchContrast(swatch: Color3, surface: Color3?): number
	return UiKit.contrastRatioColor3(swatch, surface or UiKit.PALETTE.CARD)
end

local sessionFilters: { [string]: boolean }? = nil

function MapZones.pinTypes(): { PinType }
	export type PatternSpec = {
		rotation: number,
		step: number,
		barWidth: number,
		barHeight: number,
		badgeRotation: number,
		badgeRadius: number,
		badgeWidth: number,
		badgeHeight: number,
	}

	local PATTERN_SPECS: { [string]: PatternSpec } = {
		fields = {
			rotation = 0,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 1,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		rivets = {
			rotation = 90,
			step = 16,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		chevrons = {
			rotation = -30,
			step = 15,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 45,
			badgeRadius = 0,
			badgeWidth = 5,
			badgeHeight = 5,
		},
		terraces = {
			rotation = 0,
			step = 11,
			barWidth = 0,
			barHeight = 3,
			badgeRotation = 0,
			badgeRadius = 0,
			badgeWidth = 7,
			badgeHeight = 4,
		},
		basalt = {
			rotation = 55,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 45,
			badgeRadius = 1,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		dunes = {
			rotation = 14,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0.5,
			badgeWidth = 7,
			badgeHeight = 5,
		},
		marsh = {
			rotation = -14,
			step = 12,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0.5,
			badgeWidth = 6,
			badgeHeight = 6,
		},
	}

	-- Returns deterministic non-color pattern and badge shape parameters for colorblind zone distinction (G157).
	function MapZones.patternSpec(pattern: string?): PatternSpec
		local spec = if pattern then PATTERN_SPECS[pattern] else nil
		return spec or PATTERN_SPECS.fields
	end

	return MapZones.PIN_TYPES
end

function MapZones.defaultPinFilters(): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, pinType in MapZones.PIN_TYPES do
		out[pinType.id] = true
	end
	return out
end

local function copyFilters(src: { [string]: boolean }?): { [string]: boolean }
	local out = MapZones.defaultPinFilters()
	if typeof(src) == "table" then
		for _, pinType in MapZones.PIN_TYPES do
			local val = src[pinType.id]
			if typeof(val) == "boolean" then
				out[pinType.id] = val
			end
		end
	end
	return out
end

local function serializeFilters(state: { [string]: boolean }): string
	local parts: { string } = {}
	for _, pinType in MapZones.PIN_TYPES do
		local on = state[pinType.id] ~= false
		table.insert(parts, pinType.id .. "=" .. (if on then "1" else "0"))
	end
	return table.concat(parts, ",")
end

local function deserializeFilters(raw: unknown): { [string]: boolean }?
	if typeof(raw) ~= "string" or raw == "" then
		return nil
	end
	local out = MapZones.defaultPinFilters()
	local matched = false
	for key, val in string.gmatch(raw :: string, "([%w_]+)=([%w]+)") do
		if typeof(key) == "string" and typeof(val) == "string" and validPinTypes[key] then
			matched = true
			local lower = string.lower(val)
			out[key] = lower ~= "0" and lower ~= "false"
		end
	end
	if not matched then
		return nil
	end
	return out
end

local function readPlayerFilterAttr(player: any?): string?
	if player == nil or typeof(player.GetAttribute) ~= "function" then
		return nil
	end
	local ok, val = pcall(function()
		return player:GetAttribute(MapZones.FILTER_ATTR)
	end)
	if ok and typeof(val) == "string" then
		return val
	end
	return nil
end

local function writePlayerFilterAttr(player: any?, state: { [string]: boolean })
	if player == nil or typeof(player.SetAttribute) ~= "function" then
		return
	end
	local encoded = serializeFilters(state)
	pcall(function()
		player:SetAttribute(MapZones.FILTER_ATTR, encoded)
	end)
end

function MapZones.getSessionFilters(player: any?): { [string]: boolean }
	local parsed = deserializeFilters(readPlayerFilterAttr(player))
	if parsed then
		sessionFilters = parsed
		return copyFilters(parsed)
	end
	if sessionFilters == nil then
		sessionFilters = MapZones.defaultPinFilters()
	end
	return copyFilters(sessionFilters)
end

function MapZones.setSessionFilter(
	pinType: string,
	enabled: boolean,
	player: any?
): { [string]: boolean }
	local nextState = MapZones.getSessionFilters(player)
	if validPinTypes[pinType] then
		nextState[pinType] = enabled == true
	end
	sessionFilters = copyFilters(nextState)
	writePlayerFilterAttr(player, nextState)
	return copyFilters(nextState)
end

function MapZones.togglePinFilter(
	state: { [string]: boolean },
	pinType: string,
	player: any?
): { [string]: boolean }
	local nextState = if typeof(state) == "table"
		then copyFilters(state)
		else MapZones.getSessionFilters(player)
	if validPinTypes[pinType] then
		nextState[pinType] = not MapZones.isPinVisible(nextState, pinType)
	end
	sessionFilters = copyFilters(nextState)
	writePlayerFilterAttr(player, nextState)
	return copyFilters(nextState)
end

function MapZones.resetPinFilters(player: any?): { [string]: boolean }
	local defaults = MapZones.defaultPinFilters()
	sessionFilters = copyFilters(defaults)
	writePlayerFilterAttr(player, defaults)
	return copyFilters(defaults)
end

function MapZones.isPinVisible(state: { [string]: boolean }, pinType: string): boolean
	if typeof(state) ~= "table" then
		return true
	end
	return state[pinType] ~= false
end

function MapZones.get(id: string): ZoneMeta?
	export type PatternSpec = {
		rotation: number,
		step: number,
		barWidth: number,
		barHeight: number,
		badgeRotation: number,
		badgeRadius: number,
		badgeWidth: number,
		badgeHeight: number,
	}

	local PATTERN_SPECS: { [string]: PatternSpec } = {
		fields = {
			rotation = 0,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 1,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		rivets = {
			rotation = 90,
			step = 16,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		chevrons = {
			rotation = -30,
			step = 15,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 45,
			badgeRadius = 0,
			badgeWidth = 5,
			badgeHeight = 5,
		},
		terraces = {
			rotation = 0,
			step = 11,
			barWidth = 0,
			barHeight = 3,
			badgeRotation = 0,
			badgeRadius = 0,
			badgeWidth = 7,
			badgeHeight = 4,
		},
		basalt = {
			rotation = 55,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 45,
			badgeRadius = 1,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		dunes = {
			rotation = 14,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0.5,
			badgeWidth = 7,
			badgeHeight = 5,
		},
		marsh = {
			rotation = -14,
			step = 12,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0.5,
			badgeWidth = 6,
			badgeHeight = 6,
		},
	}

	-- Returns deterministic non-color pattern and badge shape parameters for colorblind zone distinction (G157).
	function MapZones.patternSpec(pattern: string?): PatternSpec
		local spec = if pattern then PATTERN_SPECS[pattern] else nil
		return spec or PATTERN_SPECS.fields
	end

	return MapZones.ZONES[id]
end

function MapZones.isOpen(id: string, frontierOn: boolean): boolean
	return Regions.areaOpen(id, frontierOn) == true
end

function MapZones.isLocked(id: string, frontierOn: boolean): boolean
	return not MapZones.isOpen(id, frontierOn)
end

function MapZones.regionState(id: string, frontierOn: boolean): ZoneState
	local open = MapZones.isOpen(id, frontierOn)
	return {
		id = id,
		zone = MapZones.ZONES[id],
		open = open,
		lockedOverlay = not open,
	}
end

function MapZones.visibleRegions(): { any }
	local out: { any } = {}
	for _, region in Regions.list do
		if not region.secret then
			table.insert(out, region)
		end
	end
	return out
end

function MapZones.hasLockedFrontier(frontierOn: boolean): boolean
	for _, region in Regions.list do
		if not region.secret and not MapZones.isOpen(region.id, frontierOn) then
			return true
		end
	end
	return false
end

function MapZones.legendItems(): { LegendItem }
	export type PatternSpec = {
		rotation: number,
		step: number,
		barWidth: number,
		barHeight: number,
		badgeRotation: number,
		badgeRadius: number,
		badgeWidth: number,
		badgeHeight: number,
	}

	local PATTERN_SPECS: { [string]: PatternSpec } = {
		fields = {
			rotation = 0,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 1,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		rivets = {
			rotation = 90,
			step = 16,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		chevrons = {
			rotation = -30,
			step = 15,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 45,
			badgeRadius = 0,
			badgeWidth = 5,
			badgeHeight = 5,
		},
		terraces = {
			rotation = 0,
			step = 11,
			barWidth = 0,
			barHeight = 3,
			badgeRotation = 0,
			badgeRadius = 0,
			badgeWidth = 7,
			badgeHeight = 4,
		},
		basalt = {
			rotation = 55,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 45,
			badgeRadius = 1,
			badgeWidth = 6,
			badgeHeight = 6,
		},
		dunes = {
			rotation = 14,
			step = 14,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0.5,
			badgeWidth = 7,
			badgeHeight = 5,
		},
		marsh = {
			rotation = -14,
			step = 12,
			barWidth = 0,
			barHeight = 2,
			badgeRotation = 0,
			badgeRadius = 0.5,
			badgeWidth = 6,
			badgeHeight = 6,
		},
	}

	-- Returns deterministic non-color pattern and badge shape parameters for colorblind zone distinction (G157).
	function MapZones.patternSpec(pattern: string?): PatternSpec
		local spec = if pattern then PATTERN_SPECS[pattern] else nil
		return spec or PATTERN_SPECS.fields
	end

	return MapZones.LEGEND
end

-- C152: read-only legend line for the last wreck story found. "" when none (the row stays hidden).
function MapZones.storyLine(text: unknown): string
	if type(text) ~= "string" or text == "" then
		return ""
	end
	return "Last story: " .. text
end

function MapZones.hasFullCoverage(): (boolean, string?)
	for _, region in Regions.list do
		if not region.secret and MapZones.ZONES[region.id] == nil then
			return false, region.id
		end
	end
	return true, nil
end

-- Waypoint pin & distance readout helpers (G31)
function MapZones.distanceMeters(dx: number, dz: number): number
	local dist = math.sqrt(dx * dx + dz * dz)
	return math.floor(dist * 0.28 + 0.5)
end

function MapZones.formatPinDistance(
	fromX: number,
	fromZ: number,
	pinX: number,
	pinZ: number,
	pinName: string?
): string
	local meters = MapZones.distanceMeters(pinX - fromX, pinZ - fromZ)
	if typeof(pinName) == "string" and pinName ~= "" then
		return string.format("Pin: %s - %d m", pinName, meters)
	end
	return string.format("Pin: %d m", meters)
end

function MapZones.clampToWorld(x: number, z: number): (number, number)
	local map = Regions.MAP
	return math.clamp(x, map.minX, map.maxX), math.clamp(z, map.minZ, map.maxZ)
end

function MapZones.pinPulseScale(clockSec: number, reducedMotion: boolean): number
	if reducedMotion then
		return 1
	end
	local wave = 0.5 + 0.5 * math.sin(clockSec * 4)
	return 0.9 + wave * 0.2
end

-- G63: geometry of the route line from the player dot (ax, ay) to the pin (bx, by), in canvas pixels.
-- Returns centre x/y, length and rotation in degrees for a thin Frame; nil when the points are the same.
function MapZones.routeLine(
	ax: number,
	ay: number,
	bx: number,
	by: number
): { x: number, y: number, length: number, angle: number }?
	local dx, dy = bx - ax, by - ay
	local length = math.sqrt(dx * dx + dy * dy)
	if length < 1 then
		return nil
	end
	return {
		x = (ax + bx) / 2,
		y = (ay + by) / 2,
		length = length,
		angle = math.deg(math.atan2(dy, dx)),
	}
end

local function instancePosition(inst: Instance?): Vector3?
	if inst == nil then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		return inst:GetPivot().Position
	elseif inst:IsA("Folder") then
		if typeof((inst :: any).FindFirstChildWhichIsA) == "function" then
			local part = inst:FindFirstChildWhichIsA("BasePart")
			if part then
				return part.Position
			end
			local model = inst:FindFirstChildWhichIsA("Model")
			if model then
				return model:GetPivot().Position
			end
		end
		for _, child in inst:GetChildren() do
			if child:IsA("BasePart") then
				return child.Position
			elseif child:IsA("Model") then
				return child:GetPivot().Position
			end
		end
	end
	return nil
end

-- G63: resolve HiddenBarn pin position only when BarnReady == true and HiddenBarn exists.
function MapZones.barnPinPosition(barnReady: unknown, barn: Instance?): Vector3?
	if barnReady ~= true or barn == nil then
		return nil
	end
	local target = barn:FindFirstChild("LockedGarage")
		or barn:FindFirstChild("ClassicChassis")
		or barn
	return instancePosition(target)
end

-- G63: collect active Stranded_* truck positions in Workspace.Winching while WinchActive == true.
function MapZones.rescuePositions(
	winchingFolder: Instance?,
	winchActive: unknown,
	maxCount: number?
): { Vector3 }
	local out: { Vector3 } = {}
	if winchActive ~= true or winchingFolder == nil then
		return out
	end
	local limit = if typeof(maxCount) == "number" then math.max(0, math.floor(maxCount)) else 8
	if limit <= 0 then
		return out
	end
	for _, child in winchingFolder:GetChildren() do
		if #out >= limit then
			break
		end
		if child:IsA("Model") and string.sub(child.Name, 1, 9) == "Stranded_" then
			local primary = child.PrimaryPart
			local pos = if primary then primary.Position else child:GetPivot().Position
			table.insert(out, pos)
		end
	end
	return out
end

local function boxesOverlap(
	ax: number,
	ay: number,
	aw: number,
	ah: number,
	bx: number,
	by: number,
	bw: number,
	bh: number,
	gapX: number,
	gapY: number
): boolean
	return math.abs(ax - bx) < (aw + bw) * 0.5 + gapX and math.abs(ay - by) < (ah + bh) * 0.5 + gapY
end

-- G85: pure deterministic place-label de-overlapping and collision culling for MapScreen.
-- Places highest-priority labels first, nudging slightly when nearby space exists and culling
-- lower-priority colliding labels cleanly on compact phone viewports.
function MapZones.layoutPlaceLabels(
	items: { PlaceLabelInput },
	minGapX: number?,
	minGapY: number?,
	opts: PlaceLabelLayoutOpts?
): { PlacedPlaceLabel }
	local gapX = if typeof(minGapX) == "number" and minGapX >= 0 then minGapX else 6
	local gapY = if typeof(minGapY) == "number" and minGapY >= 0 then minGapY else 4
	local defaultSize = if opts and typeof(opts.defaultSize) == "number"
		then math.max(10, opts.defaultSize)
		else 10
	local canvasW = if opts and typeof(opts.canvasWidth) == "number" then opts.canvasWidth else nil
	local canvasH = if opts and typeof(opts.canvasHeight) == "number"
		then opts.canvasHeight
		else nil
	local obstacles: { PlaceLabelObstacle } = if opts and typeof(opts.obstacles) == "table"
		then opts.obstacles
		else {}
	local maxNudgeLines = if opts and typeof(opts.maxNudgeLines) == "number"
		then math.max(0, math.floor(opts.maxNudgeLines))
		else 1

	local order: { number } = {}
	for i = 1, #items do
		order[i] = i
	end
	table.sort(order, function(a, b)
		local pa = items[a].priority or 0
		local pb = items[b].priority or 0
		if pa ~= pb then
			return pa > pb
		end
		return a < b
	end)

	local obsGapX = math.max(2, gapX * 0.5)
	local obsGapY = math.max(2, gapY * 0.5)
	local placed: { PlacedPlaceLabel } = {}

	for _, idx in order do
		local item = items[idx]
		local size = item.size or defaultSize
		local width = item.width or math.max(18, #item.name * size * 0.62 + 8)
		local height = item.height or (size + 4)
		local priority = item.priority or 0

		local tries: { { number } } = { { 0, 0 } }
		if not item.fixed and maxNudgeLines >= 1 then
			local stepY = height + gapY
			local stepX = math.max(12, math.floor(width * 0.35 + gapX))
			local halfStepY = math.floor(stepY * 1.5 + 0.5)
			table.insert(tries, { 0, -stepY })
			table.insert(tries, { 0, stepY })
			table.insert(tries, { stepX, 0 })
			table.insert(tries, { -stepX, 0 })
			table.insert(tries, { stepX, -stepY })
			table.insert(tries, { -stepX, -stepY })
			table.insert(tries, { stepX, stepY })
			table.insert(tries, { -stepX, stepY })
			table.insert(tries, { 0, -halfStepY })
			table.insert(tries, { 0, halfStepY })
			if maxNudgeLines >= 2 then
				local wideX = width * 0.5 + gapX
				local halfStepX = math.max(8, math.floor(stepX * 0.5 + 0.5))
				table.insert(tries, { 0, -2 * stepY })
				table.insert(tries, { 0, 2 * stepY })
				table.insert(tries, { wideX, 0 })
				table.insert(tries, { -wideX, 0 })
				table.insert(tries, { -halfStepX, -2 * stepY })
				table.insert(tries, { halfStepX, -2 * stepY })
				table.insert(tries, { -stepX, -2 * stepY })
				table.insert(tries, { stepX, -2 * stepY })
				table.insert(tries, { -stepX, 2 * stepY })
				table.insert(tries, { stepX, 2 * stepY })
				table.insert(tries, { 0, -3 * stepY })
				table.insert(tries, { 0, 3 * stepY })
			end
		end

		for _, offset in tries do
			local cx = item.x + offset[1]
			local cy = item.y + offset[2]
			if canvasW then
				local halfW = width * 0.5
				local pad = 2
				cx = math.clamp(cx, halfW + pad, math.max(halfW + pad, canvasW - halfW - pad))
			end
			if canvasH then
				local halfH = height * 0.5
				local pad = 2
				cy = math.clamp(cy, halfH + pad, math.max(halfH + pad, canvasH - halfH - pad))
			end

			local free = true
			for _, other in placed do
				if
					boxesOverlap(
						cx,
						cy,
						width,
						height,
						other.x,
						other.y,
						other.width,
						other.height,
						gapX,
						gapY
					)
				then
					free = false
					break
				end
			end
			if free and not item.fixed then
				for _, obs in obstacles do
					if
						boxesOverlap(
							cx,
							cy,
							width,
							height,
							obs.x,
							obs.y,
							obs.width,
							obs.height,
							obsGapX,
							obsGapY
						)
					then
						free = false
						break
					end
				end
			end

			if free then
				table.insert(placed, {
					name = item.name,
					x = cx,
					y = cy,
					width = width,
					height = height,
					size = size,
					priority = priority,
				})
				break
			end
		end
	end

	return placed
end

-- G85: compute minimap HUD chrome geometry (ZoneBadge, FrontierAlertDot, PinDistanceBadge) for any diameter.
function MapZones.minimapClearance(size: number, opts: MinimapClearanceOpts?)
	local safeSize = math.max(80, size)
	local badgeW = if opts and typeof(opts.zoneBadgeWidth) == "number"
		then opts.zoneBadgeWidth
		else if safeSize <= 105 then 56 elseif safeSize <= 130 then 74 else 96
	local badgeH = if opts and typeof(opts.zoneBadgeHeight) == "number"
		then opts.zoneBadgeHeight
		else if safeSize <= 130 then 16 else 17
	local rimOffset = math.floor(safeSize * 0.146)
	local showFrontier = if opts and opts.showFrontierDot ~= nil then opts.showFrontierDot else true
	return {
		size = safeSize,
		zoneBadge = {
			x = 0,
			y = safeSize * 0.5 - 8 - badgeH * 0.5,
			width = badgeW,
			height = badgeH,
		},
		frontierDot = {
			x = -safeSize * 0.5 + rimOffset,
			y = -safeSize * 0.5 + rimOffset,
			radius = 7,
			visible = showFrontier,
		},
		frontierDotOffset = {
			x = -14 - safeSize + rimOffset,
			y = 14 + rimOffset,
		},
		pinBadgeSize = {
			width = if safeSize <= 105 then 66 elseif safeSize <= 130 then 72 else 78,
			height = 18,
		},
		pinBadgeOffset = {
			x = -14 - safeSize - 6,
			y = 14 + safeSize - 4,
		},
		markerScale = if safeSize <= 105 then 0.85 elseif safeSize <= 130 then 0.92 else 1,
	}
end

local function clampToRadius(x: number, y: number, maxR: number): (number, number)
	local dist = math.sqrt(x * x + y * y)
	if dist > maxR and dist > 0 then
		local k = maxR / dist
		return x * k, y * k
	end
	return x, y
end

-- G85: nudge minimap marker offset (x, y) clear of ZoneBadge and FrontierAlertDot while staying within rim.
function MapZones.clampedMinimapOffset(
	x: number,
	y: number,
	size: number,
	markerRadius: number?,
	opts: MinimapClearanceOpts?
): (number, number)
	local r = if typeof(markerRadius) == "number" and markerRadius >= 0 then markerRadius else 7
	local pad = if opts
			and typeof(opts.padding) == "number"
			and opts.padding >= 0
		then opts.padding
		else 2
	local clearance = MapZones.minimapClearance(size, opts)
	local maxR = math.max(0, clearance.size * 0.5 - math.max(7, r + 1))

	local ax, ay = clampToRadius(x, y, maxR)
	local zb = clearance.zoneBadge
	local fd = clearance.frontierDot

	local function hitsZone(px: number, py: number): boolean
		return math.abs(px - zb.x) < zb.width * 0.5 + r + pad
			and math.abs(py - zb.y) < zb.height * 0.5 + r + pad
	end

	local function hitsFrontier(px: number, py: number): boolean
		if not fd.visible then
			return false
		end
		local dx = px - fd.x
		local dy = py - fd.y
		local minD = fd.radius + r + pad
		return dx * dx + dy * dy < minD * minD
	end

	local function isClear(px: number, py: number): boolean
		return not hitsZone(px, py) and not hitsFrontier(px, py)
	end

	if isClear(ax, ay) then
		return ax, ay
	end

	local candidates: { { number } } = {}
	if hitsZone(ax, ay) then
		local aboveY = zb.y - zb.height * 0.5 - r - pad
		table.insert(candidates, { ax, aboveY })
		local sideX = zb.width * 0.5 + r + pad
		if sideX <= maxR then
			local sideY = math.sqrt(math.max(0, maxR * maxR - sideX * sideX))
			table.insert(candidates, { sideX, sideY })
			table.insert(candidates, { -sideX, sideY })
		end
		table.insert(candidates, { 0, math.min(aboveY, maxR) })
	end

	if hitsFrontier(ax, ay) then
		local baseR = math.max(1, math.sqrt(ax * ax + ay * ay))
		local baseAng = math.atan2(ay, ax)
		for _, deg in { 26, -26, 38, -38, 52, -52 } do
			local ang = baseAng + math.rad(deg)
			table.insert(candidates, { math.cos(ang) * baseR, math.sin(ang) * baseR })
		end
		local fx, fy = ax - fd.x, ay - fd.y
		local fDist = math.sqrt(fx * fx + fy * fy)
		local pushD = fd.radius + r + pad + 1
		if fDist > 0.01 then
			table.insert(candidates, { fd.x + (fx / fDist) * pushD, fd.y + (fy / fDist) * pushD })
		else
			table.insert(candidates, { fd.x + pushD * 0.707, fd.y + pushD * 0.707 })
		end
	end

	local bestX, bestY = ax, ay
	local bestDistSq = math.huge
	for _, cand in candidates do
		local cx, cy = clampToRadius(cand[1], cand[2], maxR)
		if isClear(cx, cy) then
			local dSq = (cx - ax) * (cx - ax) + (cy - ay) * (cy - ay)
			if dSq < bestDistSq then
				bestDistSq = dSq
				bestX, bestY = cx, cy
			end
		end
	end

	return bestX, bestY
end

export type PatternSpec = {
	rotation: number,
	step: number,
	barWidth: number,
	barHeight: number,
	badgeRotation: number,
	badgeRadius: number,
	badgeWidth: number,
	badgeHeight: number,
}

local PATTERN_SPECS: { [string]: PatternSpec } = {
	fields = {
		rotation = 0,
		step = 14,
		barWidth = 0,
		barHeight = 2,
		badgeRotation = 0,
		badgeRadius = 1,
		badgeWidth = 6,
		badgeHeight = 6,
	},
	rivets = {
		rotation = 90,
		step = 16,
		barWidth = 0,
		barHeight = 2,
		badgeRotation = 0,
		badgeRadius = 0,
		badgeWidth = 6,
		badgeHeight = 6,
	},
	chevrons = {
		rotation = -30,
		step = 15,
		barWidth = 0,
		barHeight = 2,
		badgeRotation = 45,
		badgeRadius = 0,
		badgeWidth = 5,
		badgeHeight = 5,
	},
	terraces = {
		rotation = 0,
		step = 11,
		barWidth = 0,
		barHeight = 3,
		badgeRotation = 0,
		badgeRadius = 0,
		badgeWidth = 7,
		badgeHeight = 4,
	},
	basalt = {
		rotation = 55,
		step = 14,
		barWidth = 0,
		barHeight = 2,
		badgeRotation = 45,
		badgeRadius = 1,
		badgeWidth = 6,
		badgeHeight = 6,
	},
	dunes = {
		rotation = 14,
		step = 14,
		barWidth = 0,
		barHeight = 2,
		badgeRotation = 0,
		badgeRadius = 0.5,
		badgeWidth = 7,
		badgeHeight = 5,
	},
	marsh = {
		rotation = -14,
		step = 12,
		barWidth = 0,
		barHeight = 2,
		badgeRotation = 0,
		badgeRadius = 0.5,
		badgeWidth = 6,
		badgeHeight = 6,
	},
}

-- Returns deterministic non-color pattern and badge shape parameters for colorblind zone distinction (G157).
function MapZones.patternSpec(pattern: string?): PatternSpec
	local spec = if pattern then PATTERN_SPECS[pattern] else nil
	return spec or PATTERN_SPECS.fields
end

return MapZones
