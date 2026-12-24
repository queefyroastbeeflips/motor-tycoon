-- Offline unit & UI contract checks for WeeklyBoardHelper, WeeklyBoard, CarShowBoard, and TownPerks (G65).
local load = newServer({}, nil)
local Helper = load("WeeklyBoardHelper")
local Strings = load("Strings")

-- 1. Parsing encoded "Name:value|Name:value" rows.
local rows = Helper.parseEncodedRows("Alice:1240|Bob:980|Charlie:750|Dana:600")
check(#rows == 4, "parses 4 encoded leaderboard rows")
check(
	rows[1].rank == 1 and rows[1].name == "Alice" and rows[1].value == "1240",
	"first row rank/name/value"
)
check(rows[4].rank == 4 and rows[4].name == "Dana", "fourth row parsed")

check(#Helper.parseEncodedRows(nil) == 0, "nil input returns empty list")
check(#Helper.parseEncodedRows("") == 0, "empty input returns empty list")
check(#Helper.parseEncodedRows("bad|also_bad") == 0, "malformed entries ignored")

local capped = Helper.parseEncodedRows("A:1|B:2|C:3|D:4", 2)
check(#capped == 2 and capped[2].name == "B", "maxRows caps output length")

-- 2. Trophy prefixes & section formatting.
check(Helper.trophyPrefix(1) == "[1] ", "rank 1 trophy prefix")
check(Helper.trophyPrefix(2) == "[2] ", "rank 2 trophy prefix")
check(Helper.trophyPrefix(3) == "[3] ", "rank 3 trophy prefix")
check(Helper.trophyPrefix(4) == "4. ", "rank 4 numbered prefix")

local haulSec = Helper.formatSection("Top Haulers", "Alice:1240|Bob:980", " kg", 5)
check(
	string.find(haulSec, "[1] Alice - 1240 kg", 1, true) ~= nil
		and string.find(haulSec, "[2] Bob - 980 kg", 1, true) ~= nil,
	"formatSection formats trophy ranks and units"
)

-- 3. Combined WeeklyBoard text (hidden when flags off, renders active feeds when present).
check(Helper.buildWeeklyText(nil, nil, nil) == "", "empty when all attributes missing")
check(Helper.buildWeeklyText("", "", "") == "", "empty when all attributes blank")

local combined = Helper.buildWeeklyText("1. Alice - $4,000", "Bob:900", "Carl:12")
check(
	string.find(combined, Strings.t("WEEKLY_BOARD_TITLE"), 1, true) ~= nil
		and string.find(combined, "[1] Bob - 900 kg", 1, true) ~= nil
		and string.find(combined, "[1] Carl - 12 rescues", 1, true) ~= nil,
	"buildWeeklyText combines WeeklyBoard, WeeklyHaulTop, and WeeklyRescueTop"
)

-- 4. Minimap right-dock clearance across short, phone, and desktop viewports.
check(
	Helper.rightDockTopY(360, true) >= 14 + 100 + 30,
	"short landscape docks below 100 px minimap"
)
check(Helper.rightDockTopY(640, true) >= 14 + 120 + 30, "phone portrait docks below 120 px minimap")
check(Helper.rightDockTopY(1080, false) >= 14 + 170 + 30, "desktop docks below 170 px minimap")

-- 5. Client script wiring checks (UI contracts, zero direct TweenService).
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

if type(CLIENT_SOURCES) == "table" then
	for _, fname in
		{
			"WeeklyBoard.client.luau",
			"CarShowBoard.client.luau",
			"TownPerks.client.luau",
			"GoalsBoard.client.luau",
			"TrialUi.client.luau",
		}
	do
		local src = CLIENT_SOURCES[fname]
		check(typeof(src) == "string" and #src > 0, fname .. " present")
		if src then
			check(
				string.find(src, "TweenService", 1, true) == nil,
				fname .. " does not directly reference TweenService"
			)
		end
	end

	local wb = CLIENT_SOURCES["WeeklyBoard.client.luau"] or ""
	check(
		string.find(wb, "WeeklyHaulTop", 1, true) ~= nil
			and string.find(wb, "WeeklyRescueTop", 1, true) ~= nil
			and string.find(wb, "rightDockTopY", 1, true) ~= nil,
		"WeeklyBoard wires WeeklyHaulTop, WeeklyRescueTop, and minimap dock offset"
	)

	local tp = CLIENT_SOURCES["TownPerks.client.luau"] or ""
	check(string.find(tp, "UiKit.enforce", 1, true) ~= nil, "TownPerks calls UiKit.enforce")
end
