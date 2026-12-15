-- C95 happenings calendar: pure, date driven.
local load = newServer({}, nil)
local H = load("Happenings")
-- Monday 2026-12-14 00:00 UTC = 1797206400
local mon = 1797206400
check(H.secondsLeft(mon) == H.WEEK, "a Monday midnight starts a full week")
check(H.secondsLeft(mon + H.WEEK - 1) == 1, "last second of the week")
check(H.week(mon) == H.week(mon + H.WEEK - 1), "same week all week")
check(H.week(mon + H.WEEK) == H.week(mon) + 1, "next Monday is a new week")
check(H.current(mon).id ~= H.current(mon + H.WEEK).id, "theme changes each week")
local seen = {}
for i = 0, #H.THEMES - 1 do
	seen[H.current(mon + i * H.WEEK).id] = true
end
local count = 0
for _ in seen do
	count += 1
end
check(count == #H.THEMES, "every theme comes up in a full cycle")
check(H.current(mon + 5).id == H.current(mon).id, "same theme for every server on the same day")
