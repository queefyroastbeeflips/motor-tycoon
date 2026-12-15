-- C40: time-gated wreck clock rules (Config/WreckClock, used by NightWreckService and RadioWreckService).
local load = newServer({}, nil)
local C = load("WreckClock")
check(
	C.isNight(20) and C.isNight(23.9) and C.isNight(0) and C.isNight(4.99),
	"night is 20:00 to 05:00"
)
check(not C.isNight(5) and not C.isNight(12) and not C.isNight(19.99), "day is not night")
check(C.inRadioWindow(2.5) and C.inRadioWindow(3.49), "radio window is 2:30 to 3:30")
check(
	not C.inRadioWindow(2.49) and not C.inRadioWindow(3.5) and not C.inRadioWindow(12),
	"outside the radio window"
)
for h = 0, 24, 0.25 do
	check(not C.inRadioWindow(h) or C.isNight(h), "the radio window is always inside the night")
end
