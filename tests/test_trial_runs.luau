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
