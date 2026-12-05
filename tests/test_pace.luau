-- Pace: time is shared out between loops, bonuses take none, and the 2x comparison waits for enough data.
local load = newServer({}, nil)
local Pace = load("Pace")

local state = Pace.new(1000)
Pace.earn(state, "codex", 500, 1010)
check(state.bonus == 500 and state.firstPay == nil, "a bonus is not a loop payment")
Pace.spend(state, 1030)
Pace.spend(state, 1090)
check(state.firstBuy == 30, "first purchase time is kept")

Pace.earn(state, "sell", 100, 1060)
check(state.firstPay == 60, "first pay counts from joining, bonuses do not reset the clock")
Pace.earn(state, "sell", 100, 1120)
Pace.earn(state, "sell", 100, 1240)
local rows = Pace.rows(state)
check(#rows == 1 and rows[1].loop == "materials", "one loop")
check(rows[1].coins == 300 and rows[1].minutes == 4 and rows[1].perMinute == 75, "rate")
check(rows[1].enough, "three payments over four minutes is enough")
check(Pace.spread(rows) == nil, "one loop has no spread")

Pace.earn(state, "recovery", 80, 1300)
Pace.earn(state, "event", 50, 1360)
Pace.earn(state, "rush", 50, 1420)
rows = Pace.rows(state)
local seconds = 0
for _, row in rows do
	seconds += row.minutes * 60
end
check(math.abs(seconds - 420) < 1e-6, "loop times add up to time played")
check(Pace.spread(rows) == nil, "thin loops are not compared")

for i = 1, 3 do
	Pace.earn(state, "recovery", 400, 1420 + i * 60)
end
rows = Pace.rows(state)
check(rows[1].loop == "recovery", "best first")
local spread = Pace.spread(rows)
check(spread ~= nil and spread > Pace.TARGET_SPREAD, "recovery beats materials by more than 2x")

local idle = Pace.new(0)
Pace.earn(idle, "sell", 10, 100000)
check(idle.loops.materials.seconds == Pace.IDLE_CAP, "idle time is capped")
local burst = Pace.new(0)
Pace.earn(burst, "sell", 10, 0)
check(Pace.rows(burst)[1].perMinute == 600, "no divide by zero")
