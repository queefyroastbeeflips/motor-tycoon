-- C168: WinchHelper progress text.
local load = newServer({}, nil)
local H = load("WinchHelper")
check(H.percent(40, 40) == 0, "start of pull is 0 percent")
check(H.percent(40, 10) == 75, "three quarters in")
check(H.percent(40, 0) == 100, "done is 100")
check(H.percent(40, 55) == 0, "left above start clamps to 0")
check(H.percent(nil, 5) == 0 and H.percent(0, 0) == 0, "no start is 0, no divide by zero")
check(H.title("Rope", 40, 10) == "Rope  -  10 studs to go (75%)", "title text")
check(H.title("Rope", 40, -3):find(" 0 studs") ~= nil, "negative left shows 0")

-- G146: WinchUi high-contrast UIStroke, PreferredTextSize scaling, and compact touch sizing contracts
if
	type(CLIENT_UI_SOURCES) == "table"
	and type(CLIENT_UI_SOURCES["WinchUi.client.luau"]) == "string"
then
	local winchSrc = CLIENT_UI_SOURCES["WinchUi.client.luau"]
	check(
		string.find(winchSrc, "addStroke", 1, true) ~= nil
			and string.find(winchSrc, "panelStroke", 1, true) ~= nil
			and string.find(winchSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(winchSrc, "compactTouch", 1, true) ~= nil,
		"G146: WinchUi wires high-contrast strokes, PreferredTextSize listener, and compactTouch sizing"
	)
end
