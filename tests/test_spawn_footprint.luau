--!strict

local load = newServer({}, nil)
local SpawnFootprint = load("SpawnFootprint")

local function flat(y: number): (number, number) -> number?
	return function()
		return y
	end
end

check(SpawnFootprint.level(flat(0), 10, 20, 4, { 0 }, 0.3) == 0, "flat surface accepts level zero")
check(
	SpawnFootprint.level(flat(-48), 10, 20, 4, { 0, -48 }, 0.3) == -48,
	"quarry floor accepts negative level"
)
check(
	SpawnFootprint.level(flat(-48), 10, 20, 4, { 0 }, 0.3) == nil,
	"unconfigured ground level is rejected"
)

for _, dx in { -4, 4 } do
	for _, dz in { -4, 4 } do
		local function sample(x: number, z: number): number?
			if x == 10 + dx and z == 20 + dz then
				return nil
			end
			return 0
		end
		check(
			SpawnFootprint.level(sample, 10, 20, 4, { 0 }, 0.3) == nil,
			"each corner needs ground support"
		)
	end
end

local function split(x: number, _z: number): number?
	return if x > 10 then -48 else 0
end
check(
	SpawnFootprint.level(split, 10, 20, 4, { 0, -48 }, 0.3) == nil,
	"corners cannot cross onto another valid level"
)

-- Tolerance boundary: exactly at tolerance is accepted, just beyond it is rejected.
check(
	SpawnFootprint.level(flat(0.3), 10, 20, 4, { 0 }, 0.3) == 0,
	"centre exactly at tolerance is accepted"
)
check(
	SpawnFootprint.level(flat(0.31), 10, 20, 4, { 0 }, 0.3) == nil,
	"centre just beyond tolerance is rejected"
)

-- Corner exactly at the edge of tolerance still counts as supported.
local function edgeCorner(x: number, z: number): number?
	if x == 14 and z == 24 then
		return 0.3
	end
	return 0
end
check(
	SpawnFootprint.level(edgeCorner, 10, 20, 4, { 0 }, 0.3) == 0,
	"corner exactly at tolerance is accepted"
)

-- X10: independent launch-region count. Regions not on the frontier list are the launch regions; the plan says three.
do
	local load = newServer({}, nil)
	local Regions: any = load("Regions")
	local n = 0
	for _, r in Regions.list do
		if Regions.OPEN[r.id] == nil then
			n += 1
			check(Regions.areaOpen(r.id, false), "launch region is open: " .. r.id)
		end
	end
	check(n == 3, "three launch regions (found " .. n .. ")")
end
