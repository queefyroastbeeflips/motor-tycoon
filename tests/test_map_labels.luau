-- Map labels: names never overlap, the important ones win the spot, and nothing is drawn outside the canvas.
local load = newServer({}, nil)
local MapLabels = load("MapLabels")

check(MapLabels.canvasSize(320, 640) + 24 < 320, "portrait map fits the viewport width")
check(MapLabels.canvasSize(740, 360) + 68 <= 360 * 0.8, "landscape map fits with its close button")
check(MapLabels.canvasSize(1920, 1080) == 560, "desktop map size stays capped")

local function noOverlap(placed)
	for i = 1, #placed do
		for j = i + 1, #placed do
			if MapLabels.overlaps(placed[i], placed[j]) then
				return false, placed[i].name .. " / " .. placed[j].name
			end
		end
	end
	return true, ""
end

local function inside(placed, w, h)
	for _, p in placed do
		if p.x - p.width / 2 < -0.001 or p.x + p.width / 2 > w + 0.001 then
			return false
		end
		if p.y - p.height / 2 < -0.001 or p.y + p.height / 2 > h + 0.001 then
			return false
		end
	end
	return true
end

local function find(placed, name)
	for _, p in placed do
		if p.name == name then
			return p
		end
	end
	return nil
end

-- Two far apart labels both stay where they are.
local far = MapLabels.layout({
	{ name = "Westfield", x = 50, y = 50, priority = 1 },
	{ name = "Ironworks", x = 400, y = 300, priority = 1 },
}, 12, 560, 560)
check(#far == 2, "far apart labels both placed")
check(find(far, "Westfield").x == 50 and find(far, "Westfield").y == 50, "a free label stays put")

-- Two labels on the same point: the higher priority keeps the point, the other moves one line or goes.
local stacked = MapLabels.layout({
	{ name = "Low", x = 200, y = 200, priority = 1 },
	{ name = "High", x = 200, y = 200, priority = 9 },
}, 12, 560, 560)
check(find(stacked, "High").y == 200, "higher priority keeps its spot")
check(find(stacked, "Low") == nil or find(stacked, "Low").y ~= 200, "lower priority is moved off")
check(noOverlap(stacked), "stacked labels do not overlap")

-- Equal priority: first one given wins, every time.
local tie = MapLabels.layout({
	{ name = "First", x = 100, y = 100, priority = 5 },
	{ name = "Second", x = 100, y = 100, priority = 5 },
}, 12, 560, 560)
check(find(tie, "First").y == 100, "equal priority keeps the given order")

-- A label at the edge is moved inside the canvas.
local edge = MapLabels.layout({
	{ name = "Fire Lookout", x = 0, y = 0, priority = 1 },
	{ name = "Bogwater", x = 300, y = 300, priority = 1 },
}, 12, 300, 300)
check(inside(edge, 300, 300), "edge labels stay inside the canvas")

-- Real positions from the map screen, phone sized (288 px) and desktop sized (560 px): never overlapping, always inside.
local MAP = { minX = -2400, maxX = 2400, minZ = -500, maxZ = 3400 }
local places = {
	{ "Westfield", 0, -170, 10 },
	{ "Town Square", 170, 80, 8 },
	{ "Speedway", 560, -310, 6 },
	{ "Stunt Park", 860, -340, 6 },
	{ "Salvage Junction", -120, 560, 7 },
	{ "Wind Farm", 210, 1010, 5 },
	{ "Fire Lookout", -1180, 1640, 5 },
	{ "Ridge Sawmill", -640, 1110, 5 },
	{ "Iron Crane", 1330, 1560, 5 },
	{ "Lake Rust", -260, 780, 6 },
	{ "Ironworks", 900, 1300, 9 },
	{ "Pine Ridge", -850, 1350, 9 },
	{ "?", 1250, -250, 100 },
}
for _, mapSize in { 240, 288, 400, 560 } do
	local scale = mapSize / math.max(MAP.maxX - MAP.minX, MAP.maxZ - MAP.minZ)
	local items = {}
	for _, p in places do
		table.insert(items, {
			name = p[1],
			x = (p[2] - MAP.minX) * scale,
			y = (MAP.maxZ - p[3]) * scale,
			priority = p[4],
			size = if p[1] == "?" then 26 else nil,
		})
	end
	local size = math.clamp(math.floor(mapSize / 40), 9, 13)
	local placed = MapLabels.layout(items, size, mapSize, mapSize)
	local ok, which = noOverlap(placed)
	check(ok, "no overlap at map size " .. mapSize .. ": " .. which)
	check(inside(placed, mapSize, mapSize), "inside the canvas at map size " .. mapSize)
	check(find(placed, "?") ~= nil, "the blank square mark is always drawn at " .. mapSize)
	check(find(placed, "Westfield") ~= nil, "the start town is always named at " .. mapSize)
	check(find(placed, "Ironworks") ~= nil, "Ironworks is always named at " .. mapSize)
	for _, p in places do
		-- On a big map every name fits; on a small phone map only the minor places may be left off.
		if find(placed, p[1]) == nil then
			check(mapSize < 400, p[1] .. " is missing on a big map, size " .. mapSize)
			check(p[4] <= 6, p[1] .. " is important but was dropped at map size " .. mapSize)
		end
	end
end

check(#MapLabels.layout({}, 12, 100, 100) == 0, "no items, no labels")
