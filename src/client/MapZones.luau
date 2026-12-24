--!strict
-- MapZones (G20): pure metadata and atlas definitions for MapScreen and Minimap.
-- Maps every non-secret region in Config/Regions to its UI accent band color, zone icon tag,
-- asset file path (ready for Creator Hub upload), locked-frontier state, and 7-tile map legend.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Regions") :: ModuleScript
) :: any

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

local MapZones = {}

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
		surface = surface,
	}
end

MapZones.ZONES = {
	Westfield = makeZone("Westfield", "Westfield", "WF", 82, 138, 224, 116, 146, 90, nil),
	Ironworks = makeZone("Ironworks", "Ironworks District", "IW", 230, 138, 46, 104, 106, 110, nil),
	PineRidge = makeZone("PineRidge", "Pine Ridge", "PR", 88, 168, 96, 58, 92, 54, nil),
	CrusherQuarry = makeZone(
		"CrusherQuarry",
		"Crusher Quarry",
		"CQ",
		235,
		186,
		48,
		140,
		134,
		124,
		"Rock"
	),
	OldSmokey = makeZone("OldSmokey", "Old Smokey", "OS", 255, 114, 42, 52, 48, 48, "Rock"),
	Dustbowl = makeZone("Dustbowl", "The Dustbowl", "DB", 214, 136, 68, 196, 168, 112, "Sand"),
	Bogwater = makeZone("Bogwater", "Bogwater", "BW", 154, 212, 88, 70, 74, 52, "Mud"),
} :: { [string]: ZoneMeta }

local lockTintRgb, lockTintColor = rgb(26, 30, 38)
local lockBorderRgb, lockBorderColor = rgb(215, 145, 45)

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

local sessionFilters: { [string]: boolean }? = nil

function MapZones.pinTypes(): { PinType }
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

return MapZones
