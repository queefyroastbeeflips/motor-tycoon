-- C114: LegacyHelper text from the real Legacy and LegendContract config.
local load = newServer({}, nil)
local Legacy = load("Legacy")
local LC = load("LegendContract")
local H = load("LegacyHelper")
check(
	string.find(H.starsLine(Legacy, 0), "first star", 1, true) ~= nil,
	"zero stars shows how to earn one"
)
check(
	string.find(H.starsLine(Legacy, 7), "next milestone 10", 1, true) ~= nil,
	"next milestone after 7 is 10"
)
check(string.find(H.starsLine(Legacy, 60), "top milestone", 1, true) ~= nil, "past last milestone")
check(string.find(H.starsLine(Legacy, "x"), "0", 1, true) ~= nil, "bad input reads as zero")
check(
	string.find(H.briefing(LC, false, 0, 0, 0), "No Ironworks Teardown", 1, true) ~= nil,
	"closed briefing"
)
local b = H.briefing(LC, true, 12, 1000 + 125, 1000)
check(string.find(b, "12 / 60", 1, true) ~= nil and string.find(b, "2 min 05 s", 1, true) ~= nil, b)
check(
	string.find(H.briefing(LC, true, 999, 0, 50), "60 / 60", 1, true) ~= nil,
	"steps clamped, time not negative"
)
check(H.result("1|8|1200") == "Teardown finished: your steps 8, paid $1200", H.result("1|8|1200"))
check(string.find(H.result("0|3|50"), "timed out", 1, true) ~= nil, "timed out wording")
check(H.result(nil) == "" and H.result("junk") == "", "bad result is empty")
