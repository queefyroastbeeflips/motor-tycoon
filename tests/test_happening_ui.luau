-- C153: happening banner text
local load = newServer({}, nil)
local H = load("HappeningHelper")
local now = 1000000
check(
	H.bannerText(nil, "x", now + 100, now) == nil and H.bannerText("", "x", nil, now) == nil,
	"none published"
)
check(
	H.bannerText("Storm Week", "Wild.", now + 3 * 86400 - 5, now)
		== "Storm Week - 3 days left. Wild.",
	tostring(H.bannerText("Storm Week", "Wild.", now + 3 * 86400 - 5, now))
)
check(H.bannerText("Storm Week", nil, now + 600, now) == "Storm Week - ends today", "last day")
check(H.bannerText("Storm Week", nil, nil, now) == "Storm Week", "no end time")
check(H.daysLeft(now - 50, now) == 0, "past")
