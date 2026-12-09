--!strict
local load = newServer({})
local Skins = load("VehicleSkins")

local total = 0
for _, pct in Skins.ODDS do
	total += pct
end
check(math.abs(total - 100) < 1e-9, "vehicle crate odds add up to 100")
check(#Skins.ODDS == #Skins.RARITIES, "one odds entry per rarity")

local seen = {}
for _, s in Skins.SKINS do
	check(not seen[s.id], "skin ids are unique: " .. s.id)
	seen[s.id] = true
end
for r = 1, #Skins.RARITIES do
	check(#Skins.ofRarity(r) > 0, "every rarity has skins: " .. r)
end
check(#Skins.ofRarity(6) == 6, "six Mythic skins")
check(Skins.byId("founder") == nil, "the Founder skin is never in the crate list")
check(Skins.byId("m_aurora") ~= nil and Skins.byId("nope") == nil, "byId")

-- Rolling: top of the range is Mythic, bottom is Common, pity lifts the floor.
local _, rare = Skins.roll(99.9, 0, 0, 0)
check(rare == 6, "a very high roll is Mythic")
local _, common = Skins.roll(0, 0, 0, 0)
check(common == 1, "a very low roll is Common")
local _, pityR = Skins.roll(0, 0, Skins.PITY_RARE_AT - 1, 0)
check(pityR == 3, "the 10th roll without a Rare gives a Rare")
local _, pityE = Skins.roll(0, 0, 0, Skins.PITY_EPIC_AT - 1)
check(pityE == 4, "the 30th roll without an Epic gives an Epic")
local _, noMythicPity = Skins.roll(0, 0, 500, 29)
check(noMythicPity == 4, "pity never reaches Mythic")
