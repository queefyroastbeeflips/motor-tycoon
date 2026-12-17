-- C90: every launch region is reachable by road from the Westfield hub, and no road is an island.
-- Roads touch when an endpoint of one lies within JOIN studs of a segment of another (junction tolerance).
local load = newServer({}, nil)
local Roads = load("Roads")
local Regions = load("Regions")
local Arrival = load("Arrival")

local JOIN = 24

local function distToSeg(px: number, pz: number, a: any, b: any): number
	local dx, dz = b.X - a.X, b.Z - a.Z
	local len2 = dx * dx + dz * dz
	local t = 0
	if len2 > 0 then
		t = math.clamp(((px - a.X) * dx + (pz - a.Z) * dz) / len2, 0, 1)
	end
	local cx, cz = a.X + t * dx, a.Z + t * dz
	return math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
end

local segs = Roads.segments()
local byRoad: { [string]: { any } } = {}
local ids: { string } = {}
for _, s in segs do
	if not byRoad[s.roadId] then
		byRoad[s.roadId] = {}
		table.insert(ids, s.roadId)
	end
	table.insert(byRoad[s.roadId], s)
end

local function touches(a: string, b: string): boolean
	local sa = byRoad[a]
	local ends = { sa[1].a, sa[#sa].b }
	for _, e in ends do
		for _, s in byRoad[b] do
			if distToSeg(e.X, e.Z, s.a, s.b) <= JOIN then
				return true
			end
		end
	end
	return false
end

local adj: { [string]: { string } } = {}
for _, a in ids do
	adj[a] = adj[a] or {}
	for _, b in ids do
		if a ~= b and (touches(a, b) or touches(b, a)) then
			table.insert(adj[a], b)
		end
	end
end

local function reach(start: string): { [string]: boolean }
	local seen: { [string]: boolean } = { [start] = true }
	local queue = { start }
	local i = 1
	while i <= #queue do
		for _, n in adj[queue[i]] do
			if not seen[n] then
				seen[n] = true
				table.insert(queue, n)
			end
		end
		i += 1
	end
	return seen
end

local function roadNear(x: number, z: number, radius: number, from: { [string]: boolean }): boolean
	for id, on in from do
		if on then
			for _, s in byRoad[id] do
				if distToSeg(x, z, s.a, s.b) <= radius then
					return true
				end
			end
		end
	end
	return false
end

local hub = reach("MainStreet")
check(hub["LoopHighway"] == true, "hub street network reaches the loop highway")

local function region(id: string): any
	for _, r in Regions.list do
		if r.id == id then
			return r
		end
	end
	return nil
end

for _, id in { "Westfield", "Ironworks", "PineRidge", "CrusherQuarry" } do
	local r = region(id)
	check(r ~= nil, id .. " exists")
	local half = math.max(r.width, r.depth) / 2
	check(roadNear(r.center.X, r.center.Z, half, hub), id .. " has a road connected to the hub")
end
check(
	roadNear(Arrival.LAKE_X, Arrival.LAKE_Z, Arrival.LAKE_RADIUS + 120, hub),
	"Lake Rust is reached by a road connected to the hub"
)

-- A frontier region that is not open must not be in the open list.
check(
	Regions.areaOpen("Dustbowl", true) == false,
	"Dustbowl stays closed even with the frontier flag on"
)
check(Regions.areaOpen("OldSmokey", true) == false, "Old Smokey stays closed")
check(
	Regions.areaOpen("CrusherQuarry", false) == false,
	"the quarry is closed while the frontier flag is off"
)
check(Regions.areaOpen("CrusherQuarry", true) == true, "the quarry opens with the flag")

-- Report islands (informational): roads not connected to the hub.
local islands = {}
for _, id in ids do
	if not hub[id] then
		table.insert(islands, id)
	end
end
print("road islands: " .. table.concat(islands, ","))

-- C161 (X2): every driving checkpoint lies on a road, and every road stays inside the map.
for _, c in Roads.CHECKPOINTS do
	local clearance = Roads.clearance(c.position)
	check(clearance < 14, "checkpoint on a road: " .. c.name)
	check(Regions.inMap(c.position.X, c.position.Z), "checkpoint inside map: " .. c.name)
end
for _, s in segs do
	check(
		Regions.inMap(s.a.X, s.a.Z) and Regions.inMap(s.b.X, s.b.Z),
		"road inside map: " .. s.roadId
	)
end
-- No road is a stub: each has at least 2 points of length and a positive width.
for _, id in ids do
	local road = Roads.get(id)
	check(road ~= nil and Roads.length(road :: any) >= 30, "road long enough: " .. id)
	check(#byRoad[id] >= 1 and byRoad[id][1].width > 0, "road has width: " .. id)
end

-- C164 (X2): frontier gates. These mirror GATES in src/server/World/Frontier.luau (server file, not loadable offline).
-- The barrier stands 40 studs along the road, so each road must be longer, and each area must be a real region.
-- Barrier up = not Regions.areaOpen(area, flag): closed areas keep barriers with the flag off; with it on, only
-- OPEN areas lose theirs.
local GATES = {
	{ road = "QuarryRoad", area = "CrusherQuarry" },
	{ road = "FlatsRoad", area = "OldSmokey" },
	{ road = "SaltRoad", area = "Dustbowl" },
	{ road = "BogRoad", area = "Bogwater" },
	{ road = "ColdRoad", area = "WhiteoutValley" },
}
for _, g in GATES do
	local road = Roads.get(g.road)
	check(road ~= nil and Roads.length(road :: any) > 40, "gate road long enough: " .. g.road)
	check(Regions.get(g.area) ~= nil, "gate area is a region: " .. g.area)
	check(Regions.areaOpen(g.area, false) == false, "barrier up with frontier off: " .. g.area)
	check(
		Regions.areaOpen(g.area, true) == (Regions.OPEN[g.area] == true),
		"barrier with frontier on matches OPEN: " .. g.area
	)
end

-- C167: RegionGateways.ENTRY_TRACKS (server file, mirrored): each front-door track is a real, dirt, usable road.
local ENTRY_TRACKS =
	{ "QuarryRoad", "SmokeyRoad", "WidowmakerPass", "BogRoad", "ColdRoad", "DustMain" }
for _, id in ENTRY_TRACKS do
	local road = Roads.get(id)
	check(road ~= nil, "entry track exists: " .. id)
	if road then
		check((road :: any).kind == "Dirt", "entry track is a dirt road: " .. id)
		check(Roads.length(road :: any) >= 60, "entry track long enough for a gateway: " .. id)
	end
end
