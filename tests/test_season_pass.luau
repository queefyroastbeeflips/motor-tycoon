-- C102 season pass rules.
local load = newServer({}, nil)
local P = load("SeasonPass")
check(P.xpForLevel(1) == 310 and P.xpForLevel(40) == 700, "xp per level")
check(P.xpToReach(40) == 20200, "20,200 XP in total")
check(
	P.levelFor(0) == 0 and P.levelFor(309) == 0 and P.levelFor(310) == 1 and P.levelFor(1e9) == 40,
	"levels"
)
check(
	P.weeksIn(100, 100) == 1 and P.weeksIn(100 + 604800, 100) == 2 and P.weeksIn(0, 100) == 1,
	"weeks in"
)
check(P.room(100, 100, 0) == 3000 and P.room(100, 100, 3500) == 0, "weekly cap")
check(P.room(100 + 604800 * 2, 100, 3000) == 6000, "late joiner catch-up")
check(
	P.grant("daily_job", 1000) == 60
		and P.grant("daily_job", 20) == 20
		and P.grant("nope", 1000) == 0,
	"grant clipped by room"
)
check(
	P.coinReward(1, 1) == 200 and P.coinReward(2, 3) == 1600 and P.coinReward(5, 1) == 0,
	"coin bags tier scaled"
)
check(P.coinReward(41, 1) == 0, "no level 41")
check(P.totalBolts(false) == 50 and P.totalBolts(true) == 450, "bolt totals match the spec")
