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

-- G80: LegacyStars badge formatting for nameplates, yard signs, and leaderboards
check(
	H.starBadge(0) == "" and H.starBadge(nil) == "" and H.starBadge(-2) == "",
	"zero/bad stars omit badge"
)
check(H.starBadge(4.9) == "[\u{2605}4]", "positive stars format compact star badge")
check(H.formatNameplate("Parker", 0) == "Parker", "0-star nameplate keeps base display name")
check(
	H.formatNameplate("Parker", 3) == "Parker [\u{2605}3]",
	"3-star nameplate appends LegacyStars badge"
)
check(H.formatYardSign("Parker's Yard", 0) == "Parker's Yard", "0-star yard sign keeps base text")
check(
	H.formatYardSign("Parker's Yard", 5) == "Parker's Yard [\u{2605}5]",
	"5-star yard sign appends LegacyStars badge"
)
