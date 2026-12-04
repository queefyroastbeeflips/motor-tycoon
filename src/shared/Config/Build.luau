--!strict
-- Building pieces for the yard (BUILD_QUEUE_V2 V2-9, docs/DESIGN/ROUTES_AND_RECIPES.md section 4). Shared so the
-- server's checks and the client's ghost use the same math. First slice: the pieces made from materials only.
-- Costs are test values.

local Yard = require(script.Parent.Yard)

local Build = {}

Build.CAP = 400 -- pieces per yard
Build.LEVEL_HEIGHT = 8 -- studs
Build.MAX_LEVEL = 2 -- levels 0..2, so nothing is built above 24 studs
Build.BASE = 0.4 -- top of the yard pad

local THICK = 0.4

export type Def = {
	id: string,
	code: number, -- stored in saves: never reuse or renumber
	name: string,
	kind: "wall" | "corner" | "floor" | "roof",
	cost: { [string]: number },
	height: number,
}

Build.LIST = {
	{ id = "wall", code = 1, name = "Wall", kind = "wall", cost = { SteelSheet = 2 }, height = 8 },
	{
		id = "corner",
		code = 2,
		name = "Corner",
		kind = "corner",
		cost = { SteelSheet = 2 },
		height = 8,
	},
	{
		id = "floor",
		code = 3,
		name = "Floor",
		kind = "floor",
		cost = { SteelSheet = 2 },
		height = THICK,
	},
	{
		id = "roof",
		code = 4,
		name = "Roof",
		kind = "roof",
		cost = { SteelBundle = 1 },
		height = THICK,
	},
	{
		id = "fence",
		code = 5,
		name = "Fence",
		kind = "wall",
		cost = { MixedScrap = 4 },
		height = 3,
	},
} :: { Def }

Build.byId = {} :: { [string]: Def }
local byCode: { [number]: Def } = {}
for _, def in Build.LIST do
	Build.byId[def.id] = def
	byCode[def.code] = def
end

export type Piece = { id: string, x: number, z: number, y: number, r: number }
export type Box = { size: { number }, at: { number } } -- studs, relative to the yard origin
export type Rect = { cx: number, cz: number, w: number, d: number, flat: boolean }

local function whole(n: number, min: number, max: number): boolean
	return n == math.floor(n) and n >= min and n <= max
end

-- One piece is one number in the save (about 7 bytes), so a full yard stays under 4 KB.
function Build.encode(p: Piece): number
	local code = Build.byId[p.id].code
	return (((code * 32 + p.x) * 32 + p.z) * 8 + p.y) * 4 + p.r
end

-- nil for anything that is not a piece this version knows (the number is then kept in the save, not built).
function Build.decode(n: unknown): Piece?
	if typeof(n) ~= "number" then
		return nil
	end
	local v = n :: number
	if v ~= math.floor(v) or v < 0 then
		return nil
	end
	local r = v % 4
	v = v // 4
	local y = v % 8
	v = v // 8
	local z = v % 32
	v = v // 32
	local x = v % 32
	local def = byCode[v // 32]
	if not def or y > Build.MAX_LEVEL then
		return nil
	end
	return { id = def.id, x = x, z = z, y = y, r = r }
end

-- r: 0 north edge (low z), 1 east, 2 south, 3 west.
local function edge(x: number, z: number, r: number): (string, number, number)
	if r == 0 then
		return "H", x, z
	elseif r == 1 then
		return "V", x + 1, z
	elseif r == 2 then
		return "H", x, z + 1
	end
	return "V", x, z
end

local function edgesOf(p: Piece): { number }
	return if Build.byId[p.id].kind == "corner" then { p.r, (p.r + 1) % 4 } else { p.r }
end

-- The spaces a piece takes. Two pieces may not share one. Neighbouring cells share their edge.
function Build.slots(p: Piece): { string }
	local kind = Build.byId[p.id].kind
	if kind == "floor" or kind == "roof" then
		local h = if kind == "roof" then p.y + 1 else p.y
		return { `F:{p.x}:{p.z}:{h}` }
	end
	local out = {}
	for _, r in edgesOf(p) do
		local axis, x, z = edge(p.x, p.z, r)
		table.insert(out, `{axis}:{x}:{z}:{p.y}`)
	end
	return out
end

function Build.fits(p: Piece, cells: number): boolean
	return Build.byId[p.id] ~= nil
		and whole(p.x, 0, cells - 1)
		and whole(p.z, 0, cells - 1)
		and whole(p.y, 0, Build.MAX_LEVEL)
		and whole(p.r, 0, 3)
end

-- Does the piece cut into a machine? Machines are lower than one level, so only ground level pieces can. A wall may
-- stand along a machine's side but not through it. Nothing goes over a flat pad: whole wrecks are towed onto those.
function Build.hitsMachine(p: Piece, rect: Rect): boolean
	if p.y > 0 then
		return false
	end
	local kind = Build.byId[p.id].kind
	if kind == "floor" or kind == "roof" then
		local inside = p.x >= rect.cx
			and p.x < rect.cx + rect.w
			and p.z >= rect.cz
			and p.z < rect.cz + rect.d
		return inside and (kind == "floor" or rect.flat)
	end
	for _, r in edgesOf(p) do
		local axis, x, z = edge(p.x, p.z, r)
		if axis == "H" then
			if x >= rect.cx and x < rect.cx + rect.w and z > rect.cz and z < rect.cz + rect.d then
				return true
			end
		elseif z >= rect.cz and z < rect.cz + rect.d and x > rect.cx and x < rect.cx + rect.w then
			return true
		end
	end
	return false
end

-- The parts that draw a piece (also its collision).
function Build.boxes(p: Piece): { Box }
	local def = Build.byId[p.id]
	local cell = Yard.CELL
	local base = Build.BASE + p.y * Build.LEVEL_HEIGHT
	if def.kind == "floor" or def.kind == "roof" then
		if def.kind == "roof" then
			base += Build.LEVEL_HEIGHT
		end
		return {
			{
				size = { cell, THICK, cell },
				at = { (p.x + 0.5) * cell, base + THICK / 2, (p.z + 0.5) * cell },
			},
		}
	end
	local out = {}
	for _, r in edgesOf(p) do
		local axis, x, z = edge(p.x, p.z, r)
		local along = axis == "H"
		table.insert(out, {
			size = if along then { cell, def.height, THICK } else { THICK, def.height, cell },
			at = {
				(if along then x + 0.5 else x) * cell,
				base + def.height / 2,
				(if along then z else z + 0.5) * cell,
			},
		})
	end
	return out
end

return Build
