-- C131: toast text is shown for real gains only.
local load = newServer({}, nil)
local H = load("PassHelper")
check(H.toastText(25) == "+25 pass XP", "gain text")
check(H.toastText(2.9) == "+2 pass XP", "fraction floors")
check(H.toastText(0) == nil and H.toastText(-5) == nil, "no text for zero or negative")
check(H.toastText(0 / 0) == nil and H.toastText(math.huge) == nil, "no text for NaN or inf")
