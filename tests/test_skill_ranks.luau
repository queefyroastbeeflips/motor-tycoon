-- C98 skill ranks: thresholds, perk cap, titles, progress.
local load = newServer({}, nil)
local S = load("SkillRanks")
local sal = S.get("salvage") :: any
check(S.rank(sal, 0) == 0 and S.rank(sal, 49) == 0 and S.rank(sal, 50) == 1, "first rank at 50")
check(S.rank(sal, 12000) == 5 and S.rank(sal, 99999) == 5, "max rank 5")
local haul = S.get("hauling") :: any
check(S.rank(haul, 250000) == 3, "hauling rank 3")
check(
	S.perkFraction(5) == 0.025 and S.perkFraction(9) == 0.025 and S.perkFraction(-1) == 0,
	"perk capped at 2.5%"
)
local total = 0
for _, s in S.SKILLS do
	total += S.perkFraction(S.rank(s, 1e9))
end
check(math.abs(total - 0.1) < 1e-9, "all four at max is 10%")
check(S.title(sal, 3) == "Salvager III" and S.title(sal, 0) == "Salvager", "titles")
check(S.progress(sal, 25) == 0.5 and S.progress(sal, 12000) == 1, "progress")
check(#S.SKILLS == 4, "four skills")
