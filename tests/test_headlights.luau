-- Headlights, dust and engine note (LAUNCH_SPECS L3): pure rules.
local load = newServer({}, nil)
local H = load("Headlights")

check(
	H.isNight(19) and H.isNight(2) and not H.isNight(12) and not H.isNight(H.DAWN),
	"night is dusk to dawn"
)
check(H.autoState(20, nil, true) == true, "auto truck lights on at night")
check(H.autoState(12, nil, true) == false, "auto truck lights off by day")
check(H.autoState(20, false, true) == nil, "a manual toggle leaves them alone")
check(H.autoState(20, nil, false) == nil, "owner turned auto lights off")
check(H.dustKind("Sand", 30) == "dust" and H.dustKind("Mud", 30) == "mud", "soft ground")
check(H.dustKind("Asphalt", 30) == nil, "no dust on the road")
check(H.dustKind("Sand", 5) == nil, "no dust when slow")
check(
	H.enginePitchFactor(0, 100) == 1 and math.abs(H.enginePitchFactor(100, 100) - 0.92) < 1e-9,
	"engine note"
)
check(
	math.abs(H.enginePitchFactor(500, 100) - 0.92) < 1e-9 and H.enginePitchFactor(5, 0) == 1,
	"clamped, no capacity"
)
