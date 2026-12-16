-- C73 radio clues: compass, nearest place, distance words, no digits, rare weeks.
local load = newServer({}, nil)
local C = load("RadioClues")
local places = {
	{ name = "Grain Silo", x = 0, z = 0 },
	{ name = "Water Tower", x = 1000, z = 0 },
}
check(C.compass(10, 0) == "east" and C.compass(0, 10) == "north", "east and north")
check(C.compass(-10, 0) == "west" and C.compass(0, -10) == "south", "west and south")
check(C.compass(10, 10) == "north-east" and C.compass(-10, -10) == "south-west", "diagonals")
local near = C.nearest(900, 5, places)
check(near ~= nil and near.name == "Water Tower", "nearest place wins")
check(C.nearest(0, 0, {}) == nil, "no places gives nil")
check(C.distanceWord(10) == "right by" and C.distanceWord(100) == "a short walk", "close words")
check(C.distanceWord(200) == "a fair way" and C.distanceWord(900) == "out past", "far words")
local text = C.clue(-100, -100, places, false)
check(text:find("south%-west of the Grain Silo") ~= nil, "clue names direction and place: " .. text)
check(text:find("%d") == nil, "clue has no digits")
check(C.clue(10, 10, places, false):find("right by the Grain Silo") ~= nil, "close clue")
check(C.clue(0, 0, {}, false):find("open country") ~= nil, "empty places still answers")
check(
	C.clue(-100, -100, places, true) ~= C.clue(-100, -100, places, false),
	"rare clue sounds different"
)
local rare = 0
for w = 1, 50 do
	if C.isRare(w) then
		rare += 1
	end
end
check(rare == 10, "one week in five is rare")
check(C.isRare(7) == C.isRare(7), "rare is deterministic")
-- C122: Dustbowl lines are plain: six, unique, digit-free, stable per week.
check(#C.DUSTBOWL == 6, "six dustbowl lines")
local seen = {}
for _, line in C.DUSTBOWL do
	check(line:find("%d") == nil, "no digits in a dustbowl line")
	check(not seen[line], "dustbowl lines are unique")
	seen[line] = true
end
check(
	C.dustbowlLine(3) == C.dustbowlLine(3) and C.dustbowlLine(0) ~= C.dustbowlLine(1),
	"dustbowl line follows the week"
)

-- C127b: the rumour rides on every third week only.
check(
	C.dustbowlWeek(0) and C.dustbowlWeek(3) and not C.dustbowlWeek(1) and not C.dustbowlWeek(2),
	"every third week"
)
