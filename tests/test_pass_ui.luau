-- C112: PassHelper rows and text from the real SeasonPass config.
local load = newServer({}, nil)
local P = load("SeasonPass")
local H = load("PassHelper")
local xp = P.xpToReach(6)
local rows = H.rows(P, xp, 2, false, "f1,f2")
check(#rows == P.MAX_LEVEL, "one row per level")
check(rows[1].free.state == "claimed" and rows[3].free.state == "ready", "claimed and ready")
check(rows[7].free.state == "locked", "unreached level locked")
check(rows[3].premium.state == "premium", "no pass shows needs pass")
check(H.rows(P, xp, 2, true, "")[3].premium.state == "ready", "owner can claim premium")
check(H.rows(P, xp, 2, true, "p3")[3].premium.state == "claimed", "premium claimed")
check(rows[1].free.coins == P.coinReward(1, 2) and rows[1].free.text:find("%$") ~= nil, "coin text")
check(rows[5].free.coins == 0, "milestone level has no coin bag")
check(
	H.progress(P, 0) == 0 and H.progress(P, P.xpToReach(P.MAX_LEVEL) + 99999) == 1,
	"progress ends"
)
local mid = H.progress(P, P.xpToReach(3) + 1)
check(mid > 0 and mid < 1, "progress mid level")
check(
	H.countdown(0, 90000) == "1d 1h left this week"
		and H.countdown(0, 3660) == "1h 1m left this week",
	"countdown text"
)
check(H.countdown(100, 50) == "0h 0m left this week", "countdown never negative")
check(next(H.claimed(nil)) == nil and H.claimed("f1,p2").p2 == true, "claim list parse")

-- C147: claim toast
check(
	H.claimToast(P, 1, nil, "f1")
		== "Claimed level 1: $"
			.. tostring(P.coinReward(1, 1)):gsub("(%d)(%d%d%d)$", "%1,%2")
			.. (P.boltReward(1, false) > 0 and " + " .. P.boltReward(1, false) .. " bolts" or ""),
	tostring(H.claimToast(P, 1, nil, "f1"))
)
check(
	H.claimToast(P, 1, "f1", "f1") == nil and H.claimToast(P, 1, nil, nil) == nil,
	"nothing new, no toast"
)
check(H.claimToast(P, 1, "f1", "f1,f2,p2") == "Claimed 2 rewards", "two new")
check(H.claimToast(P, 1, "", "f99,x1,p0") == nil, "junk keys ignored")
