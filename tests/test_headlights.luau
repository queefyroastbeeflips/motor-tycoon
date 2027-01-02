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

-- G226: Headlights.client.luau uses live palette beam/dust helpers, wraps button text at 1.4x, and removes raw Color3.fromRGB
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local src = CLIENT_SOURCES["Headlights.client.luau"] or ""
	check(
		#src > 0
			and string.find(src, "Color3.fromRGB", 1, true) == nil
			and string.find(src, "beamColor()", 1, true) ~= nil
			and string.find(src, "dustColor(kind)", 1, true) ~= nil
			and string.find(src, "button.TextWrapped = true", 1, true) ~= nil,
		"G226: Headlights eliminates raw Color3.fromRGB literals via beamColor()/dustColor() and enables TextWrapped"
	)
end
