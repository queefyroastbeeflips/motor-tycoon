--!strict
-- Adjacency chains (docs/PLANNER.md item 5). Pure math shared by server (chained jobs) and server
-- visuals (link arrows). Two placed machines are linked when they share a grid edge and the
-- first machine's recipe output is the second machine's recipe input.

local Machines = require(script.Parent.Machines)
local Yard = require(script.Parent.Yard)

local Chain = {}

Chain.SPEEDUP = 0.8 -- chained batches take 80% of the normal time (20% faster)

export type Placed = { machineId: string, cx: number, cz: number, rot: number }

local function rect(p: Placed): (number, number, number, number)
	local def = Machines[p.machineId]
	local w, d = Yard.footprint(def.footprint, p.rot)
	return p.cx, p.cz, w, d
end

-- If a and b share an edge, returns the world-grid midpoint of that edge as (gx, gz) in cell units, else nil.
function Chain.sharedEdge(a: Placed, b: Placed): (number?, number?)
	if not Machines[a.machineId] or not Machines[b.machineId] then
		return nil, nil
	end
	local ax, az, aw, ad = rect(a)
	local bx, bz, bw, bd = rect(b)
	local zLo, zHi = math.max(az, bz), math.min(az + ad, bz + bd)
	local xLo, xHi = math.max(ax, bx), math.min(ax + aw, bx + bw)
	if zHi > zLo and (ax + aw == bx or bx + bw == ax) then
		local edgeX = if ax + aw == bx then bx else ax
		return edgeX, (zLo + zHi) / 2
	end
	if xHi > xLo and (az + ad == bz or bz + bd == az) then
		local edgeZ = if az + ad == bz then bz else az
		return (xLo + xHi) / 2, edgeZ
	end
	return nil, nil
end

-- Index of b's recipe that consumes `material`, or nil.
function Chain.recipeFor(machineId: string, material: string): number?
	local def = Machines[machineId]
	if not def then
		return nil
	end
	for i, recipe in def.recipes do
		if recipe.input == material then
			return i
		end
	end
	return nil
end

-- True when a feeds b: they touch and some recipe of a outputs what some recipe of b takes.
function Chain.feeds(a: Placed, b: Placed): boolean
	if a == b then
		return false
	end
	local gx = Chain.sharedEdge(a, b)
	if not gx then
		return false
	end
	for _, recipe in Machines[a.machineId].recipes do
		if Chain.recipeFor(b.machineId, recipe.output) then
			return true
		end
	end
	return false
end

return Chain
