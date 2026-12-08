--!strict
-- Rolling plot backups (P-1, CARS_AND_GARAGE "safety net"). Each save may keep a copy of the plot that was stored before it,
-- so a bug that wipes or mangles a base can be rolled back. Keeps the last MAX_KEEP snapshots, one per MIN_GAP seconds.
-- A save that would empty a plot that had content always snapshots first, whatever the gap.
local PlotBackups = {}

PlotBackups.MAX_KEEP = 3
PlotBackups.MIN_GAP = 600

export type Snapshot = { t: number, plot: any }

local function size(plot: any): number
	if type(plot) ~= "table" then
		return 0
	end
	local n = 0
	for _, key in { "placed", "pieces" } do
		local list = plot[key]
		if type(list) == "table" then
			n += #list
		end
	end
	if type(plot.pieceParts) == "table" then
		for _ in plot.pieceParts do
			n += 1
		end
	end
	return n
end

PlotBackups.size = size

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = copy(v)
	end
	return out
end

local function same(a: any, b: any): boolean
	if type(a) ~= type(b) then
		return false
	end
	if type(a) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- old: the stored record (or nil), newPlot: the plot about to be written, now: os.time().
-- Returns the backups list the new record should carry (never nil, never throws on odd data).
function PlotBackups.take(old: any, newPlot: any, now: number): { Snapshot }
	local kept: { Snapshot } = {}
	if type(old) == "table" and type(old.plotBackups) == "table" then
		for _, snap in old.plotBackups do
			if type(snap) == "table" and type(snap.t) == "number" then
				table.insert(kept, snap)
			end
		end
	end
	local oldPlot = if type(old) == "table" and type(old.data) == "table"
		then old.data.plot
		else nil
	local oldSize = size(oldPlot)
	if oldSize == 0 then
		return kept
	end
	local last = kept[#kept]
	local wiping = size(newPlot) == 0
	if last and same(last.plot, oldPlot) then
		return kept -- already have exactly this
	end
	if last and not wiping and now - last.t < PlotBackups.MIN_GAP then
		return kept
	end
	table.insert(kept, { t = now, plot = copy(oldPlot) })
	while #kept > PlotBackups.MAX_KEEP do
		table.remove(kept, 1)
	end
	return kept
end

-- Newest snapshot first, for a rollback tool.
function PlotBackups.newest(record: any): Snapshot?
	if type(record) ~= "table" or type(record.plotBackups) ~= "table" then
		return nil
	end
	local best: Snapshot? = nil
	for _, snap in record.plotBackups do
		if
			type(snap) == "table"
			and type(snap.t) == "number"
			and (best == nil or snap.t > best.t)
		then
			best = snap
		end
	end
	return best
end

return PlotBackups
