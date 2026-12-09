-- Rare wrecks (GAME_BIBLE 23.4, launch simple version): 1 in 40 plain road wrecks, x4, never from the normal roll.
local load = newServer({}, nil)
local M = load("Mutations")

check(M.rollRareWreck("CarWreck", 0.01), "a low roll on a car wreck is rare")
check(not M.rollRareWreck("CarWreck", 0.03), "1 in 40 only")
check(not M.rollRareWreck("Fridge", 0.0), "not on small objects")
check(not M.rollRareWreck("NightWreck", 0.0), "not on special wrecks")
local rare = M.byId(M.RARE_WRECK_ID)
check(rare ~= nil and rare.multiplier == 4 and rare.guaranteedRare == true, "x4 and a rare part")
for i = 0, 99 do
	local m = M.roll(i / 100, 1, nil)
	check(m == nil or m.id ~= M.RARE_WRECK_ID, "the normal roll never gives it")
end
local q = { Steel = 3 }
M.scale(q, rare, function()
	return false
end)
check(q.Steel == 12, "loot x4")
