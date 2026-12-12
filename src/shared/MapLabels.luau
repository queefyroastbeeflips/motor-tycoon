--!strict
-- MapLabels (map lane): decides which place names fit on the map screen, so names never print on top of each other
-- on a small phone screen. Pure maths, no Roblox objects: the map screen hands in names and pixel points, and
-- draws what comes back. Labels are placed most important first. A label that would cover one already placed is
-- moved a little (a line up or down, to the side, two lines away), and dropped if nothing nearby is free.

export type Item = {
	name: string,
	x: number, -- centre, canvas pixels
	y: number,
	priority: number, -- higher wins the spot
	size: number?, -- text size, defaults to the size passed to layout
}

export type Placed = {
	name: string,
	x: number, -- centre, canvas pixels, already moved inside the canvas
	y: number,
	width: number,
	height: number,
	size: number,
}

local MapLabels = {}

-- Leave room for the panel margins, close button and device safe area.
function MapLabels.canvasSize(width: number, height: number): number
	return math.max(1, math.floor(math.min(560, width - 48, height * 0.8 - 68)))
end

local GAP = 2 -- empty pixels kept between two labels
local CHAR_WIDTH = 0.62 -- average width of one bold letter, as a share of the text size
local SIDE_PADDING = 6

function MapLabels.width(text: string, size: number): number
	return #text * size * CHAR_WIDTH + SIDE_PADDING
end

function MapLabels.height(size: number): number
	return size + 4
end

local function overlaps(a: Placed, b: Placed): boolean
	return math.abs(a.x - b.x) < (a.width + b.width) / 2 + GAP
		and math.abs(a.y - b.y) < (a.height + b.height) / 2 + GAP
end

function MapLabels.overlaps(a: Placed, b: Placed): boolean
	return overlaps(a, b)
end

-- Items in, placed labels out (most important first). Items that could not be placed are left out.
function MapLabels.layout(
	items: { Item },
	defaultSize: number,
	canvasWidth: number,
	canvasHeight: number
): { Placed }
	local order: { number } = {}
	for i = 1, #items do
		order[i] = i
	end
	-- Equal priority keeps the order the items were given in, so the map looks the same every time.
	table.sort(order, function(a, b)
		local pa, pb = items[a].priority, items[b].priority
		if pa ~= pb then
			return pa > pb
		end
		return a < b
	end)

	local placed: { Placed } = {}
	for _, index in order do
		local item = items[index]
		local size = item.size or defaultSize
		local width = MapLabels.width(item.name, size)
		local height = MapLabels.height(size)
		-- Own spot first, then one line down or up, then slid to the side, then two lines away.
		local tries = {
			{ 0, 0 },
			{ 0, height },
			{ 0, -height },
			{ width / 2, 0 },
			{ -width / 2, 0 },
			{ 0, 2 * height },
			{ 0, -2 * height },
		}
		for _, try in tries do
			local candidate: Placed = {
				name = item.name,
				x = math.clamp(
					item.x + try[1],
					width / 2,
					math.max(width / 2, canvasWidth - width / 2)
				),
				y = math.clamp(
					item.y + try[2],
					height / 2,
					math.max(height / 2, canvasHeight - height / 2)
				),
				width = width,
				height = height,
				size = size,
			}
			local free = true
			for _, other in placed do
				if overlaps(candidate, other) then
					free = false
					break
				end
			end
			if free then
				table.insert(placed, candidate)
				break
			end
		end
	end
	return placed
end

return MapLabels
