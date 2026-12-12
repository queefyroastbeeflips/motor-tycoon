--!strict
-- Personal yard plots: grid size, slot layout and footprint math. Shared by server (validation)
-- and client (placement ghost). Numbers are test values.

local Yard = {}

Yard.CELL = 4 -- studs per grid cell
Yard.CELLS = 12 -- plot is CELLS x CELLS cells (48 x 48 studs)
Yard.SLOT_COUNT = 8

-- Expansions: each purchase adds EXPAND_CELLS cells per side (12 -> 14 -> 16). Stored as
-- unlocks["yard_expand_N"], so no schema change. 16 cells = 64 studs still fits the slot spacing.
Yard.MAX_EXPANSIONS = 2
Yard.EXPAND_CELLS = 2
Yard.EXPANSION_PRICES = { 500, 1200 }

function Yard.cellsFor(expansions: number): number
	return Yard.CELLS + Yard.EXPAND_CELLS * math.clamp(expansions, 0, Yard.MAX_EXPANSIONS)
end

local COLUMNS_X = { -130, -60, 10, 80 } -- west edge of each plot column
local ROWS_Z = { -160, -240 } -- north edge of each plot row

-- Min-corner (lowest x and z) of a plot slot, on the ground (y = 0).
function Yard.slotOrigin(slot: number): Vector3
	local col = (slot - 1) % #COLUMNS_X + 1
	local row = math.floor((slot - 1) / #COLUMNS_X) + 1
	return Vector3.new(COLUMNS_X[col], 0, ROWS_Z[row])
end

-- Footprint size in cells after rotation (rot 0..3, quarter turns).
function Yard.footprint(footprint: Vector2, rot: number): (number, number)
	if rot % 2 == 0 then
		return footprint.X, footprint.Y
	end
	return footprint.Y, footprint.X
end

-- Snap an aim point on the yard to a footprint's minimum cell along one axis.
-- A point outside the pad is not a placement target, even if it could be clamped onto the edge.
function Yard.snapCell(offset: number, span: number, cells: number): number?
	if offset < 0 or offset > cells * Yard.CELL or span > cells then
		return nil
	end
	return math.clamp(math.floor(offset / Yard.CELL - span / 2 + 0.5), 0, cells - span)
end

-- World position of the center of a footprint placed at cell (cx, cz), given the plot origin.
function Yard.cellCenter(origin: Vector3, cx: number, cz: number, w: number, d: number): Vector3
	return origin + Vector3.new((cx + w / 2) * Yard.CELL, 0, (cz + d / 2) * Yard.CELL)
end

return Yard
