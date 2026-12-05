local data
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	Ledger = {
		sink = function(_, _, n)
			if data.money < n then
				return false
			end
			data.money -= n
			return true
		end,
		funnel = function() end,
	},
}, nil)
local Shop, Shops, Pricing = load("ShopService"), load("Shops"), load("Pricing")
local Flags = load("Flags")
local function fresh(money, tierAll)
	data = { money = money, inventory = {}, unlocks = {}, plot = { placed = {} } }
	if tierAll then
		for i = 1, 10 do
			data.unlocks["tier_" .. i] = true
		end
	end
end
-- Parts-only items are refused (and cost nothing) until both parts flags are on.
fresh(10 ^ 7, true)
check(
	not Shop.purchase({}, "IronworksEquipment", "Shredder").ok and data.money == 10 ^ 7,
	"shredder hidden while parts are off"
)
Flags.set("partRarity", true)
Flags.set("physicalParts", true)
fresh(10 ^ 7, true)
check(
	not Shop.purchase({}, "IronworksEquipment", "RestorationBench").ok and data.money == 10 ^ 7,
	"bench not sold while restore is off"
)
Flags.set("restore", true)
fresh(10 ^ 7, true)
check(
	not Shop.purchase({}, "MillersHardware", "WinchRope").ok and data.money == 10 ^ 7,
	"rope not sold while winch is off"
)
Flags.set("winch", true)

local count = 0
for shopId, shop in Shops do
	for _, item in shop.items do
		count += 1
		local what = shopId .. "/" .. item.itemId
		fresh(item.price - 1, true)
		check(
			not Shop.purchase({}, shopId, item.itemId).ok and data.money == item.price - 1,
			what .. " not affordable"
		)
		fresh(10 ^ 7, true)
		check(Shop.purchase({}, shopId, item.itemId).ok, what .. " buys")
		check(data.money == 10 ^ 7 - item.price, what .. " charges the list price")
		local before = data.money
		local again = Shop.purchase({}, shopId, item.itemId)
		if item.kind == "Machine" then
			check(
				again.ok and before - data.money == Pricing.price(item.kind, item.price, 1),
				what .. " second costs more"
			)
		else
			check(not again.ok and data.money == before, what .. " cannot be bought twice")
		end
		if item.stock == "Restricted" and (item.unlockTier or 0) > 0 then
			fresh(10 ^ 7, false)
			check(
				not Shop.purchase({}, shopId, item.itemId).ok and data.money == 10 ^ 7,
				what .. " tier locked"
			)
		end
	end
end
check(count > 5, "walked the catalog")
fresh(100, true)
check(not Shop.purchase({}, 1, 2).ok and not Shop.purchase({}, "nope", "x").ok, "bad input refused")
