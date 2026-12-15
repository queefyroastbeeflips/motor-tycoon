-- Offline tests for Season Pass Config/Pass 40-level track, XP curves, and claimable state math (G19).
local load = newServer({}, nil)
local Pass = load("Pass")
local IconSheet = load("IconSheet")

check(Pass.MAX_LEVEL == 40, "40 Season Pass levels defined")
check(#Pass.LEVELS == 40, "Pass.LEVELS populated for 1..40")

for lvl, tier in Pass.LEVELS do
	check(tier.level == lvl, "tier level matches index " .. lvl)
	check(tier.xpNeeded >= 500, "xpNeeded >= 500 at level " .. lvl)
	if lvl > 1 then
		check(
			tier.xpNeeded > Pass.LEVELS[lvl - 1].xpNeeded,
			"XP curve strictly increases at " .. lvl
		)
	end
	check(IconSheet.TILES[tier.free.iconKey] ~= nil, "free reward icon valid at level " .. lvl)
	check(
		IconSheet.TILES[tier.premium.iconKey] ~= nil,
		"premium reward icon valid at level " .. lvl
	)
end

local state = Pass.mockState()
check(Pass.canClaim(state, 1, "free") == false, "level 1 already claimed")
check(Pass.canClaim(state, 2, "free") == true, "level 2 free is claimable at level 3")
check(Pass.canClaim(state, 2, "premium") == false, "level 2 premium locked without pass")
check(Pass.canClaim(state, 4, "free") == false, "level 4 locked above current level")
check(Pass.unclaimedCount(state) == 2, "levels 2 & 3 free rewards unclaimed")

state.hasPremium = true
check(Pass.canClaim(state, 1, "premium") == true, "enabling premium unlocks unclaimed level 1..3")
check(Pass.unclaimedCount(state) == 5, "2 free + 3 premium claimable")
check(Pass.xpRatio(3, 300) == 300 / Pass.xpForLevel(3), "xpRatio computes exact fraction")
