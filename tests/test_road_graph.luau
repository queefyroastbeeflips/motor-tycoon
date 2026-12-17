-- X11: pure-data road graph. Roads join where an endpoint is within JOIN studs of another road's centre line.
local load = newServer({}, nil)
local Roads = load("Roads")
local JOIN = 40

local function endsNear(a: any, b: any): boolean
	local line = Roads.polyline(a)
	local other = Roads.polyline(b)
	for _, p in { line[1], line[#line] } do
		for i = 1, #other - 1 do
			local o, q = other[i], other[i + 1]
			local abx, abz = q.X - o.X, q.Z - o.Z
			local lenSq = abx * abx + abz * abz
			local t = if lenSq > 0
				then math.clamp(((p.X - o.X) * abx + (p.Z - o.Z) * abz) / lenSq, 0, 1)
				else 0
			local dx, dz = p.X - (o.X + abx * t), p.Z - (o.Z + abz * t)
			if math.sqrt(dx * dx + dz * dz) <= JOIN then
				return true
			end
		end
	end
	return false
end

local links: { [string]: { string } } = {}
for _, a in Roads.list do
	links[a.id] = {}
end
for _, a in Roads.list do
	for _, b in Roads.list do
		if a.id ~= b.id and (endsNear(a, b) or endsNear(b, a)) then
			table.insert(links[a.id], b.id)
		end
	end
end

local seen: { [string]: boolean } = { [Roads.list[1].id] = true }
local queue = { Roads.list[1].id }
while #queue > 0 do
	local id = table.remove(queue, 1) :: string
	for _, nxt in links[id] do
		if not seen[nxt] then
			seen[nxt] = true
			table.insert(queue, nxt)
		end
	end
end
local lost = {}
for _, r in Roads.list do
	if not seen[r.id] then
		table.insert(lost, r.id)
	end
end
check(#lost == 0, "every road joins the one network, cut off: " .. table.concat(lost, ","))
for _, r in Roads.list do
	check(#links[r.id] >= 1, "road has a neighbour: " .. r.id)
end
