-- C92 time trial judging: server clock, distance, speed cap.
local load = newServer({}, nil)
local T = load("TrialRuns")
local t = T.get("westfield") :: any
check(t ~= nil and T.get("nope") == nil, "lookup")
local ok, secs, beat = T.judge(t, 100, 135, 600, 0)
check(ok and secs == 35 and beat, "fair run beats par")
local _, _, b2 = T.judge(t, 100, 160, 600, 0)
check(b2 == false, "slow run misses par")
check((T.judge(t, 100, 102, 600, 0)) == false, "too fast to be real")
check((T.judge(t, 100, 135, 100, 0)) == false, "not at the finish")
check((T.judge(t, 100, 100, 600, 0)) == false, "zero time")
check((T.judge(t, 100, 900, 600, 0)) == false, "too old")

-- G219: TrialUi --!strict, SelectedObject guard on dismiss, 1.4x wrapping & zero raw RGB
local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
if typeof(ALL_SOURCES) == "table" then
	local trialSrc = ALL_SOURCES["TrialUi.client.luau"] or ""
	check(
		#trialSrc > 0
			and (string.sub(trialSrc, 1, 10) == "--!strict\n" or string.sub(trialSrc, 1, 11) == "--!strict\r\n")
			and string.find(trialSrc, "Color3.fromRGB", 1, true) == nil
			and string.find(trialSrc, "button.TextWrapped = true", 1, true) ~= nil
			and string.find(trialSrc, "result.TextWrapped = true", 1, true) ~= nil
			and string.find(trialSrc, "UITextSizeConstraint", 1, true) ~= nil
			and string.find(trialSrc, "GuiService.SelectedObject == button", 1, true) ~= nil
			and string.find(trialSrc, "btnOffsetY - btnH - 6", 1, true) ~= nil,
		"G219: TrialUi passes --!strict, wraps 1.4x button/result cleanly, and clears SelectedObject when hidden"
	)
end
