-- Run the real road spline and clearance code with a small Vector3 stand-in.
local vector = {}
local function new(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, vector)
end

vector.__add = function(a, b)
	return new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
vector.__sub = function(a, b)
	return new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
vector.__mul = function(a, b)
	return new(a.X * b, a.Y * b, a.Z * b)
end
vector.__index = function(v, key)
	if key == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	end
	if key == "Unit" then
		return v * (1 / v.Magnitude)
	end
	if key == "Dot" then
		return function(a, b)
			return a.X * b.X + a.Y * b.Y + a.Z * b.Z
		end
	end
	if key == "Lerp" then
		return function(a, b, fraction)
			return a + (b - a) * fraction
		end
	end
	error("unsupported vector member " .. key)
end
Vector3.new = new

local load = newServer({})
local Roads = load("Roads")
local Sites = load("EventSites")
local truckRadius = math.sqrt(7 * 7 + 16 * 16) / 2
check(not Roads.inCorridor(Sites.cargoSpill, truckRadius + 2), "truck clears the closest road")
check(#Sites.crateOffsets == 8 and #Sites.wreckOffsets == 3, "event salvage counts stay the same")

for _, offset in Sites.crateOffsets do
	check(not Roads.inCorridor(Sites.cargoSpill + offset, 8), "crate stays on its planned spot")
	check(math.abs(offset.X) >= 10, "crate stays outside the truck footprint")
end
for _, offset in Sites.wreckOffsets do
	check(not Roads.inCorridor(Sites.highwayPileup + offset, 8), "wreck stays on its planned spot")
end
