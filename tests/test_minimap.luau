-- Minimap (LAUNCH_SPECS L5): north-up projection, far things on the rim, at most 30 dots, nearest first.
local load = newServer({}, nil)
local Minimap = load("Minimap")

local x, y, rim = Minimap.place(0, 0, 170)
check(x == 0 and y == 0 and not rim, "the player is the centre")
x, y, rim = Minimap.place(0, 150, 170)
check(
	math.abs(x) < 1e-9 and math.abs(y + 42.5) < 1e-9 and not rim,
	"north is up, half range is half radius"
)
x, y, rim = Minimap.place(150, 0, 170)
check(math.abs(x - 42.5) < 1e-9 and not rim, "east is right")
x, y, rim = Minimap.place(3000, 0, 170)
check(
	rim and math.abs(x - (85 - Minimap.RIM)) < 1e-9 and math.abs(y) < 1e-9,
	"far east sits on the rim"
)
x, y, rim = Minimap.place(-3000, -3000, 120)
check(
	rim and x < 0 and y > 0 and math.abs(math.sqrt(x * x + y * y) - (60 - Minimap.RIM)) < 1e-9,
	"far south-west on the rim"
)

check(math.abs(Minimap.heading(0, 1)) < 1e-9, "facing north is 0")
check(math.abs(Minimap.heading(1, 0) - 90) < 1e-9, "facing east is 90")

local points = {}
for i = 1, 50 do
	table.insert(points, { d = i * 5 })
end
table.insert(points, { d = 1000 })
local near = Minimap.nearest(points, function(p)
	return p.d
end)
check(#near == Minimap.MAX_DOTS, "at most 30 dots")
check(near[1].d == 5 and near[30].d == 150, "nearest first")
local few = Minimap.nearest({ { d = 400 }, { d = 10 } }, function(p)
	return p.d
end)
check(#few == 1 and few[1].d == 10, "out of range dropped")

-- C67: HiddenBarn BarnReady ping & reduced-motion pulse contract
local MapZones = load("MapZones")
check(MapZones.pinPulseScale(0.25, true) == 1, "reduced motion clamps barn pulse scale to 1")
local minPulse, maxPulse = math.huge, -math.huge
for step = 0, 20 do
	local s = MapZones.pinPulseScale(step * 0.1, false)
	minPulse = math.min(minPulse, s)
	maxPulse = math.max(maxPulse, s)
end
check(
	minPulse >= 0.899 and maxPulse <= 1.101 and maxPulse > minPulse,
	"barn pulse animates smoothly within [0.9, 1.1]"
)

local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local src = CLIENT_SOURCES["Minimap.client.luau"]
	check(src ~= nil, "Minimap.client.luau present in CLIENT_UI_SOURCES")
	check(string.find(src, 'marker("Barn"', 1, true) ~= nil, "Minimap creates Barn marker")
	check(string.find(src, "BarnScale", 1, true) ~= nil, "Minimap attaches BarnScale UIScale")
	check(
		string.find(src, 'GetAttribute("BarnReady")', 1, true) ~= nil,
		"Minimap reads player BarnReady attribute"
	)
	check(
		string.find(src, 'FindFirstChild("HiddenBarn")', 1, true) ~= nil,
		"Minimap looks up HiddenBarn in Workspace"
	)
	check(
		string.find(src, 'IsA("Folder")', 1, true) ~= nil,
		"Minimap resolves position for Folder-based HiddenBarn"
	)
	check(
		string.find(src, "MapZones.barnPinPosition", 1, true) ~= nil,
		"Minimap delegates Barn ping gating and resolution to MapZones.barnPinPosition"
	)
	check(
		string.find(src, "MapZones.pinPulseScale(os.clock(), isReducedMotion())", 1, true) ~= nil,
		"Minimap pulses Barn marker respecting isReducedMotion()"
	)
	check(
		string.find(src, 'marker("Rescue_"', 1, true) ~= nil
			and string.find(src, "MapZones.rescuePositions", 1, true) ~= nil,
		"Minimap wires Rescue_ markers via MapZones.rescuePositions"
	)
	check(
		string.find(src, 'FindFirstChild("Winching")', 1, true) ~= nil
			and string.find(src, 'GetAttribute("WinchActive")', 1, true) ~= nil,
		"Minimap reads Workspace.Winching and ReplicatedStorage WinchActive"
	)
end
