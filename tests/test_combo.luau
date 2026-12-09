-- Combo (LAUNCH_SPECS L1): steps inside the window add up, a gap resets, the first step is 1.
local load = newServer({}, nil)
local Combo = load("Combo")

check(Combo.nextCount(0, nil, 5) == 1, "the first step is x1")
check(Combo.nextCount(3, 10, 10 + Combo.WINDOW) == 4, "a step at the window edge still counts")
check(Combo.nextCount(9, 10, 10 + Combo.WINDOW + 0.1) == 1, "a gap resets the combo")
local c, last = 0, nil :: number?
for i = 1, Combo.CAP do
	c = Combo.nextCount(c, last, i * 2)
	last = i * 2
end
check(c == Combo.CAP, "ten quick steps reach the cap")
