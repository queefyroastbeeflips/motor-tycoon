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

-- C140: reward tables are complete and add up per tier.
do
	local coinLevels = 0
	for l = 1, P.MAX_LEVEL do
		if l % 5 ~= 0 then
			coinLevels += 1
		end
	end
	check(coinLevels == 32, "32 coin levels (40 minus 8 milestones), got " .. coinLevels)
	local expectTotal = { 6400, 19200, 51200, 128000, 256000 }
	local allPay, milestoneBolts = true, true
	for t = 1, 5 do
		local sum = 0
		for l = 1, P.MAX_LEVEL do
			local coins = P.coinReward(l, t)
			sum += coins
			if l % 5 ~= 0 and coins <= 0 then
				allPay = false
			end
			if l % 5 == 0 and coins ~= 0 then
				milestoneBolts = false
			end
		end
		check(sum == expectTotal[t], "tier " .. t .. " coin total " .. sum)
	end
	check(allPay, "every non-milestone level pays coins on every tier")
	check(milestoneBolts, "milestone levels pay no coin bag")
	local free, premium = true, true
	for l, v in P.FREE_BOLTS do
		if l < 1 or l > P.MAX_LEVEL or v <= 0 or l ~= math.floor(l) then
			free = false
		end
	end
	for l, v in P.PREMIUM_BOLTS do
		if l < 1 or l > P.MAX_LEVEL or v <= 0 or l ~= math.floor(l) then
			premium = false
		end
	end
	check(free and premium, "bolt rewards sit on whole levels 1-40 and are positive")
	check(P.totalBolts(true) > P.totalBolts(false), "premium bolts exceed the free ones")
	check(P.coinReward(5, 3) == 0 and P.coinReward(0, 3) == 0, "milestone and level 0 pay no coins")
	check(
		P.coinReward(1, 99) == P.coinReward(1, 5) and P.coinReward(1, -4) == P.coinReward(1, 1),
		"tier is clamped to 1-5"
	)
end
