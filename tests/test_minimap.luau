-- Minimap (LAUNCH_SPECS L5): north-up projection, far things on the rim, at most 30 dots, nearest first.
local load = newServer({}, nil)
local Minimap = load("Minimap")

check(Minimap.diameter(1920, 1080, false) == Minimap.SIZE_PC, "roomy desktop uses the large map")
check(Minimap.diameter(390, 844, false) == Minimap.SIZE_PHONE, "narrow windows use the compact map")
check(Minimap.diameter(1200, 900, true) == Minimap.SIZE_PHONE, "touch retains room for gameplay")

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
