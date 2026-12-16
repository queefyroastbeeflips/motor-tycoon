-- C106 server health rules.
local load = newServer({}, nil)
local H = load("ServerHealth")
check(H.fixMoney(-1) == 0 and H.fixMoney(0 / 0) == 0 and H.fixMoney("x") == 0, "bad cash goes to 0")
check(
	H.fixMoney(1e13) == H.MAX_MONEY and H.fixMoney(5000) == nil,
	"huge cash clamped, normal untouched"
)
local bad = H.badInventory({ a = 3, b = -2, c = 0 / 0, d = "x" })
table.sort(bad)
check(#bad == 3 and bad[1] == "b" and bad[2] == "c" and bad[3] == "d", "bad inventory ids")
local u: any = {}
for i = 1, 201 do
	u["vehicle_" .. i] = true
end
check(
	H.vehicleCountBad(u, "vehicle_") and not H.vehicleCountBad({ vehicle_a = true }, "vehicle_"),
	"vehicle count"
)
check(
	H.stuck(nil, 1000) == false and H.stuck(800, 1000) == true and H.stuck(950, 1000) == false,
	"stuck flag"
)
