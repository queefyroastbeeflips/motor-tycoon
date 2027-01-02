-- Combo (LAUNCH_SPECS L1): steps inside the window add up, a gap resets, the first step is 1.
local load = newServer({}, nil)
local Combo = load("Combo")

check(Combo.nextCount(0, nil, 5) == 1, "the first step is x1")
check(Combo.nextCount(3, 10, 10 + Combo.WINDOW) == 4, "a step at the window edge still counts")
check(Combo.nextCount(9, 10, 10 + Combo.WINDOW + 0.1) == 1, "a gap resets the combo")
local c, last = 0, nil
for i = 1, Combo.CAP do
	c = Combo.nextCount(c, last, i * 2)
	last = i * 2
end
check(c == Combo.CAP, "ten quick steps reach the cap")

-- G220: Combo & Celebrate live palette sync, ReducedMotion rapid cleanup & zero raw RGB
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if typeof(CLIENT_SOURCES) == "table" then
	local comboSrc = CLIENT_SOURCES["Combo.client.luau"] or ""
	check(
		#comboSrc > 0
			and string.find(comboSrc, "Color3.fromRGB", 1, true) == nil
			and string.find(comboSrc, "applyPalette()", 1, true) ~= nil
			and string.find(comboSrc, "cleanupReducedMotion", 1, true) ~= nil
			and string.find(comboSrc, 'GetAttributeChangedSignal("Setting_reducedMotion")', 1, true) ~= nil
			and string.find(
					comboSrc,
					'GetPropertyChangedSignal("ReducedMotionEnabled")',
					1,
					true
				)
				~= nil,
		"G220: Combo syncs live palette, handles ReducedMotion cleanup, and uses zero raw RGB"
	)
end
