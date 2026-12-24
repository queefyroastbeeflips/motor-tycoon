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
	check(
		string.find(src, 'GetPropertyChangedSignal("ViewportSize")', 1, true) ~= nil
			and string.find(src, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil,
		"Minimap watches CurrentCamera and ViewportSize changes"
	)
	check(
		string.find(src, "MapZones.minimapClearance", 1, true) ~= nil
			and string.find(src, "MapZones.clampedMinimapOffset", 1, true) ~= nil,
		"Minimap uses MapZones.minimapClearance and clampedMinimapOffset"
	)
	check(
		string.find(src, "positionPinDistBadge", 1, true) ~= nil
			and string.find(src, "applyMarkerScale", 1, true) ~= nil,
		"Minimap repositions PinDistanceBadge and scales markers on size change"
	)
	check(
		string.find(src, "zoneLabel.TextSize = 10", 1, true) ~= nil,
		"Minimap ZoneLabel uses >= 10 px legible text"
	)
	check(
		string.find(src, "TweenService", 1, true) == nil,
		"Minimap.client.luau does not directly reference TweenService"
	)
end

-- G85: pure minimap chrome clearance across 100 / 120 / 170 sizes
for _, sizePx in { 100, 120, 170 } do
	local clearance = MapZones.minimapClearance(sizePx)
	check(clearance.size == sizePx, "minimapClearance preserves size " .. sizePx)
	local radius = 7

	-- South-rim marker must stay clear of ZoneBadge
	local sx, sy = MapZones.clampedMinimapOffset(0, sizePx * 0.5 - 7, sizePx, radius, {
		showFrontierDot = true,
	})
	local zb = clearance.zoneBadge
	local hitsZone = math.abs(sx - zb.x) < zb.width * 0.5 + radius
		and math.abs(sy - zb.y) < zb.height * 0.5 + radius
	check(not hitsZone, "south-rim marker cleared away from ZoneBadge at size " .. sizePx)
	check(
		math.sqrt(sx * sx + sy * sy) <= sizePx * 0.5 - 7 + 0.01,
		"adjusted south marker stays inside rim at size " .. sizePx
	)

	-- North-west rim marker must stay clear of FrontierAlertDot when visible
	local rimOffset = math.floor(sizePx * 0.146)
	local fx = -sizePx * 0.5 + rimOffset
	local fy = -sizePx * 0.5 + rimOffset
	local nx, ny = MapZones.clampedMinimapOffset(fx, fy, sizePx, radius, {
		showFrontierDot = true,
	})
	local distFrontier = math.sqrt((nx - fx) * (nx - fx) + (ny - fy) * (ny - fy))
	check(
		distFrontier >= clearance.frontierDot.radius + radius + 1.5,
		"north-west marker avoids FrontierAlertDot at size " .. sizePx
	)

	-- Clear east marker keeps exact offset
	local ex, ey = MapZones.clampedMinimapOffset(sizePx * 0.25, 0, sizePx, radius, {
		showFrontierDot = true,
	})
	check(
		math.abs(ex - sizePx * 0.25) < 1e-6 and math.abs(ey) < 1e-6,
		"unobstructed marker keeps exact position at size " .. sizePx
	)
end
