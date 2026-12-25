--!strict
-- Wheel meshes (tyre with tread, five-spoke rim, brake disc). GEOMETRY is from tools/art/mesh_bounds.py on assets/meshes/parts
-- (wheel-local: axis X, spokes on the -X face; a MeshPart pivots at its bounding-box centre).
-- IDS is filled in by hand after the owner imports part_Tyre.obj, part_Rim.obj and part_Brake.obj in Studio.
-- Until Tyre has an id, or while Flags.wheelMeshes is off, the plain cylinder wheel is used unchanged.
local WheelMeshes = {}

WheelMeshes.SLOTS = { "Tyre", "Rim", "Brake" } :: { string }

WheelMeshes.IDS = {} :: { [string]: string }

WheelMeshes.LOOK = {
	Tyre = { color = { 26, 26, 30 }, material = "Rubber" },
	Rim = { color = { 184, 190, 200 }, material = "Metal" },
	Brake = { color = { 76, 76, 82 }, material = "Metal" },
} :: { [string]: { color: { number }, material: string } }

WheelMeshes.GEOMETRY = {
	Tyre = { size = { 1.00, 3.00, 3.00 }, center = { 0.00, 0.00, 0.00 } },
	Rim = { size = { 0.90, 1.80, 1.80 }, center = { -0.15, 0.00, 0.00 } },
	Brake = { size = { 0.08, 1.56, 1.56 }, center = { 0.16, 0.00, 0.00 } },
} :: { [string]: { size: { number }, center: { number } } }

local function isUnsetAssetValue(rawId: unknown): boolean
	if rawId == nil or rawId == 0 then
		return true
	end
	if typeof(rawId) ~= "string" then
		return false
	end
	local trimmed = string.match(rawId, "^%s*(.-)%s*$") or ""
	return trimmed == ""
		or string.match(trimmed, "^0+$") ~= nil
		or string.match(trimmed, "^rbxassetid://0*$") ~= nil
end

-- Normalizes a populated Roblox asset ID (number, numeric string, or rbxassetid://<id>) into "rbxassetid://<id>",
-- returning nil for unset placeholders (nil, "", 0, "0", "rbxassetid://0") or malformed values.
function WheelMeshes.normalizeAssetId(rawId: unknown): string?
	if typeof(rawId) == "number" then
		if
			rawId == rawId
			and rawId ~= math.huge
			and rawId ~= -math.huge
			and rawId > 0
			and math.floor(rawId) == rawId
		then
			return "rbxassetid://" .. string.format("%.0f", rawId)
		end
		return nil
	end
	if typeof(rawId) ~= "string" then
		return nil
	end
	local trimmed = string.match(rawId, "^%s*(.-)%s*$") or ""
	local digits = string.match(trimmed, "^rbxassetid://([1-9]%d*)$")
		or string.match(trimmed, "^([1-9]%d*)$")
	return if digits ~= nil then "rbxassetid://" .. digits else nil
end

function WheelMeshes.isValidAssetId(rawId: unknown): boolean
	return WheelMeshes.normalizeAssetId(rawId) ~= nil
end

-- Parts to build: { { name, id, size, center, color, material } } sorted by name, or nil when the tyre has no valid id.
function WheelMeshes.parts(): {
	{
		name: string,
		id: string,
		size: { number },
		center: { number },
		color: { number },
		material: string,
	}
}?
	if typeof(WheelMeshes.IDS) ~= "table" then
		return nil
	end
	local tyre = WheelMeshes.normalizeAssetId(WheelMeshes.IDS.Tyre)
	if not tyre then
		return nil
	end
	local list = {}
	for name, rawId in WheelMeshes.IDS do
		local g, look = WheelMeshes.GEOMETRY[name], WheelMeshes.LOOK[name]
		local id = WheelMeshes.normalizeAssetId(rawId)
		if g and look and id ~= nil then
			table.insert(list, {
				name = name,
				id = id,
				size = g.size,
				center = g.center,
				color = look.color,
				material = look.material,
			})
		end
	end
	table.sort(list, function(a, b)
		return a.name < b.name
	end)
	return list
end

-- True when every wheel slot (Tyre, Rim, Brake) has geometry, look metadata, and a valid populated asset ID.
function WheelMeshes.isReady(): boolean
	if typeof(WheelMeshes.IDS) ~= "table" then
		return false
	end
	for _, slot in WheelMeshes.SLOTS do
		if
			WheelMeshes.GEOMETRY[slot] == nil
			or WheelMeshes.LOOK[slot] == nil
			or not WheelMeshes.isValidAssetId(WheelMeshes.IDS[slot])
		then
			return false
		end
	end
	return true
end

-- Pre-upload manifest readiness report across Tyre, Rim, and Brake slots.
function WheelMeshes.readinessSummary(): {
	total: number,
	ready: { string },
	missing: { string },
	invalid: { string },
}
	local ready: { string } = {}
	local missing: { string } = {}
	local invalid: { string } = {}
	local known: { [string]: boolean } = {}
	local ids = if typeof(WheelMeshes.IDS) == "table" then WheelMeshes.IDS else {}

	for _, slot in WheelMeshes.SLOTS do
		known[slot] = true
		local raw = (ids :: { [string]: unknown })[slot]
		if WheelMeshes.isValidAssetId(raw) then
			table.insert(ready, slot)
		else
			table.insert(missing, slot)
			if not isUnsetAssetValue(raw) then
				table.insert(invalid, slot)
			end
		end
	end
	for name, raw in ids :: { [string]: unknown } do
		if not known[name] and not isUnsetAssetValue(raw) then
			table.insert(invalid, tostring(name))
		end
	end
	table.sort(invalid)

	return {
		total = #WheelMeshes.SLOTS,
		ready = ready,
		missing = missing,
		invalid = invalid,
	}
end

-- Which way the rim faces: the spokes are modelled on the -X face, so a wheel on the +X side turns half a circle.
function WheelMeshes.yaw(side: number): number
	return if typeof(side) == "number" and side > 0 then math.pi else 0
end

return WheelMeshes
