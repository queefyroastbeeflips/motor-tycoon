-- C110: SkillsHelper rows from the real SkillRanks config.
local load = newServer({}, nil)
local S = load("SkillRanks")
local H = load("SkillsHelper")
local rows = H.rows(S, { salvage = 300, hauling = 0, processing = -5, exploring = 80 })
check(#rows == 4, "four skills")
check(rows[1].rank == 2 and rows[1].title == "Salvager II", "salvage rank from count")
check(rows[1].nextText == "300 / 1,000", "next text")
check(rows[2].rank == 0 and rows[2].progress == 0, "empty skill")
check(rows[3].count == 0, "negative count reads as 0")
check(rows[4].maxed and rows[4].nextText == "Max rank" and rows[4].progress == 1, "max rank")
check(rows[4].perkText == "+2.5% faster off-road", rows[4].perkText)
check(#H.rows(S, {}) == 4, "missing counts are fine")

-- C146: top skill line
local t1 = H.rows(S, { salvage = 300, hauling = 0, processing = 10, exploring = 10 })
check(H.topLine(S, t1) == "Top skill: Salvager II - 700 more for Salvager III", H.topLine(S, t1))
check(H.topLine(S, H.rows(S, {})) == "", "no counts, no line")
check(
	H.topLine(S, H.rows(S, { exploring = 80, salvage = 300 })):find("max rank") ~= nil,
	"max rank state"
)

-- C149: rank-up toast text
check(
	H.rankUpText(S, "salvage", 1, 2) == "Rank up: " .. S.title(S.get("salvage"), 2),
	tostring(H.rankUpText(S, "salvage", 1, 2))
)
check(H.rankUpText(S, "salvage", nil, 2) == nil, "join value ignored")
check(
	H.rankUpText(S, "salvage", 2, 2) == nil and H.rankUpText(S, "salvage", 3, 2) == nil,
	"no change or drop"
)
check(H.rankUpText(S, "nope", 1, 2) == nil, "unknown skill")
