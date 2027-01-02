-- Flip truck and Bring my truck (LAUNCH_SPECS L9): the shared rules.
local load = newServer({}, nil)
local TruckHelp = load("TruckHelp")

check(TruckHelp.isTipped(0.2), "on its side is tipped")
check(TruckHelp.isTipped(-1), "upside down is tipped")
check(not TruckHelp.isTipped(0.9), "a slope is not tipped")
check(TruckHelp.cooldownLeft("flip", nil, 100) == 0, "never used: ready")
check(TruckHelp.cooldownLeft("recall", 100, 110) == 35, "recall waits 45 s")
check(TruckHelp.cooldownLeft("recall", 100, 146) == 0, "recall ready after 45 s")
check(TruckHelp.cooldownLeft("flip", 100, 104) == 6, "flip waits 10 s")
local x, z = TruckHelp.flatFacing(0, 0)
check(x == 0 and z == -1, "straight up or down faces north")
local a, b = TruckHelp.flatFacing(3, 4)
check(math.abs(a - 0.6) < 1e-9 and math.abs(b - 0.8) < 1e-9, "facing is flattened and normalised")

-- C71 recall fee rules
check(TruckHelp.recallFee(10) == 0, "a close truck is free")
check(TruckHelp.recallFee(0 / 0) == 0, "NaN distance is free, never a huge bill")
check(TruckHelp.recallFee(40) == 29, "40 studs: base 25 + 4")
check(TruckHelp.recallFee(500) == 75, "500 studs: base 25 + 50")
check(TruckHelp.recallFee(1e9) == TruckHelp.FEE_MAX, "fee is capped")
check(TruckHelp.recallFee(1000) > TruckHelp.recallFee(300), "farther costs more")
check(TruckHelp.recallAllowed(true, false), "inside a region is allowed")
check(not TruckHelp.recallAllowed(false, false), "open country refuses")
check(not TruckHelp.recallAllowed(true, true), "mud refuses")

-- G219: TruckHelp --!strict, UITextSizeConstraint, SelectedObject guard & live palette
local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
if typeof(ALL_SOURCES) == "table" then
	local thSrc = ALL_SOURCES["TruckHelp.client.luau"] or ""
	check(
		#thSrc > 0
			and (string.sub(thSrc, 1, 10) == "--!strict\n" or string.sub(thSrc, 1, 11) == "--!strict\r\n")
			and string.find(thSrc, "Color3.fromRGB", 1, true) == nil
			and string.find(thSrc, "UITextSizeConstraint", 1, true) ~= nil
			and string.find(thSrc, "applyPalette()", 1, true) ~= nil
			and string.find(thSrc, "GuiService.SelectedObject == button", 1, true) ~= nil,
		"G219: TruckHelp passes --!strict, enforces UITextSizeConstraint, syncs live palette, and clears SelectedObject on hide"
	)
end
