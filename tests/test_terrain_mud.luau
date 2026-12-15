-- Terrain mud rules (claude C41): patch bounds, weather scale, speed factor clamping, patches not overlapping.
local load = newServer({}, nil)
local T = load("Terrain")

check(T.inMud(45, 120) and T.inMud(-90, 110) and T.inMud(-20, 250), "patch centers are mud")
check(T.inMud(45 + 40, 120) and not T.inMud(45 + 40.1, 120), "edge is inclusive, just past is dry")
check(not T.inMud(0, 0), "spawn area is dry")
check(not T.inMud(45 + 50, 120) and T.inMud(45 + 50, 120, 1.5), "weather scale grows a patch")
check(not T.inMud(0 / 0, 0), "NaN is dry")
check(not T.inMud(math.huge, math.huge), "infinity is dry")
check(T.inMud(45 + 20, 120, 0) == false, "scale 0 shrinks the patch to nothing")

check(T.mudSpeedFactor(0) == T.MUD_BASE_TRACTION, "offRoad 0 keeps base traction")
check(T.mudSpeedFactor(1) == 1, "offRoad 1 keeps full speed")
check(
	T.mudSpeedFactor(-5) == T.MUD_BASE_TRACTION and T.mudSpeedFactor(9) == 1,
	"out of range offRoad is clamped"
)
check(T.mudSpeedFactor(0.5) > T.mudSpeedFactor(0.2), "more offRoad is never slower")

for i, a in T.mudPatches do
	check(a.width > 0 and a.depth > 0, a.name .. " has size")
	for j, b in T.mudPatches do
		if i < j then
			local overlap = math.abs(a.x - b.x) < (a.width + b.width) / 2
				and math.abs(a.z - b.z) < (a.depth + b.depth) / 2
			check(not overlap, a.name .. " and " .. b.name .. " do not overlap")
		end
	end
end
