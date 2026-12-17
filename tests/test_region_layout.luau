-- X1/X14 data check: every region sits inside the map, ids and names are unique, and no two regions overlap.
local load = newServer({}, nil)
local R = load("Regions")
local seen, names = {}, {}
for _, r in R.list do
	check(not seen[r.id], "unique id " .. r.id)
	check(not names[r.name], "unique name " .. r.name)
	seen[r.id], names[r.name] = true, true
	check(r.width > 0 and r.depth > 0, "positive size " .. r.id)
	local minX, maxX = r.center.X - r.width / 2, r.center.X + r.width / 2
	local minZ, maxZ = r.center.Z - r.depth / 2, r.center.Z + r.depth / 2
	check(
		minX >= R.MAP.minX and maxX <= R.MAP.maxX and minZ >= R.MAP.minZ and maxZ <= R.MAP.maxZ,
		"inside the map " .. r.id
	)
	check(R.inMap(r.center.X, r.center.Z), "centre inside map " .. r.id)
	check(R.get(r.id) == r, "get returns the region " .. r.id)
end
for i = 1, #R.list do
	for j = i + 1, #R.list do
		local a, b = R.list[i], R.list[j]
		local apart = math.abs(a.center.X - b.center.X) >= (a.width + b.width) / 2
			or math.abs(a.center.Z - b.center.Z) >= (a.depth + b.depth) / 2
		check(apart, "regions do not overlap: " .. a.id .. " / " .. b.id)
	end
end
for id in R.OPEN do
	check(R.get(id) ~= nil, "OPEN names a real region " .. id)
end
