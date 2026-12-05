--!strict
-- Building pieces for the yard (BUILD_QUEUE_V2 V2-9, docs/DESIGN/ROUTES_AND_RECIPES.md section 4). Shared so the
-- server's checks and the client's ghost use the same math. Window, door and garage door also hold one car part,
-- which goes to the Parts Stash when the piece is taken down. Costs are test values.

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
	kind: "wall" | "corner" | "floor" | "roof" | "ramp" | "window" | "door" | "garage",
	cost: { [string]: number },
	height: number,
	part: { match: string, text: string }?, -- one car part whose id ends in `match`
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
	{ id = "ramp", code = 6, name = "Ramp", kind = "ramp", cost = { SteelBundle = 2 }, height = 2 },
	{
		id = "window",
		code = 7,
		name = "Window",
		kind = "window",
		cost = {},
		height = 8,
		part = { match = "_glass", text = "car glass" },
	},
	{
		id = "door",
		code = 8,
		name = "Door",
		kind = "door",
		cost = { SteelSheet = 2 },
		height = 8,
		part = { match = "_door", text = "car door" },
	},
	{
		id = "garage",
		code = 9,
		name = "Garage",
		kind = "garage",
		cost = { SteelBundle = 1 },
		height = 8,
		part = { match = "_hood", text = "car hood" },
	},
} :: { Def }

Build.byId = {} :: { [string]: Def }
local byCode: { [number]: Def } = {}
for _, def in Build.LIST do
	Build.byId[def.id] = def
	byCode[def.code] = def
end

export type Piece = { id: string, x: number, z: number, y: number, r: number }
-- size and at are studs, at relative to the yard origin. role: "glass", "panel" (the part of a door that opens) or
-- "wedge" (a ramp, rising toward `turn`). open: where a door panel goes while open.
export type Box = {
	size: { number },
	at: { number },
	role: string?,
	turn: number?,
	open: { size: { number }, at: { number } }?,
}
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

type Edge = { axis: string, x: number, z: number }

-- The cell edges a standing piece covers. A garage door is two cells wide.
local function edgesOf(p: Piece): { Edge }
	local kind = Build.byId[p.id].kind
	local turns: { number } = if kind == "corner" then { p.r, (p.r + 1) % 4 } else { p.r }
	local out: { Edge } = {}
	for _, r in turns do
		local axis, x, z = edge(p.x, p.z, r)
		table.insert(out, { axis = axis, x = x, z = z })
		if kind == "garage" then
			local nextX = if axis == "H" then x + 1 else x
			local nextZ = if axis == "H" then z else z + 1
			table.insert(out, { axis = axis, x = nextX, z = nextZ })
		end
	end
	return out
end

local function flatKind(kind: string): boolean
	return kind == "floor" or kind == "roof" or kind == "ramp"
end

-- The spaces a piece takes. Two pieces may not share one. Neighbouring cells share their edge.
function Build.slots(p: Piece): { string }
	local kind = Build.byId[p.id].kind
	if flatKind(kind) then
		local h = if kind == "roof" then p.y + 1 else p.y
		return { `F:{p.x}:{p.z}:{h}` }
	end
	local out = {}
	for _, e in edgesOf(p) do
		table.insert(out, `{e.axis}:{e.x}:{e.z}:{p.y}`)
	end
	return out
end

function Build.fits(p: Piece, cells: number): boolean
	local def = Build.byId[p.id]
	if
		not def
		or not whole(p.x, 0, cells - 1)
		or not whole(p.z, 0, cells - 1)
		or not whole(p.y, 0, Build.MAX_LEVEL)
		or not whole(p.r, 0, 3)
	then
		return false
	end
	if def.kind == "garage" then
		-- the second cell must be inside the yard too
		return if p.r % 2 == 0 then p.x + 1 < cells else p.z + 1 < cells
	end
	return true
end

-- Does the piece cut into a machine? Machines are lower than one level, so only ground level pieces can. A wall may
-- stand along a machine's side but not through it. Nothing goes over a flat pad: whole wrecks are towed onto those.
function Build.hitsMachine(p: Piece, rect: Rect): boolean
	if p.y > 0 then
		return false
	end
	local kind = Build.byId[p.id].kind
	if flatKind(kind) then
		local inside = p.x >= rect.cx
			and p.x < rect.cx + rect.w
			and p.z >= rect.cz
			and p.z < rect.cz + rect.d
		return inside and (kind ~= "roof" or rect.flat)
	end
	for _, e in edgesOf(p) do
		local x, z = e.x, e.z
		if e.axis == "H" then
			if x >= rect.cx and x < rect.cx + rect.w and z > rect.cz and z < rect.cz + rect.d then
				return true
			end
		elseif z >= rect.cz and z < rect.cz + rect.d and x > rect.cx and x < rect.cx + rect.w then
			return true
		end
	end
	return false
end

-- A box on a cell edge: `from` studs along it, `up` studs above `base`.
local function onEdge(
	e: Edge,
	base: number,
	from: number,
	length: number,
	up: number,
	height: number
): Box
	local cell = Yard.CELL
	local along = e.axis == "H"
	local mid = from + length / 2
	return {
		size = if along then { length, height, THICK } else { THICK, height, length },
		at = {
			e.x * cell + (if along then mid else 0),
			base + up + height / 2,
			e.z * cell + (if along then 0 else mid),
		},
	}
end

local DOOR_HEIGHT = 6.4
local POST = 0.4

-- The parts that draw a piece (also its collision).
function Build.boxes(p: Piece): { Box }
	local def = Build.byId[p.id]
	local cell = Yard.CELL
	local base = Build.BASE + p.y * Build.LEVEL_HEIGHT
	if flatKind(def.kind) then
		if def.kind == "roof" then
			base += Build.LEVEL_HEIGHT
		end
		local height = if def.kind == "ramp" then def.height else THICK
		return {
			{
				size = { cell, height, cell },
				at = { (p.x + 0.5) * cell, base + height / 2, (p.z + 0.5) * cell },
				role = if def.kind == "ramp" then "wedge" else nil,
				turn = if def.kind == "ramp" then p.r else nil,
			},
		}
	end
	local edges = edgesOf(p)
	local first = edges[1]
	if def.kind == "window" then
		local pane = onEdge(first, base, 0, cell, 3, 3)
		pane.role = "glass"
		return { onEdge(first, base, 0, cell, 0, 3), pane, onEdge(first, base, 0, cell, 6, 2) }
	end
	if def.kind == "door" or def.kind == "garage" then
		local width = cell * #edges
		local clear = width - 2 * POST
		local panel = onEdge(first, base, POST, clear, 0, DOOR_HEIGHT)
		panel.role = "panel"
		if def.kind == "garage" then
			-- rolls up
			local top = onEdge(first, base, POST, clear, DOOR_HEIGHT - 0.8, 0.8)
			panel.open = { size = top.size, at = top.at }
		else
			-- swings on its first post
			local along = first.axis == "H"
			panel.open = {
				size = if along
					then { THICK, DOOR_HEIGHT, clear }
					else { clear, DOOR_HEIGHT, THICK },
				at = {
					first.x * cell + (if along then POST else clear / 2),
					base + DOOR_HEIGHT / 2,
					first.z * cell + (if along then clear / 2 else POST),
				},
			}
		end
		return {
			onEdge(first, base, 0, POST, 0, DOOR_HEIGHT),
			onEdge(first, base, width - POST, POST, 0, DOOR_HEIGHT),
			onEdge(first, base, 0, width, DOOR_HEIGHT, def.height - DOOR_HEIGHT),
			panel,
		}
	end
	local out = {}
	for _, e in edges do
		table.insert(out, onEdge(e, base, 0, cell, 0, def.height))
	end
	return out
end

return Build
