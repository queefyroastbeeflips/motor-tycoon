-- The next-upgrade goal: first unowned rung, every rung really sold at that price and tier, order never skips back.
local load = newServer({}, nil)
local NextUpgrade, Shops = load("NextUpgrade"), load("Shops")

check(NextUpgrade.pick({}).item == "CuttingTorch", "a new save starts with the torch")
check(NextUpgrade.pick({ owned_CuttingTorch = true }).item == "PlasmaCutter", "then the plasma cutter")
check(
	NextUpgrade.pick({ owned_CuttingTorch = true, owned_PlasmaCutter = true }).item == "HeavyPickup",
	"then the truck"
)
local all = {}
for _, rung in NextUpgrade.LADDER do
	all["owned_" .. rung.item] = true
end
check(NextUpgrade.pick(all) == nil, "nothing left at the top")

local tierBefore = 0
for _, rung in NextUpgrade.LADDER do
	local found
	for _, shop in Shops do
		for _, item in shop.items do
			if item.itemId == rung.item then
				found = item
			end
		end
	end
	check(found ~= nil, rung.item .. " is sold somewhere")
	if found then
		check(found.price == rung.price, rung.item .. " price matches the shop")
		check((found.unlockTier or 0) == rung.tier, rung.item .. " tier matches the shop")
	end
	check(rung.tier >= tierBefore, rung.item .. " does not need a lower tier than the rung before")
	tierBefore = rung.tier
end
